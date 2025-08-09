-- Create payroll and calculation tables for Sistema de Planillas Peru
-- Migration: 20250104000000_create_payroll_and_calculation_tables.sql
-- Task: 11.4 Create payroll and calculation tables
-- References: docs/regimenes-laborales-peru.md, docs/sunat-tabla22-conceptos.md

-- Create payroll status enum
CREATE TYPE payroll_status AS ENUM (
    'DRAFT',        -- Borrador
    'CALCULATED',   -- Calculada
    'APPROVED',     -- Aprobada
    'PAID',         -- Pagada
    'CANCELLED'     -- Cancelada
);

-- Create payroll periods table
CREATE TABLE IF NOT EXISTS payroll_periods (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    year INTEGER NOT NULL CHECK (year >= 2020 AND year <= 2050),
    month INTEGER NOT NULL CHECK (month >= 1 AND month <= 12),
    period_name VARCHAR(50) NOT NULL, -- "Enero 2025", "Febrero 2025", etc.
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    payment_date DATE,
    is_closed BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Constraints
    UNIQUE(company_id, year, month),
    CONSTRAINT payroll_periods_dates_check CHECK (end_date >= start_date)
);

-- Create payrolls table (main payroll header)
CREATE TABLE IF NOT EXISTS payrolls (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    payroll_period_id UUID NOT NULL REFERENCES payroll_periods(id) ON DELETE CASCADE,
    
    -- Payroll information
    payroll_number VARCHAR(20) NOT NULL,
    description TEXT,
    status payroll_status NOT NULL DEFAULT 'DRAFT',
    
    -- Summary totals
    total_employees INTEGER NOT NULL DEFAULT 0,
    total_gross_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    total_net_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    total_deductions DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    total_employer_contributions DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    
    
    -- Processing information
    calculated_at TIMESTAMP WITH TIME ZONE,
    approved_at TIMESTAMP WITH TIME ZONE,
    paid_at TIMESTAMP WITH TIME ZONE,
    
    -- System fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    approved_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Constraints
    UNIQUE(company_id, payroll_period_id, payroll_number)
);

-- Create payroll calculations table (individual employee calculations)
CREATE TABLE IF NOT EXISTS payroll_calculations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    payroll_id UUID NOT NULL REFERENCES payrolls(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    
    -- Employee snapshot at calculation time
    employee_basic_salary DECIMAL(10,2) NOT NULL,
    employee_labor_regime_id UUID NOT NULL REFERENCES labor_regimes(id),
    employee_has_family_allowance BOOLEAN NOT NULL DEFAULT false,
    
    -- Attendance data
    attendance_summary_id UUID REFERENCES attendance_summaries(id),
    worked_days DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    absent_days INTEGER NOT NULL DEFAULT 0,
    late_days INTEGER NOT NULL DEFAULT 0,
    overtime_hours DECIMAL(6,2) NOT NULL DEFAULT 0.00,
    
    -- Period tracking (required for triggers and validations)
    period_year INTEGER NOT NULL,
    period_month INTEGER NOT NULL,
    
    -- Calculation status
    needs_recalculation BOOLEAN DEFAULT false,
    is_approved BOOLEAN DEFAULT false,
    
    -- Income calculations (based on SUNAT Tabla 22)
    basic_salary_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    family_allowance_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    overtime_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    bonuses_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    other_income_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Gross salary
    gross_salary DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Deductions (employee)
    pension_deduction DECIMAL(10,2) NOT NULL DEFAULT 0.00,      -- ONP/AFP
    health_deduction DECIMAL(10,2) NOT NULL DEFAULT 0.00,       -- Usually 0 (employer pays)
    income_tax_deduction DECIMAL(10,2) NOT NULL DEFAULT 0.00,   -- 5th category
    absence_deduction DECIMAL(10,2) NOT NULL DEFAULT 0.00,      -- Faltas y suspensiones perfectas
    late_deduction DECIMAL(10,2) NOT NULL DEFAULT 0.00,         -- Tardanzas
    advance_deduction DECIMAL(10,2) NOT NULL DEFAULT 0.00,      -- Adelantos
    other_deductions DECIMAL(10,2) NOT NULL DEFAULT 0.00,       -- Otros descuentos
    
    -- Total deductions
    total_deductions DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Net salary
    net_salary DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Employer contributions
    essalud_contribution DECIMAL(10,2) NOT NULL DEFAULT 0.00,   -- 9%
    sctr_contribution DECIMAL(10,2) NOT NULL DEFAULT 0.00,      -- Variable
    senati_contribution DECIMAL(10,2) NOT NULL DEFAULT 0.00,    -- 0.75%
    sencico_contribution DECIMAL(10,2) NOT NULL DEFAULT 0.00,   -- 0.2%
    
    -- Total employer contributions
    total_employer_contributions DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Calculation metadata
    calculation_notes TEXT,
    validation_errors JSONB,
    is_valid BOOLEAN DEFAULT true,
    is_active BOOLEAN DEFAULT true,
    calculated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    UNIQUE(payroll_id, employee_id),
    CONSTRAINT payroll_calculations_amounts_check CHECK (
        gross_salary >= 0 AND net_salary >= 0 AND total_deductions >= 0
    ),
    CONSTRAINT payroll_calculations_period_check CHECK (
        period_year > 2000 AND period_year <= EXTRACT(YEAR FROM CURRENT_DATE) + 1 AND
        period_month >= 1 AND period_month <= 12
    )
);

