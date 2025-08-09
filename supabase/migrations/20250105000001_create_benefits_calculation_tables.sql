-- Create benefits calculation tables for Sistema de Planillas Peru
-- Migration: 20250105000000_create_benefits_calculation_tables.sql
-- Task: 11.5 Create benefits calculation tables
-- References: docs/regimenes-laborales-peru.md

-- Create CTS periods enum
CREATE TYPE cts_period AS ENUM (
    'MAY',      -- Mayo (Enero-Abril)
    'NOVEMBER'  -- Noviembre (Mayo-Octubre)
);

-- Create gratification periods enum
CREATE TYPE gratification_period AS ENUM (
    'JULY',     -- Fiestas Patrias (Enero-Junio)
    'DECEMBER'  -- Navidad (Julio-Diciembre)
);

-- Create benefit status enum
CREATE TYPE benefit_status AS ENUM (
    'DRAFT',        -- Borrador
    'CALCULATED',   -- Calculado
    'APPROVED',     -- Aprobado
    'PAID',         -- Pagado
    'CANCELLED'     -- Cancelado
);

-- Create CTS calculations table
CREATE TABLE IF NOT EXISTS cts_calculations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    
    -- CTS period information
    year INTEGER NOT NULL CHECK (year >= 2020 AND year <= 2050),
    period cts_period NOT NULL,
    period_start_date DATE NOT NULL,
    period_end_date DATE NOT NULL,
    deposit_date DATE, -- Fecha límite de depósito
    
    -- Employee snapshot at calculation time
    employee_basic_salary DECIMAL(10,2) NOT NULL,
    employee_labor_regime_id UUID NOT NULL REFERENCES labor_regimes(id),
    employee_hire_date DATE NOT NULL,  
  
    -- CTS calculation components
    basic_salary_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    family_allowance_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    gratification_sixth_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00, -- 1/6 de gratificación
    computed_salary DECIMAL(10,2) NOT NULL DEFAULT 0.00, -- Remuneración computable
    
    -- Time worked calculation
    months_worked DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    days_worked INTEGER NOT NULL DEFAULT 0,
    total_days_in_period INTEGER NOT NULL DEFAULT 0,
    
    -- CTS amount calculation
    cts_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Regime-specific adjustments
    regime_cts_rate DECIMAL(4,2) NOT NULL DEFAULT 1.00, -- 1.0 for general, 0.5 for small REMYPE, 0.15 for construction
    
    -- Status and processing
    status benefit_status NOT NULL DEFAULT 'DRAFT',
    calculation_notes TEXT,
    calculated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    approved_at TIMESTAMP WITH TIME ZONE,
    paid_at TIMESTAMP WITH TIME ZONE,
    
    -- System fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    approved_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Constraints
    UNIQUE(company_id, employee_id, year, period),
    CONSTRAINT cts_calculations_dates_check CHECK (period_end_date >= period_start_date),
    CONSTRAINT cts_calculations_amounts_check CHECK (cts_amount >= 0 AND computed_salary >= 0)
);
-- Create gratification calculations table
CREATE TABLE IF NOT EXISTS gratification_calculations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    
    -- Gratification period information
    year INTEGER NOT NULL CHECK (year >= 2020 AND year <= 2050),
    period gratification_period NOT NULL,
    period_start_date DATE NOT NULL,
    period_end_date DATE NOT NULL,
    payment_date DATE, -- Fecha límite de pago
    
    -- Employee snapshot at calculation time
    employee_basic_salary DECIMAL(10,2) NOT NULL,
    employee_labor_regime_id UUID NOT NULL REFERENCES labor_regimes(id),
    employee_hire_date DATE NOT NULL,
    
    -- Gratification calculation components
    basic_salary_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    regular_bonuses_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00, -- Bonificaciones regulares
    computed_salary DECIMAL(10,2) NOT NULL DEFAULT 0.00, -- Remuneración computable
    
    -- Time worked calculation
    months_worked DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    days_worked INTEGER NOT NULL DEFAULT 0,
    total_days_in_period INTEGER NOT NULL DEFAULT 0,
    
    -- Gratification amount calculation
    gratification_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Regime-specific adjustments
    regime_gratification_rate DECIMAL(4,2) NOT NULL DEFAULT 1.00, -- 1.0 for general, 0.5 for small REMYPE, 0.0 for micro REMYPE
    
    -- Deductions
    pension_deduction DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    income_tax_deduction DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    other_deductions DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    total_deductions DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    net_gratification DECIMAL(10,2) NOT NULL DEFAULT 0.00,    

    -- Status and processing
    status benefit_status NOT NULL DEFAULT 'DRAFT',
    calculation_notes TEXT,
    calculated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    approved_at TIMESTAMP WITH TIME ZONE,
    paid_at TIMESTAMP WITH TIME ZONE,
    
    -- System fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    approved_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Constraints
    UNIQUE(company_id, employee_id, year, period),
    CONSTRAINT gratification_calculations_dates_check CHECK (period_end_date >= period_start_date),
    CONSTRAINT gratification_calculations_amounts_check CHECK (gratification_amount >= 0 AND net_gratification >= 0)
);