-- Create payroll items table (detailed breakdown of calculations)
CREATE TABLE IF NOT EXISTS payroll_items (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    payroll_calculation_id UUID NOT NULL REFERENCES payroll_calculations(id) ON DELETE CASCADE,
    
    -- SUNAT concept information (Tabla 22)
    concept_code VARCHAR(4) NOT NULL, -- SUNAT Tabla 22 codes (0101, 0201, etc.)
    concept_name VARCHAR(255) NOT NULL,
    concept_type VARCHAR(20) NOT NULL CHECK (concept_type IN ('INCOME', 'DEDUCTION', 'CONTRIBUTION')),
    
    -- Amounts
    calculated_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    paid_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Calculation details
    base_amount DECIMAL(10,2), -- Base for percentage calculations
    rate DECIMAL(5,2),         -- Percentage rate if applicable
    quantity DECIMAL(8,2),     -- Quantity (hours, days, etc.)
    unit_value DECIMAL(10,2),  -- Unit value
    
    -- Metadata
    calculation_formula TEXT,
    notes TEXT,
    is_taxable BOOLEAN DEFAULT true,
    affects_cts BOOLEAN DEFAULT true,
    affects_gratification BOOLEAN DEFAULT true,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CONSTRAINT payroll_items_amounts_check CHECK (
        calculated_amount >= 0 AND paid_amount >= 0
    )
);

-- Note: legal_parameters table is created in 20250106000000_create_legal_parameters_and_config_tables.sql
-- This ensures the table has the complete structure with category column and comprehensive data

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_payroll_periods_company_id ON payroll_periods(company_id);
CREATE INDEX IF NOT EXISTS idx_payroll_periods_year_month ON payroll_periods(year, month);
CREATE INDEX IF NOT EXISTS idx_payroll_periods_company_period ON payroll_periods(company_id, year, month);

CREATE INDEX IF NOT EXISTS idx_payrolls_company_id ON payrolls(company_id);
CREATE INDEX IF NOT EXISTS idx_payrolls_period_id ON payrolls(payroll_period_id);
CREATE INDEX IF NOT EXISTS idx_payrolls_status ON payrolls(status);
CREATE INDEX IF NOT EXISTS idx_payrolls_created_at ON payrolls(created_at);