-- Create vacation balances table
CREATE TABLE IF NOT EXISTS vacation_balances (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    
    -- Vacation year information
    vacation_year INTEGER NOT NULL CHECK (vacation_year >= 2020 AND vacation_year <= 2050),
    year_start_date DATE NOT NULL, -- Fecha de inicio del año vacacional
    year_end_date DATE NOT NULL,   -- Fecha de fin del año vacacional
    
    -- Employee snapshot
    employee_basic_salary DECIMAL(10,2) NOT NULL,
    employee_labor_regime_id UUID NOT NULL REFERENCES labor_regimes(id),
    employee_hire_date DATE NOT NULL,    

    -- Vacation entitlement calculation
    total_vacation_days INTEGER NOT NULL DEFAULT 30, -- 30 for general, 15 for REMYPE
    earned_days DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    used_days DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    remaining_days DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    
    -- Monetary value calculation
    daily_vacation_rate DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    monetary_value DECIMAL(10,2) NOT NULL DEFAULT 0.00, -- Valor monetario de días pendientes
    
    -- Vacation compensation (if not taken)
    compensation_rate DECIMAL(4,2) NOT NULL DEFAULT 1.00, -- 1.0 normal, 1.33 if not taken
    total_compensation DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Status
    is_current BOOLEAN DEFAULT true, -- Solo un balance actual por empleado
    last_calculation_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- System fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    UNIQUE(company_id, employee_id, vacation_year),
    CONSTRAINT vacation_balances_dates_check CHECK (year_end_date >= year_start_date),
    CONSTRAINT vacation_balances_days_check CHECK (
        earned_days >= 0 AND used_days >= 0 AND remaining_days >= 0 AND
        remaining_days = earned_days - used_days
    )
);
-- Create vacation usage table
CREATE TABLE IF NOT EXISTS vacation_usage (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    vacation_balance_id UUID NOT NULL REFERENCES vacation_balances(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    
    -- Usage information
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    days_used DECIMAL(4,2) NOT NULL CHECK (days_used > 0),
    usage_type VARCHAR(20) NOT NULL CHECK (usage_type IN ('VACATION', 'COMPENSATION', 'LIQUIDATION')),
    
    -- Payment information
    daily_rate DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    total_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Status
    status benefit_status NOT NULL DEFAULT 'DRAFT',
    notes TEXT,
    
    -- System fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Constraints
    CONSTRAINT vacation_usage_dates_check CHECK (end_date >= start_date)
);
-- Create liquidations table
CREATE TABLE IF NOT EXISTS liquidations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    
    -- Termination information
    termination_date DATE NOT NULL,
    termination_reason VARCHAR(100) NOT NULL,
    termination_type VARCHAR(20) NOT NULL CHECK (termination_type IN ('VOLUNTARY', 'DISMISSAL', 'MUTUAL', 'RETIREMENT')),
    
    -- Employee snapshot at termination
    employee_basic_salary DECIMAL(10,2) NOT NULL,
    employee_labor_regime_id UUID NOT NULL REFERENCES labor_regimes(id),
    employee_hire_date DATE NOT NULL,
    years_of_service DECIMAL(6,2) NOT NULL DEFAULT 0.00,
    
    -- Benefit calculations
    vacation_pay DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    truncated_gratification DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    cts_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    indemnification DECIMAL(10,2) NOT NULL DEFAULT 0.00, -- Indemnización por despido
    other_benefits DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Total benefits
    total_benefits DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Deductions
    pending_loans DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    other_deductions DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    total_deductions DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Net amount
    net_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,    

    -- Status and processing
    status benefit_status NOT NULL DEFAULT 'DRAFT',
    calculation_notes TEXT,
    calculated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    approved_at TIMESTAMP WITH TIME ZONE,
    paid_at TIMESTAMP WITH TIME ZONE,
    
    -- System fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    approved_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Constraints
    UNIQUE(company_id, employee_id, termination_date),
    CONSTRAINT liquidations_amounts_check CHECK (
        total_benefits >= 0 AND net_amount >= 0 AND total_deductions >= 0
    ),
    CONSTRAINT liquidations_termination_after_hire CHECK (termination_date >= employee_hire_date)
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_cts_calculations_company_id ON cts_calculations(company_id);
CREATE INDEX IF NOT EXISTS idx_cts_calculations_employee_id ON cts_calculations(employee_id);
CREATE INDEX IF NOT EXISTS idx_cts_calculations_year_period ON cts_calculations(year, period);
CREATE INDEX IF NOT EXISTS idx_cts_calculations_status ON cts_calculations(status);
CREATE INDEX IF NOT EXISTS idx_cts_calculations_company_period ON cts_calculations(company_id, year, period);

CREATE INDEX IF NOT EXISTS idx_gratification_calculations_company_id ON gratification_calculations(company_id);
CREATE INDEX IF NOT EXISTS idx_gratification_calculations_employee_id ON gratification_calculations(employee_id);
CREATE INDEX IF NOT EXISTS idx_gratification_calculations_year_period ON gratification_calculations(year, period);
CREATE INDEX IF NOT EXISTS idx_gratification_calculations_status ON gratification_calculations(status);
CREATE INDEX IF NOT EXISTS idx_vacation_balances_company_id ON vacation_balances(company_id);
CREATE INDEX IF NOT EXISTS idx_vacation_balances_employee_id ON vacation_balances(employee_id);
CREATE INDEX IF NOT EXISTS idx_vacation_balances_year ON vacation_balances(vacation_year);
CREATE INDEX IF NOT EXISTS idx_vacation_balances_current ON vacation_balances(is_current);

CREATE INDEX IF NOT EXISTS idx_vacation_usage_balance_id ON vacation_usage(vacation_balance_id);
CREATE INDEX IF NOT EXISTS idx_vacation_usage_employee_id ON vacation_usage(employee_id);
CREATE INDEX IF NOT EXISTS idx_vacation_usage_dates ON vacation_usage(start_date, end_date);
CREATE INDEX IF NOT EXISTS idx_vacation_usage_status ON vacation_usage(status);

CREATE INDEX IF NOT EXISTS idx_liquidations_company_id ON liquidations(company_id);
CREATE INDEX IF NOT EXISTS idx_liquidations_employee_id ON liquidations(employee_id);
CREATE INDEX IF NOT EXISTS idx_liquidations_termination_date ON liquidations(termination_date);
CREATE INDEX IF NOT EXISTS idx_liquidations_status ON liquidations(status);

-- Enable Row Level Security (RLS)
ALTER TABLE cts_calculations ENABLE ROW LEVEL SECURITY;
ALTER TABLE gratification_calculations ENABLE ROW LEVEL SECURITY;
ALTER TABLE vacation_balances ENABLE ROW LEVEL SECURITY;
ALTER TABLE vacation_usage ENABLE ROW LEVEL SECURITY;
ALTER TABLE liquidations ENABLE ROW LEVEL SECURITY;
-- RLS Policies for benefits tables (company isolation)
CREATE POLICY "Users can view CTS calculations for their companies" ON cts_calculations
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "Users can manage CTS calculations for their companies" ON cts_calculations
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

CREATE POLICY "Users can view gratification calculations for their companies" ON gratification_calculations
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "Users can manage gratification calculations for their companies" ON gratification_calculations
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

CREATE POLICY "Users can view vacation balances for their companies" ON vacation_balances
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "Users can manage vacation balances for their companies" ON vacation_balances
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER', 'HR_ASSISTANT')
        )
    );