CREATE INDEX IF NOT EXISTS idx_payroll_calculations_payroll_id ON payroll_calculations(payroll_id);
CREATE INDEX IF NOT EXISTS idx_payroll_calculations_employee_id ON payroll_calculations(employee_id);
CREATE INDEX IF NOT EXISTS idx_payroll_calculations_company_id ON payroll_calculations(company_id);
CREATE INDEX IF NOT EXISTS idx_payroll_calculations_regime ON payroll_calculations(employee_labor_regime_id);
CREATE INDEX IF NOT EXISTS idx_payroll_calculations_active ON payroll_calculations(is_active);
CREATE INDEX IF NOT EXISTS idx_payroll_calculations_period ON payroll_calculations(employee_id, period_year, period_month);
CREATE INDEX IF NOT EXISTS idx_payroll_calculations_status ON payroll_calculations(needs_recalculation, is_approved);

CREATE INDEX IF NOT EXISTS idx_payroll_items_calculation_id ON payroll_items(payroll_calculation_id);
CREATE INDEX IF NOT EXISTS idx_payroll_items_concept_code ON payroll_items(concept_code);
CREATE INDEX IF NOT EXISTS idx_payroll_items_concept_type ON payroll_items(concept_type);

-- Note: legal_parameters indexes are created in 20250106000000_create_legal_parameters_and_config_tables.sql

-- Enable Row Level Security (RLS)
ALTER TABLE payroll_periods ENABLE ROW LEVEL SECURITY;
ALTER TABLE payrolls ENABLE ROW LEVEL SECURITY;
ALTER TABLE payroll_calculations ENABLE ROW LEVEL SECURITY;
ALTER TABLE payroll_items ENABLE ROW LEVEL SECURITY;
-- Note: legal_parameters RLS is enabled in 20250106000000_create_legal_parameters_and_config_tables.sql

-- RLS Policies for payroll_periods
CREATE POLICY "Users can view payroll periods for their companies" ON payroll_periods
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "Users can manage payroll periods for their companies" ON payroll_periods
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

-- RLS Policies for payrolls
CREATE POLICY "Users can view payrolls for their companies" ON payrolls
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "Users can manage payrolls for their companies" ON payrolls
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

-- RLS Policies for payroll_calculations
CREATE POLICY "Users can view payroll calculations for their companies" ON payroll_calculations
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "Users can manage payroll calculations for their companies" ON payroll_calculations
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

-- RLS Policies for payroll_items
CREATE POLICY "Users can view payroll items for their companies" ON payroll_items
    FOR SELECT USING (
        payroll_calculation_id IN (
            SELECT pc.id FROM payroll_calculations pc
            INNER JOIN payrolls p ON p.id = pc.payroll_id
            WHERE p.company_id IN (
                SELECT company_id FROM company_users 
                WHERE user_id = auth.uid() AND is_active = true
            )
        )
    );

CREATE POLICY "Users can manage payroll items for their companies" ON payroll_items
    FOR ALL USING (
        payroll_calculation_id IN (
            SELECT pc.id FROM payroll_calculations pc
            INNER JOIN payrolls p ON p.id = pc.payroll_id
            WHERE p.company_id IN (
                SELECT company_id FROM company_users 
                WHERE user_id = auth.uid() AND is_active = true
                AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
            )
        )
    );

-- Note: legal_parameters RLS policies are created in 20250106000000_create_legal_parameters_and_config_tables.sql

-- Create triggers for updated_at columns
CREATE TRIGGER update_payroll_periods_updated_at 
    BEFORE UPDATE ON payroll_periods 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_payrolls_updated_at 
    BEFORE UPDATE ON payrolls 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_payroll_calculations_updated_at 
    BEFORE UPDATE ON payroll_calculations 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Note: legal_parameters table, data, and get_legal_parameter function are created in 
-- 20250106000000_create_legal_parameters_and_config_tables.sql