CREATE POLICY "Users can view vacation usage for their companies" ON vacation_usage
    FOR SELECT USING (
        employee_id IN (
            SELECT id FROM employees
            WHERE company_id IN (
                SELECT company_id FROM company_users 
                WHERE user_id = auth.uid() AND is_active = true
            )
        )
    );

CREATE POLICY "Users can manage vacation usage for their companies" ON vacation_usage
    FOR ALL USING (
        employee_id IN (
            SELECT id FROM employees
            WHERE company_id IN (
                SELECT company_id FROM company_users 
                WHERE user_id = auth.uid() AND is_active = true
                AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER', 'HR_ASSISTANT')
            )
        )
    );

CREATE POLICY "Users can view liquidations for their companies" ON liquidations
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "Users can manage liquidations for their companies" ON liquidations
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

-- Create triggers for updated_at columns
CREATE TRIGGER update_cts_calculations_updated_at 
    BEFORE UPDATE ON cts_calculations 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_gratification_calculations_updated_at 
    BEFORE UPDATE ON gratification_calculations 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_vacation_balances_updated_at 
    BEFORE UPDATE ON vacation_balances 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_vacation_usage_updated_at 
    BEFORE UPDATE ON vacation_usage 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_liquidations_updated_at 
    BEFORE UPDATE ON liquidations 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
    
-- Helper functions for benefits calculations

-- Function to calculate CTS for an employee
CREATE OR REPLACE FUNCTION calculate_cts(
    employee_uuid UUID,
    year_param INTEGER,
    period_param cts_period
)
RETURNS UUID AS $$
DECLARE
    -- Employee data
    emp_basic_salary DECIMAL(10,2);
    emp_labor_regime_id UUID;
    emp_labor_regime_code VARCHAR(2);
    emp_hire_date DATE;
    emp_has_family_allowance BOOLEAN;
    
    -- Period dates
    period_start DATE;
    period_end DATE;
    deposit_date DATE;
    
    -- Calculation variables
    basic_amount DECIMAL(10,2);
    family_allowance_amount DECIMAL(10,2);
    gratification_sixth DECIMAL(10,2);
    computed_salary DECIMAL(10,2);
    months_worked DECIMAL(4,2);
    days_worked INTEGER;
    total_days INTEGER;
    cts_amount DECIMAL(10,2);
    regime_rate DECIMAL(4,2);
    
    -- Company and result
    company_uuid UUID;
    calculation_id UUID;
BEGIN
    -- Get employee data
    SELECT 
        e.company_id,
        e.basic_salary,
        e.labor_regime_id,
        lr.code,
        e.hire_date,
        e.has_family_allowance,
        lr.cts_months
    INTO 
        company_uuid,
        emp_basic_salary,
        emp_labor_regime_id,
        emp_labor_regime_code,
        emp_hire_date,
        emp_has_family_allowance,
        regime_rate
    FROM employees e
    INNER JOIN labor_regimes lr ON lr.id = e.labor_regime_id
    WHERE e.id = employee_uuid; 

    -- Calculate period dates
    IF period_param = 'MAY' THEN
        period_start := MAKE_DATE(year_param - 1, 11, 1); -- Nov 1 previous year
        period_end := MAKE_DATE(year_param, 4, 30);       -- Apr 30 current year
        deposit_date := MAKE_DATE(year_param, 5, 15);     -- May 15 deposit deadline
    ELSE -- NOVEMBER
        period_start := MAKE_DATE(year_param, 5, 1);      -- May 1 current year
        period_end := MAKE_DATE(year_param, 10, 31);      -- Oct 31 current year
        deposit_date := MAKE_DATE(year_param, 11, 15);    -- Nov 15 deposit deadline
    END IF;
    
    -- Adjust start date if hired after period start
    IF emp_hire_date > period_start THEN
        period_start := emp_hire_date;
    END IF;
    
    -- Calculate time worked
    total_days := period_end - period_start + 1;
    days_worked := total_days;
    months_worked := days_worked / 30.0;
    
    -- Calculate basic salary amount (proportional)
    basic_amount := emp_basic_salary;
    
    -- Calculate family allowance
    IF emp_has_family_allowance THEN
        family_allowance_amount := get_legal_parameter('FAMILY_ALLOWANCE');
    ELSE
        family_allowance_amount := 0.00;
    END IF;
    
    -- Calculate 1/6 of gratification (average of last gratifications)
    -- For simplicity, we'll use basic salary / 6
    gratification_sixth := basic_amount / 6.0;
    
    -- Calculate computed salary (remuneración computable)
    computed_salary := basic_amount + family_allowance_amount + gratification_sixth;
    
    -- Calculate CTS amount using formula: (Computed Salary × Months) / 12 × Regime Rate
    cts_amount := ROUND((computed_salary * months_worked / 12.0) * regime_rate, 2);  

    -- Insert or update CTS calculation
    INSERT INTO cts_calculations (
        company_id,
        employee_id,
        year,
        period,
        period_start_date,
        period_end_date,
        deposit_date,
        employee_basic_salary,
        employee_labor_regime_id,
        employee_hire_date,
        basic_salary_amount,
        family_allowance_amount,
        gratification_sixth_amount,
        computed_salary,
        months_worked,
        days_worked,
        total_days_in_period,
        cts_amount,
        regime_cts_rate,
        status
    ) VALUES (
        company_uuid,
        employee_uuid,
        year_param,
        period_param,
        period_start,
        period_end,
        deposit_date,
        emp_basic_salary,
        emp_labor_regime_id,
        emp_hire_date,
        basic_amount,
        family_allowance_amount,
        gratification_sixth,
        computed_salary,
        months_worked,
        days_worked,
        total_days,
        cts_amount,
        regime_rate,
        'CALCULATED'
    )
    ON CONFLICT (company_id, employee_id, year, period)
    DO UPDATE SET
        period_start_date = EXCLUDED.period_start_date,
        period_end_date = EXCLUDED.period_end_date,
        deposit_date = EXCLUDED.deposit_date,
        employee_basic_salary = EXCLUDED.employee_basic_salary,
        employee_labor_regime_id = EXCLUDED.employee_labor_regime_id,
        basic_salary_amount = EXCLUDED.basic_salary_amount,
        family_allowance_amount = EXCLUDED.family_allowance_amount,
        gratification_sixth_amount = EXCLUDED.gratification_sixth_amount,
        computed_salary = EXCLUDED.computed_salary,
        months_worked = EXCLUDED.months_worked,
        days_worked = EXCLUDED.days_worked,
        total_days_in_period = EXCLUDED.total_days_in_period,
        cts_amount = EXCLUDED.cts_amount,
        regime_cts_rate = EXCLUDED.regime_cts_rate,
        status = 'CALCULATED',
        calculated_at = NOW(),
        updated_at = NOW()
    RETURNING id INTO calculation_id;
    
    RETURN calculation_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to calculate gratification for an employee