-- Function to calculate basic salary for a period
CREATE OR REPLACE FUNCTION calculate_basic_salary(
    basic_monthly_salary DECIMAL(10,2),
    worked_days DECIMAL(4,2),
    total_days_in_month INTEGER DEFAULT 30
)
RETURNS DECIMAL(10,2) AS $$
DECLARE
    daily_salary DECIMAL(10,2);
    calculated_salary DECIMAL(10,2);
BEGIN
    -- Calculate daily salary (monthly / 30 as per Peruvian law)
    daily_salary := basic_monthly_salary / 30.0;
    
    -- Calculate proportional salary
    calculated_salary := daily_salary * worked_days;
    
    RETURN ROUND(calculated_salary, 2);
END;
$$ LANGUAGE plpgsql;

-- Function to calculate family allowance
CREATE OR REPLACE FUNCTION calculate_family_allowance_amount(
    has_family_allowance BOOLEAN,
    worked_days DECIMAL(4,2),
    total_days_in_month INTEGER DEFAULT 30
)
RETURNS DECIMAL(10,2) AS $$
DECLARE
    family_allowance_monthly DECIMAL(10,2);
    daily_allowance DECIMAL(10,2);
    calculated_allowance DECIMAL(10,2);
BEGIN
    IF NOT has_family_allowance THEN
        RETURN 0.00;
    END IF;
    
    -- Get current family allowance amount
    family_allowance_monthly := get_legal_parameter('FAMILY_ALLOWANCE');
    
    -- Calculate daily allowance
    daily_allowance := family_allowance_monthly / 30.0;
    
    -- Calculate proportional allowance
    calculated_allowance := daily_allowance * worked_days;
    
    RETURN ROUND(calculated_allowance, 2);
END;
$$ LANGUAGE plpgsql;

-- Function to calculate overtime amount
CREATE OR REPLACE FUNCTION calculate_overtime_amount(
    basic_monthly_salary DECIMAL(10,2),
    overtime_hours DECIMAL(6,2),
    is_night_shift BOOLEAN DEFAULT false
)
RETURNS DECIMAL(10,2) AS $$
DECLARE
    hourly_rate DECIMAL(10,2);
    overtime_rate DECIMAL(5,2);
    overtime_amount DECIMAL(10,2);
BEGIN
    IF overtime_hours <= 0 THEN
        RETURN 0.00;
    END IF;
    
    -- Calculate hourly rate (monthly salary / 30 days / 8 hours)
    hourly_rate := basic_monthly_salary / 30.0 / 8.0;
    
    -- Get overtime rate (25% for day, 35% for night)
    IF is_night_shift THEN
        overtime_rate := get_legal_parameter('OVERTIME_RATE_35');
    ELSE
        overtime_rate := get_legal_parameter('OVERTIME_RATE_25');
    END IF;
    
    -- Calculate overtime amount
    overtime_amount := hourly_rate * (1 + overtime_rate / 100.0) * overtime_hours;
    
    RETURN ROUND(overtime_amount, 2);
END;
$$ LANGUAGE plpgsql;

-- Function to calculate pension deduction
CREATE OR REPLACE FUNCTION calculate_pension_deduction(
    gross_salary DECIMAL(10,2),
    pension_system_type VARCHAR(20)
)
RETURNS DECIMAL(10,2) AS $$
DECLARE
    deduction_rate DECIMAL(5,2);
    deduction_amount DECIMAL(10,2);
BEGIN
    IF pension_system_type = 'ONP' THEN
        deduction_rate := get_legal_parameter('ONP_RATE');
    ELSIF pension_system_type = 'AFP' THEN
        deduction_rate := get_legal_parameter('AFP_AVERAGE_RATE');
    ELSE
        RETURN 0.00;
    END IF;
    
    deduction_amount := gross_salary * deduction_rate / 100.0;
    
    RETURN ROUND(deduction_amount, 2);
END;
$$ LANGUAGE plpgsql;

-- Function to calculate employer contributions
CREATE OR REPLACE FUNCTION calculate_employer_contributions(
    gross_salary DECIMAL(10,2),
    labor_regime_code VARCHAR(20) DEFAULT '01'
)
RETURNS TABLE (
    essalud_amount DECIMAL(10,2),
    sctr_amount DECIMAL(10,2),
    senati_amount DECIMAL(10,2),
    sencico_amount DECIMAL(10,2),
    total_amount DECIMAL(10,2)
) AS $$
DECLARE
    essalud_rate DECIMAL(5,2);
    sctr_rate DECIMAL(5,2);
    senati_rate DECIMAL(5,2);
    sencico_rate DECIMAL(5,2);
    
    essalud_calc DECIMAL(10,2);
    sctr_calc DECIMAL(10,2);
    senati_calc DECIMAL(10,2);
    sencico_calc DECIMAL(10,2);
    total_calc DECIMAL(10,2);
BEGIN
    -- Get rates
    essalud_rate := get_legal_parameter('ESSALUD_RATE');
    sctr_rate := get_legal_parameter('SCTR_PENSION_RATE') + get_legal_parameter('SCTR_HEALTH_RATE');
    senati_rate := get_legal_parameter('SENATI_RATE');
    sencico_rate := get_legal_parameter('SENCICO_RATE');
    
    -- Calculate contributions
    essalud_calc := ROUND(gross_salary * essalud_rate / 100.0, 2);
    
    -- SCTR only applies to certain regimes and activities
    IF labor_regime_code IN ('20', '21') THEN -- Mining, Construction
        sctr_calc := ROUND(gross_salary * sctr_rate / 100.0, 2);
    ELSE
        sctr_calc := 0.00;
    END IF;
    
    -- SENATI applies to industrial companies
    senati_calc := ROUND(gross_salary * senati_rate / 100.0, 2);
    
    -- SENCICO applies to construction companies
    IF labor_regime_code = '21' THEN -- Construction
        sencico_calc := ROUND(gross_salary * sencico_rate / 100.0, 2);
    ELSE
        sencico_calc := 0.00;
    END IF;
    
    total_calc := essalud_calc + sctr_calc + senati_calc + sencico_calc;
    
    RETURN QUERY SELECT essalud_calc, sctr_calc, senati_calc, sencico_calc, total_calc;
END;
$$ LANGUAGE plpgsql;

-- Function to calculate complete payroll for an employee
CREATE OR REPLACE FUNCTION calculate_employee_payroll(
    payroll_uuid UUID,
    employee_uuid UUID
) RETURNS UUID AS $$
DECLARE
    payroll_rec RECORD;
    employee_rec RECORD;
    calc_id UUID;
    family_allowance_amount DECIMAL(10,2);
    gross_salary_amount DECIMAL(10,2);