CREATE OR REPLACE FUNCTION calculate_gratification(
    employee_uuid UUID,
    year_param INTEGER,
    period_param gratification_period
)
RETURNS UUID AS $$
DECLARE
    -- Employee data
    emp_basic_salary DECIMAL(10,2);
    emp_labor_regime_id UUID;
    emp_labor_regime_code VARCHAR(2);
    emp_hire_date DATE;
    emp_pension_system_type VARCHAR(20);
    
    -- Period dates
    period_start DATE;
    period_end DATE;
    payment_date DATE;
    
    -- Calculation variables
    basic_amount DECIMAL(10,2);
    bonuses_amount DECIMAL(10,2) := 0.00;
    computed_salary DECIMAL(10,2);
    months_worked DECIMAL(4,2);
    days_worked INTEGER;
    total_days INTEGER;
    gratification_amount DECIMAL(10,2);
    regime_rate DECIMAL(4,2);
    
    -- Deductions
    pension_deduction DECIMAL(10,2);
    income_tax_deduction DECIMAL(10,2) := 0.00;
    total_deductions DECIMAL(10,2);
    net_gratification DECIMAL(10,2);
    
    -- Company and result
    company_uuid UUID;
    calculation_id UUID;
BEGIN
    -- Get employee data
    SELECT 
        e.company_id,
        e.basic_salary,
        e.labor_regime_id,
        lr.code,
        e.hire_date,
        ps.type,
        lr.gratification_months
    INTO 
        company_uuid,
        emp_basic_salary,
        emp_labor_regime_id,
        emp_labor_regime_code,
        emp_hire_date,
        emp_pension_system_type,
        regime_rate
    FROM employees e
    INNER JOIN labor_regimes lr ON lr.id = e.labor_regime_id
    INNER JOIN pension_systems ps ON ps.id = e.pension_system_id
    WHERE e.id = employee_uuid;    
    
-- Calculate period dates
    IF period_param = 'JULY' THEN
        period_start := MAKE_DATE(year_param, 1, 1);      -- Jan 1
        period_end := MAKE_DATE(year_param, 6, 30);       -- Jun 30
        payment_date := MAKE_DATE(year_param, 7, 15);     -- Jul 15 payment deadline
    ELSE -- DECEMBER
        period_start := MAKE_DATE(year_param, 7, 1);      -- Jul 1
        period_end := MAKE_DATE(year_param, 12, 31);      -- Dec 31
        payment_date := MAKE_DATE(year_param, 12, 15);    -- Dec 15 payment deadline
    END IF;
    
    -- Adjust start date if hired after period start
    IF emp_hire_date > period_start THEN
        period_start := emp_hire_date;
    END IF;
    
    -- Calculate time worked
    total_days := period_end - period_start + 1;
    days_worked := total_days;
    months_worked := days_worked / 30.0;
    
    -- Calculate basic salary amount
    basic_amount := emp_basic_salary;
    
    -- Calculate computed salary (basic + regular bonuses)
    computed_salary := basic_amount + bonuses_amount;
    
    -- Calculate gratification amount
    -- Formula: (Computed Salary × Months Worked) / 6 × Regime Rate
    IF months_worked >= 6.0 THEN
        gratification_amount := ROUND(computed_salary * regime_rate, 2);
    ELSE
        -- Proportional for less than 6 months
        gratification_amount := ROUND((computed_salary * months_worked / 6.0) * regime_rate, 2);
    END IF;
    
    -- Calculate deductions
    pension_deduction := calculate_pension_deduction(gratification_amount, emp_pension_system_type);
    
    -- Income tax deduction (simplified - would need more complex calculation)
    -- For now, we'll set it to 0 as most gratifications don't exceed the threshold
    income_tax_deduction := 0.00;
    
    total_deductions := pension_deduction + income_tax_deduction;
    net_gratification := gratification_amount - total_deductions;    

    -- Insert or update gratification calculation
    INSERT INTO gratification_calculations (
        company_id,
        employee_id,
        year,
        period,
        period_start_date,
        period_end_date,
        payment_date,
        employee_basic_salary,
        employee_labor_regime_id,
        employee_hire_date,
        basic_salary_amount,
        regular_bonuses_amount,
        computed_salary,
        months_worked,
        days_worked,
        total_days_in_period,
        gratification_amount,
        regime_gratification_rate,
        pension_deduction,
        income_tax_deduction,
        total_deductions,
        net_gratification,
        status
    ) VALUES (
        company_uuid,
        employee_uuid,
        year_param,
        period_param,
        period_start,
        period_end,
        payment_date,
        emp_basic_salary,
        emp_labor_regime_id,
        emp_hire_date,
        basic_amount,
        bonuses_amount,
        computed_salary,
        months_worked,
        days_worked,
        total_days,
        gratification_amount,
        regime_rate,
        pension_deduction,
        income_tax_deduction,
        total_deductions,
        net_gratification,
        'CALCULATED'
    )
    ON CONFLICT (company_id, employee_id, year, period)
    DO UPDATE SET
        period_start_date = EXCLUDED.period_start_date,
        period_end_date = EXCLUDED.period_end_date,
        payment_date = EXCLUDED.payment_date,
        employee_basic_salary = EXCLUDED.employee_basic_salary,
        employee_labor_regime_id = EXCLUDED.employee_labor_regime_id,
        basic_salary_amount = EXCLUDED.basic_salary_amount,
        regular_bonuses_amount = EXCLUDED.regular_bonuses_amount,
        computed_salary = EXCLUDED.computed_salary,
        months_worked = EXCLUDED.months_worked,
        days_worked = EXCLUDED.days_worked,
        total_days_in_period = EXCLUDED.total_days_in_period,
        gratification_amount = EXCLUDED.gratification_amount,
        regime_gratification_rate = EXCLUDED.regime_gratification_rate,
        pension_deduction = EXCLUDED.pension_deduction,
        income_tax_deduction = EXCLUDED.income_tax_deduction,
        total_deductions = EXCLUDED.total_deductions,
        net_gratification = EXCLUDED.net_gratification,
        status = 'CALCULATED',
        calculated_at = NOW(),
        updated_at = NOW()
    RETURNING id INTO calculation_id;
    
    RETURN calculation_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