BEGIN
    -- Get payroll information with period data
    SELECT p.company_id, pp.year as period_year, pp.month as period_month 
    INTO payroll_rec
    FROM payrolls p
    INNER JOIN payroll_periods pp ON pp.id = p.payroll_period_id
    WHERE p.id = payroll_uuid;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Payroll with ID % not found', payroll_uuid;
    END IF;
    
    -- Get employee information
    SELECT basic_salary, labor_regime_id, has_family_allowance, family_allowance_children
    INTO employee_rec
    FROM employees e
    WHERE e.id = employee_uuid AND e.company_id = payroll_rec.company_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Employee with ID % not found in company %', employee_uuid, payroll_rec.company_id;
    END IF;
    
    -- Calculate family allowance amount
    IF employee_rec.has_family_allowance AND employee_rec.family_allowance_children > 0 THEN
        SELECT value INTO family_allowance_amount 
        FROM legal_parameters 
        WHERE parameter_name = 'FAMILY_ALLOWANCE' 
        LIMIT 1;
        family_allowance_amount := family_allowance_amount * employee_rec.family_allowance_children;
    ELSE
        family_allowance_amount := 0;
    END IF;
    
    -- Calculate gross salary
    gross_salary_amount := employee_rec.basic_salary + family_allowance_amount;
    
    -- Simple calculation
    INSERT INTO payroll_calculations (
        payroll_id,
        employee_id,
        company_id,
        employee_basic_salary,
        employee_labor_regime_id,
        employee_has_family_allowance,
        attendance_summary_id,
        worked_days,
        absent_days,
        late_days,
        overtime_hours,
        period_year,
        period_month,
        needs_recalculation,
        is_approved,
        basic_salary_amount,
        family_allowance_amount,
        overtime_amount,
        bonuses_amount,
        other_income_amount,
        gross_salary,
        pension_deduction,
        health_deduction,
        income_tax_deduction,
        absence_deduction,
        late_deduction,
        advance_deduction,
        other_deductions,
        total_deductions,
        net_salary,
        essalud_contribution,
        sctr_contribution,
        senati_contribution,
        sencico_contribution,
        total_employer_contributions
    ) VALUES (
        payroll_uuid,
        employee_uuid,
        payroll_rec.company_id,
        employee_rec.basic_salary,
        employee_rec.labor_regime_id,
        COALESCE(employee_rec.has_family_allowance, false),
        NULL, -- attendance_summary_id
        30, -- worked_days
        0,  -- absent_days
        0,  -- late_days
        0,  -- overtime_hours
        payroll_rec.period_year,
        payroll_rec.period_month,
        false, -- needs_recalculation
        false, -- is_approved
        employee_rec.basic_salary, -- basic_salary_amount
        family_allowance_amount, -- family_allowance_amount
        0,  -- overtime_amount
        0,  -- bonuses_amount
        0,  -- other_income_amount
        gross_salary_amount, -- gross_salary
        gross_salary_amount * 0.13, -- pension_deduction
        0,  -- health_deduction
        0,  -- income_tax_deduction
        0,  -- absence_deduction
        0,  -- late_deduction
        0,  -- advance_deduction
        0,  -- other_deductions
        gross_salary_amount * 0.13, -- total_deductions
        gross_salary_amount * 0.87, -- net_salary
        gross_salary_amount * 0.09, -- essalud_contribution
        0,  -- sctr_contribution
        gross_salary_amount * 0.0075, -- senati_contribution
        0,  -- sencico_contribution
        gross_salary_amount * 0.0975 -- total_employer_contributions
    )
    ON CONFLICT (payroll_id, employee_id)
    DO UPDATE SET
        company_id = EXCLUDED.company_id,
        employee_basic_salary = EXCLUDED.employee_basic_salary,
        employee_labor_regime_id = EXCLUDED.employee_labor_regime_id,
        employee_has_family_allowance = EXCLUDED.employee_has_family_allowance,
        attendance_summary_id = EXCLUDED.attendance_summary_id,
        worked_days = EXCLUDED.worked_days,
        absent_days = EXCLUDED.absent_days,
        late_days = EXCLUDED.late_days,
        overtime_hours = EXCLUDED.overtime_hours,
        period_year = EXCLUDED.period_year,
        period_month = EXCLUDED.period_month,
        needs_recalculation = EXCLUDED.needs_recalculation,
        is_approved = EXCLUDED.is_approved,
        basic_salary_amount = EXCLUDED.basic_salary_amount,
        family_allowance_amount = EXCLUDED.family_allowance_amount,
        overtime_amount = EXCLUDED.overtime_amount,
        bonuses_amount = EXCLUDED.bonuses_amount,
        other_income_amount = EXCLUDED.other_income_amount,
        gross_salary = EXCLUDED.gross_salary,
        pension_deduction = EXCLUDED.pension_deduction,
        health_deduction = EXCLUDED.health_deduction,
        income_tax_deduction = EXCLUDED.income_tax_deduction,
        absence_deduction = EXCLUDED.absence_deduction,
        late_deduction = EXCLUDED.late_deduction,
        advance_deduction = EXCLUDED.advance_deduction,
        other_deductions = EXCLUDED.other_deductions,
        total_deductions = EXCLUDED.total_deductions,
        net_salary = EXCLUDED.net_salary,
        essalud_contribution = EXCLUDED.essalud_contribution,
        sctr_contribution = EXCLUDED.sctr_contribution,
        senati_contribution = EXCLUDED.senati_contribution,
        sencico_contribution = EXCLUDED.sencico_contribution,
        total_employer_contributions = EXCLUDED.total_employer_contributions,
        updated_at = NOW()
    RETURNING id INTO calc_id;
    
    RETURN calc_id;
        
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to update payroll totals
CREATE OR REPLACE FUNCTION update_payroll_totals(payroll_uuid UUID)
RETURNS VOID AS $$
DECLARE
    total_emp INTEGER;
    total_gross DECIMAL(12,2);
    total_net DECIMAL(12,2);
    total_deduct DECIMAL(12,2);
    total_contrib DECIMAL(12,2);
BEGIN
    -- Calculate totals from payroll calculations
    SELECT 
        COUNT(*),
        COALESCE(SUM(gross_salary), 0),
        COALESCE(SUM(net_salary), 0),
        COALESCE(SUM(total_deductions), 0),
        COALESCE(SUM(total_employer_contributions), 0)
    INTO total_emp, total_gross, total_net, total_deduct, total_contrib
    FROM payroll_calculations
    WHERE payroll_id = payroll_uuid AND is_active = true;
    
    -- Update payroll totals
    UPDATE payrolls SET
        total_employees = total_emp,
        total_gross_amount = total_gross,
        total_net_amount = total_net,
        total_deductions = total_deduct,
        total_employer_contributions = total_contrib,
        updated_at = NOW()
    WHERE id = payroll_uuid;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger to update payroll totals when calculations change
CREATE OR REPLACE FUNCTION trigger_update_payroll_totals()
RETURNS TRIGGER AS $$
BEGIN
    -- Update totals for the affected payroll
    PERFORM update_payroll_totals(COALESCE(NEW.payroll_id, OLD.payroll_id));
    RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER payroll_calculations_update_totals_trigger
    AFTER INSERT OR UPDATE OR DELETE ON payroll_calculations
    FOR EACH ROW EXECUTE FUNCTION trigger_update_payroll_totals();

-- Add comments for documentation
COMMENT ON TABLE payroll_periods IS 'Períodos de planilla por empresa y mes';
COMMENT ON TABLE payrolls IS 'Planillas generadas con totales consolidados';
COMMENT ON TABLE payroll_calculations IS 'Cálculos individuales de planilla por empleado';
COMMENT ON TABLE payroll_items IS 'Desglose detallado de conceptos de planilla (Tabla 22 SUNAT)';
-- Note: legal_parameters table comments are in 20250106000000_create_legal_parameters_and_config_tables.sql

COMMENT ON COLUMN payroll_calculations.worked_days IS 'Días efectivamente laborados (incluye suspensiones imperfectas)';
COMMENT ON COLUMN payroll_calculations.absence_deduction IS 'Descuento por faltas y suspensiones perfectas';
COMMENT ON COLUMN payroll_calculations.gross_salary IS 'Salario bruto antes de descuentos';
COMMENT ON COLUMN payroll_calculations.net_salary IS 'Salario neto después de descuentos';
COMMENT ON COLUMN payroll_calculations.total_employer_contributions IS 'Total aportes del empleador (EsSalud, SCTR, etc.)';
-- Note: legal_parameters column comments are in 20250106000000_create_legal_parameters_and_config_tables.sql