-- Function to calculate vacation balance for an employee
CREATE OR REPLACE FUNCTION calculate_vacation_balance(
    employee_uuid UUID,
    vacation_year_param INTEGER
)
RETURNS UUID AS $$
DECLARE
    -- Employee data
    emp_basic_salary DECIMAL(10,2);
    emp_labor_regime_id UUID;
    emp_hire_date DATE;
    
    -- Vacation year dates
    year_start DATE;
    year_end DATE;
    
    -- Calculation variables
    total_vacation_days INTEGER;
    earned_days DECIMAL(4,2);
    used_days DECIMAL(4,2) := 0.00; -- Would be calculated from vacation_usage
    remaining_days DECIMAL(4,2);
    daily_rate DECIMAL(10,2);
    monetary_value DECIMAL(10,2);
    compensation_rate DECIMAL(4,2) := 1.00;
    total_compensation DECIMAL(10,2);
    
    -- Company and result
    company_uuid UUID;
    balance_id UUID;
BEGIN
    -- Get employee data
    SELECT 
        e.company_id,
        e.basic_salary,
        e.labor_regime_id,
        e.hire_date,
        lr.vacation_days
    INTO 
        company_uuid,
        emp_basic_salary,
        emp_labor_regime_id,
        emp_hire_date,
        total_vacation_days
    FROM employees e
    INNER JOIN labor_regimes lr ON lr.id = e.labor_regime_id
    WHERE e.id = employee_uuid;
    
    -- Calculate vacation year dates (from hire date anniversary)
    year_start := MAKE_DATE(vacation_year_param, EXTRACT(MONTH FROM emp_hire_date)::INTEGER, EXTRACT(DAY FROM emp_hire_date)::INTEGER);
    year_end := year_start + INTERVAL '1 year' - INTERVAL '1 day';
    
    -- Calculate earned days (proportional if not full year)
    IF CURRENT_DATE >= year_end THEN
        earned_days := total_vacation_days;
    ELSE
        -- Proportional calculation
        earned_days := total_vacation_days * (CURRENT_DATE - year_start + 1) / 365.0;
    END IF;
    
    -- Get used days from vacation_usage table
    SELECT COALESCE(SUM(days_used), 0) INTO used_days
    FROM vacation_usage vu
    INNER JOIN vacation_balances vb ON vb.id = vu.vacation_balance_id
    WHERE vb.employee_id = employee_uuid 
    AND vb.vacation_year = vacation_year_param;
    
    -- Calculate remaining days
    remaining_days := GREATEST(earned_days - used_days, 0);
    
    -- Calculate daily vacation rate (monthly salary / 30)
    daily_rate := emp_basic_salary / 30.0;
    
    -- Calculate monetary value of remaining days
    monetary_value := remaining_days * daily_rate;
    
    -- Calculate total compensation (with 1/3 additional if not taken)
    total_compensation := monetary_value * compensation_rate;    

    -- Insert or update vacation balance
    INSERT INTO vacation_balances (
        company_id,
        employee_id,
        vacation_year,
        year_start_date,
        year_end_date,
        employee_basic_salary,
        employee_labor_regime_id,
        employee_hire_date,
        total_vacation_days,
        earned_days,
        used_days,
        remaining_days,
        daily_vacation_rate,
        monetary_value,
        compensation_rate,
        total_compensation,
        is_current
    ) VALUES (
        company_uuid,
        employee_uuid,
        vacation_year_param,
        year_start,
        year_end,
        emp_basic_salary,
        emp_labor_regime_id,
        emp_hire_date,
        total_vacation_days,
        earned_days,
        used_days,
        remaining_days,
        daily_rate,
        monetary_value,
        compensation_rate,
        total_compensation,
        true
    )
    ON CONFLICT (company_id, employee_id, vacation_year)
    DO UPDATE SET
        year_start_date = EXCLUDED.year_start_date,
        year_end_date = EXCLUDED.year_end_date,
        employee_basic_salary = EXCLUDED.employee_basic_salary,
        employee_labor_regime_id = EXCLUDED.employee_labor_regime_id,
        total_vacation_days = EXCLUDED.total_vacation_days,
        earned_days = EXCLUDED.earned_days,
        used_days = EXCLUDED.used_days,
        remaining_days = EXCLUDED.remaining_days,
        daily_vacation_rate = EXCLUDED.daily_vacation_rate,
        monetary_value = EXCLUDED.monetary_value,
        compensation_rate = EXCLUDED.compensation_rate,
        total_compensation = EXCLUDED.total_compensation,
        last_calculation_date = NOW(),
        updated_at = NOW()
    RETURNING id INTO balance_id;
    
    RETURN balance_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
-- Function to calculate complete liquidation for an employee
CREATE OR REPLACE FUNCTION calculate_liquidation(
    employee_uuid UUID,
    termination_date_param DATE,
    termination_reason_param VARCHAR(100),
    termination_type_param VARCHAR(20)
)
RETURNS UUID AS $$
DECLARE
    -- Employee data
    emp_basic_salary DECIMAL(10,2);
    emp_labor_regime_id UUID;
    emp_labor_regime_code VARCHAR(2);
    emp_hire_date DATE;
    years_of_service DECIMAL(6,2);
    
    -- Benefit calculations
    vacation_pay DECIMAL(10,2) := 0.00;
    truncated_gratification DECIMAL(10,2) := 0.00;
    cts_amount DECIMAL(10,2) := 0.00;
    indemnification DECIMAL(10,2) := 0.00;
    other_benefits DECIMAL(10,2) := 0.00;
    total_benefits DECIMAL(10,2);
    
    -- Deductions
    pending_loans DECIMAL(10,2) := 0.00;
    other_deductions DECIMAL(10,2) := 0.00;
    total_deductions DECIMAL(10,2);
    net_amount DECIMAL(10,2);
    
    -- Company and result
    company_uuid UUID;
    liquidation_id UUID;
BEGIN
    -- Get employee data
    SELECT 
        e.company_id,
        e.basic_salary,
        e.labor_regime_id,
        lr.code,
        e.hire_date
    INTO 
        company_uuid,
        emp_basic_salary,
        emp_labor_regime_id,
        emp_labor_regime_code,
        emp_hire_date
    FROM employees e
    INNER JOIN labor_regimes lr ON lr.id = e.labor_regime_id
    WHERE e.id = employee_uuid;
    
    -- Calculate years of service
    years_of_service := (termination_date_param - emp_hire_date) / 365.0;
    
    -- Calculate vacation pay (remaining vacation days)
    SELECT COALESCE(total_compensation, 0) INTO vacation_pay
    FROM vacation_balances
    WHERE employee_id = employee_uuid AND is_current = true;
    
    -- Calculate truncated gratification (proportional to months worked in current period)
    -- This would need more complex logic to determine current gratification period
    -- For simplicity, we'll calculate based on months worked in current year
    truncated_gratification := emp_basic_salary * (EXTRACT(MONTH FROM termination_date_param) / 12.0);
    
    -- Calculate CTS (current accumulated amount)
    SELECT COALESCE(cts_amount, 0) INTO cts_amount
    FROM cts_calculations
    WHERE employee_id = employee_uuid
    ORDER BY calculated_at DESC
    LIMIT 1;
    
    -- Calculate indemnification based on termination type and regime
    IF termination_type_param = 'DISMISSAL' THEN
        IF emp_labor_regime_code = '01' THEN -- General regime
            -- 1.5 monthly salaries per year (max 12 salaries)
            indemnification := LEAST(emp_basic_salary * 1.5 * years_of_service, emp_basic_salary * 12);
        ELSIF emp_labor_regime_code = '16' THEN -- Micro REMYPE
            -- 10 daily salaries per year (max 90 daily salaries)
            indemnification := LEAST((emp_basic_salary / 30) * 10 * years_of_service, (emp_basic_salary / 30) * 90);
        ELSIF emp_labor_regime_code = '17' THEN -- Small REMYPE
            -- 20 daily salaries per year (max 120 daily salaries)
            indemnification := LEAST((emp_basic_salary / 30) * 20 * years_of_service, (emp_basic_salary / 30) * 120);
        END IF;
    END IF;   
    -- Calculate totals
    total_benefits := vacation_pay + truncated_gratification + cts_amount + indemnification + other_benefits;
    total_deductions := pending_loans + other_deductions;
    net_amount := total_benefits - total_deductions;
    
    -- Insert liquidation calculation
    INSERT INTO liquidations (
        company_id,
        employee_id,
        termination_date,
        termination_reason,
        termination_type,
        employee_basic_salary,
        employee_labor_regime_id,
        employee_hire_date,
        years_of_service,
        vacation_pay,
        truncated_gratification,
        cts_amount,
        indemnification,
        other_benefits,
        total_benefits,
        pending_loans,
        other_deductions,
        total_deductions,
        net_amount,
        status
    ) VALUES (
        company_uuid,
        employee_uuid,
        termination_date_param,
        termination_reason_param,
        termination_type_param,
        emp_basic_salary,
        emp_labor_regime_id,
        emp_hire_date,
        years_of_service,
        vacation_pay,
        truncated_gratification,
        cts_amount,
        indemnification,
        other_benefits,
        total_benefits,
        pending_loans,
        other_deductions,
        total_deductions,
        net_amount,
        'CALCULATED'
    )
    ON CONFLICT (company_id, employee_id, termination_date)
    DO UPDATE SET
        termination_reason = EXCLUDED.termination_reason,
        termination_type = EXCLUDED.termination_type,
        employee_basic_salary = EXCLUDED.employee_basic_salary,
        employee_labor_regime_id = EXCLUDED.employee_labor_regime_id,
        years_of_service = EXCLUDED.years_of_service,
        vacation_pay = EXCLUDED.vacation_pay,
        truncated_gratification = EXCLUDED.truncated_gratification,
        cts_amount = EXCLUDED.cts_amount,
        indemnification = EXCLUDED.indemnification,
        other_benefits = EXCLUDED.other_benefits,
        total_benefits = EXCLUDED.total_benefits,
        pending_loans = EXCLUDED.pending_loans,
        other_deductions = EXCLUDED.other_deductions,
        total_deductions = EXCLUDED.total_deductions,
        net_amount = EXCLUDED.net_amount,
        status = 'CALCULATED',
        calculated_at = NOW(),
        updated_at = NOW()
    RETURNING id INTO liquidation_id;
    
    RETURN liquidation_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
-- Add comments for documentation
COMMENT ON TABLE cts_calculations IS 'Cálculos de CTS (Compensación por Tiempo de Servicios) por empleado y período';
COMMENT ON TABLE gratification_calculations IS 'Cálculos de gratificaciones de julio y diciembre por empleado';
COMMENT ON TABLE vacation_balances IS 'Saldos de vacaciones por empleado y año vacacional';
COMMENT ON TABLE vacation_usage IS 'Registro de uso de vacaciones por empleado';
COMMENT ON TABLE liquidations IS 'Liquidaciones de beneficios sociales por cese de empleados';

COMMENT ON COLUMN cts_calculations.computed_salary IS 'Remuneración computable: básico + asignación familiar + 1/6 gratificación';
COMMENT ON COLUMN cts_calculations.regime_cts_rate IS 'Tasa de CTS según régimen: 1.0 general, 0.5 pequeña REMYPE, 0.15 construcción';
COMMENT ON COLUMN gratification_calculations.regime_gratification_rate IS 'Tasa de gratificación según régimen: 1.0 general, 0.5 pequeña REMYPE, 0.0 micro REMYPE';
COMMENT ON COLUMN vacation_balances.total_vacation_days IS 'Días de vacaciones anuales: 30 general, 15 REMYPE';
COMMENT ON COLUMN vacation_balances.compensation_rate IS 'Tasa de compensación: 1.0 normal, 1.33 si no se toman';
COMMENT ON COLUMN liquidations.indemnification IS 'Indemnización por despido según régimen laboral';
COMMENT ON COLUMN liquidations.years_of_service IS 'Años de servicio para cálculo de indemnización';