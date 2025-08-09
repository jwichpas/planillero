-- Implement labor regime specific calculations for Sistema de Planillas Peru
-- Migration: 20250109000000_implement_labor_regime_calculations.sql
-- Task: 11.9 Implement labor regime specific calculations
-- Requirements: 1, 2, 3, 4, 5, 6
-- References: docs/regimenes-laborales-peru.md

-- Create regime calculation rules table for different calculation methods
CREATE TABLE IF NOT EXISTS regime_calculation_rules (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    labor_regime_id UUID NOT NULL REFERENCES labor_regimes(id) ON DELETE CASCADE,
    
    -- Rule identification
    rule_type VARCHAR(50) NOT NULL CHECK (rule_type IN (
        'BASIC_SALARY',
        'OVERTIME',
        'GRATIFICATION',
        'CTS',
        'VACATION',
        'FAMILY_ALLOWANCE',
        'NIGHT_SHIFT_BONUS',
        'PRODUCTIVITY_BONUS',
        'INDEMNIFICATION',
        'EMPLOYER_CONTRIBUTIONS',
        'MINIMUM_WAGE'
    )),
    rule_name VARCHAR(255) NOT NULL,
    rule_description TEXT,
    
    -- Calculation formula and parameters
    calculation_formula TEXT NOT NULL, -- Mathematical formula or description
    calculation_function VARCHAR(100), -- PostgreSQL function name if applicable
    
    -- Rule parameters (JSONB for flexibility)
    rule_parameters JSONB DEFAULT '{}',
    
    -- Conditions for rule application
    applies_when JSONB DEFAULT '{}', -- Conditions when this rule applies
    priority INTEGER DEFAULT 1, -- Priority when multiple rules could apply
    
    -- Legal reference
    legal_reference TEXT NOT NULL,
    source_authority VARCHAR(100), -- 'MTPE', 'SUNAT', 'CONVENIO_COLECTIVO'
    
    -- Effective dates
    effective_date DATE NOT NULL DEFAULT CURRENT_DATE,
    end_date DATE,
    is_active BOOLEAN DEFAULT true,
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Constraints
    UNIQUE(labor_regime_id, rule_type, effective_date),
    CHECK (effective_date <= COALESCE(end_date, effective_date))
);

-- Create regime transition rules table for benefit preservation
CREATE TABLE IF NOT EXISTS regime_transition_rules (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Transition identification
    from_regime_id UUID NOT NULL REFERENCES labor_regimes(id) ON DELETE CASCADE,
    to_regime_id UUID NOT NULL REFERENCES labor_regimes(id) ON DELETE CASCADE,
    
    -- Transition conditions
    transition_type VARCHAR(30) NOT NULL CHECK (transition_type IN (
        'COMPANY_GROWTH', -- Company exceeds size limits
        'COMPANY_CHANGE', -- Employee changes companies
        'REGIME_CHANGE', -- Legal regime change
        'VOLUNTARY' -- Voluntary transition
    )),
    
    -- Benefit preservation rules
    preserve_benefits BOOLEAN DEFAULT true,
    preserve_seniority BOOLEAN DEFAULT true,
    preserve_salary_level BOOLEAN DEFAULT true,
    
    -- Specific preservation rules (JSONB for flexibility)
    preservation_rules JSONB DEFAULT '{}',
    
    -- Waiting periods and restrictions
    waiting_period_days INTEGER DEFAULT 0,
    restrictions JSONB DEFAULT '{}',
    
    -- Legal requirements
    requires_employee_consent BOOLEAN DEFAULT false,
    requires_authority_approval BOOLEAN DEFAULT false,
    notification_period_days INTEGER DEFAULT 30,
    
    -- Legal reference
    legal_reference TEXT NOT NULL,
    
    -- Status
    is_active BOOLEAN DEFAULT true,
    effective_date DATE NOT NULL DEFAULT CURRENT_DATE,
    end_date DATE,
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    UNIQUE(from_regime_id, to_regime_id, transition_type, effective_date),
    CHECK (from_regime_id != to_regime_id),
    CHECK (waiting_period_days >= 0),
    CHECK (notification_period_days >= 0)
);

-- Create employee regime history table for tracking transitions
CREATE TABLE IF NOT EXISTS employee_regime_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    
    -- Regime change details
    from_regime_id UUID REFERENCES labor_regimes(id) ON DELETE SET NULL,
    to_regime_id UUID NOT NULL REFERENCES labor_regimes(id) ON DELETE CASCADE,
    transition_type VARCHAR(30) NOT NULL,
    
    -- Change dates
    effective_date DATE NOT NULL,
    notification_date DATE,
    approval_date DATE,
    
    -- Change context
    change_reason TEXT,
    change_justification TEXT,
    
    -- Benefit preservation
    benefits_preserved JSONB DEFAULT '{}', -- What benefits were preserved
    salary_adjustment DECIMAL(10,4) DEFAULT 0, -- Salary adjustment amount
    
    -- Approval workflow
    requested_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    approved_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Employee consent
    employee_consent_given BOOLEAN DEFAULT false,
    employee_consent_date DATE,
    
    -- Status
    status VARCHAR(20) DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'APPROVED', 'REJECTED', 'ACTIVE', 'CANCELLED')),
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_regime_calculation_rules_regime_id ON regime_calculation_rules(labor_regime_id);
CREATE INDEX IF NOT EXISTS idx_regime_calculation_rules_type ON regime_calculation_rules(rule_type);
CREATE INDEX IF NOT EXISTS idx_regime_calculation_rules_effective_date ON regime_calculation_rules(effective_date);
CREATE INDEX IF NOT EXISTS idx_regime_calculation_rules_active ON regime_calculation_rules(is_active);

CREATE INDEX IF NOT EXISTS idx_regime_transition_rules_from_regime ON regime_transition_rules(from_regime_id);
CREATE INDEX IF NOT EXISTS idx_regime_transition_rules_to_regime ON regime_transition_rules(to_regime_id);
CREATE INDEX IF NOT EXISTS idx_regime_transition_rules_type ON regime_transition_rules(transition_type);
CREATE INDEX IF NOT EXISTS idx_regime_transition_rules_active ON regime_transition_rules(is_active);

CREATE INDEX IF NOT EXISTS idx_employee_regime_history_employee_id ON employee_regime_history(employee_id);
CREATE INDEX IF NOT EXISTS idx_employee_regime_history_company_id ON employee_regime_history(company_id);
CREATE INDEX IF NOT EXISTS idx_employee_regime_history_effective_date ON employee_regime_history(effective_date);
CREATE INDEX IF NOT EXISTS idx_employee_regime_history_status ON employee_regime_history(status);

-- Enable Row Level Security (RLS)
ALTER TABLE regime_calculation_rules ENABLE ROW LEVEL SECURITY;
ALTER TABLE regime_transition_rules ENABLE ROW LEVEL SECURITY;
ALTER TABLE employee_regime_history ENABLE ROW LEVEL SECURITY;

-- RLS Policies for regime calculation rules
CREATE POLICY "Authenticated users can view regime calculation rules" ON regime_calculation_rules
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Only system admins can manage regime calculation rules" ON regime_calculation_rules
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM company_users 
            WHERE user_id = auth.uid() AND role = 'OWNER'
        )
    );

-- RLS Policies for regime transition rules
CREATE POLICY "Authenticated users can view regime transition rules" ON regime_transition_rules
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Only system admins can manage regime transition rules" ON regime_transition_rules
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM company_users 
            WHERE user_id = auth.uid() AND role = 'OWNER'
        )
    );

-- RLS Policies for employee regime history
CREATE POLICY "Users can view regime history for their companies" ON employee_regime_history
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "HR and admins can manage regime history" ON employee_regime_history
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

-- Create triggers for updated_at columns
CREATE TRIGGER update_regime_calculation_rules_updated_at 
    BEFORE UPDATE ON regime_calculation_rules 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_regime_transition_rules_updated_at 
    BEFORE UPDATE ON regime_transition_rules 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_employee_regime_history_updated_at 
    BEFORE UPDATE ON employee_regime_history 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Insert regime calculation rules for General Regime (01)
INSERT INTO regime_calculation_rules (
    labor_regime_id,
    rule_type,
    rule_name,
    rule_description,
    calculation_formula,
    rule_parameters,
    legal_reference,
    source_authority
) 
SELECT 
    lr.id,
    'MINIMUM_WAGE',
    'Remuneración Mínima Vital',
    'Salario básico no puede ser menor a la RMV vigente',
    'basic_salary >= get_legal_parameter(''RMV'')',
    '{"minimum_amount": 1130.00, "currency": "PEN"}'::jsonb,
    'D.S. 003-2024-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '01'

UNION ALL

SELECT 
    lr.id,
    'GRATIFICATION',
    'Gratificación Completa',
    'Gratificación equivale a una remuneración mensual completa',
    'gratification = basic_salary + family_allowance + (overtime_avg / 6)',
    '{"rate": 1.0, "includes_overtime": true, "minimum_months": 6}'::jsonb,
    'Ley N° 27735',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '01'

UNION ALL

SELECT 
    lr.id,
    'CTS',
    'CTS Completa',
    'CTS = (Básico + Asignación Familiar + 1/6 Gratificación) × meses / 12',
    'cts = (basic_salary + family_allowance + gratification/6) * months / 12',
    '{"rate": 1.0, "includes_gratification_sixth": true, "deposits_per_year": 2}'::jsonb,
    'D.S. 001-97-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '01'

UNION ALL

SELECT 
    lr.id,
    'VACATION',
    'Vacaciones 30 días',
    'Trabajadores tienen derecho a 30 días calendario de vacaciones',
    'vacation_days = 30',
    '{"days_per_year": 30, "proportional": true, "monetary_compensation": true}'::jsonb,
    'D.L. 713',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '01'

UNION ALL

SELECT 
    lr.id,
    'OVERTIME',
    'Horas Extras Régimen General',
    'Horas extras: 25% diurnas, 35% nocturnas, máximo 48 horas mensuales',
    'overtime_pay = regular_rate * hours * (1 + overtime_rate/100)',
    '{"day_rate": 25, "night_rate": 35, "max_hours_monthly": 48}'::jsonb,
    'D.S. 007-2002-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '01'

UNION ALL

SELECT 
    lr.id,
    'INDEMNIFICATION',
    'Indemnización por Despido',
    'Indemnización: 1.5 sueldos por año, máximo 12 sueldos',
    'indemnification = min(years_worked * 1.5 * monthly_salary, 12 * monthly_salary)',
    '{"rate_per_year": 1.5, "max_months": 12, "calculation_base": "monthly_salary"}'::jsonb,
    'D.L. 728',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '01';

-- Insert regime calculation rules for REMYPE Microempresa (16)
INSERT INTO regime_calculation_rules (
    labor_regime_id,
    rule_type,
    rule_name,
    rule_description,
    calculation_formula,
    rule_parameters,
    legal_reference,
    source_authority
) 
SELECT 
    lr.id,
    'MINIMUM_WAGE',
    'RMV Microempresa',
    'Salario básico no puede ser menor a la RMV vigente',
    'basic_salary >= get_legal_parameter(''RMV'')',
    '{"minimum_amount": 1130.00, "currency": "PEN"}'::jsonb,
    'D.S. 008-2008-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '16'

UNION ALL

SELECT 
    lr.id,
    'GRATIFICATION',
    'Sin Gratificación',
    'Microempresas no otorgan gratificaciones',
    'gratification = 0',
    '{"rate": 0.0, "reason": "microempresa_exemption"}'::jsonb,
    'D.S. 008-2008-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '16'

UNION ALL

SELECT 
    lr.id,
    'CTS',
    'Sin CTS',
    'Microempresas no otorgan CTS',
    'cts = 0',
    '{"rate": 0.0, "reason": "microempresa_exemption"}'::jsonb,
    'D.S. 008-2008-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '16'

UNION ALL

SELECT 
    lr.id,
    'VACATION',
    'Vacaciones 15 días',
    'Trabajadores REMYPE tienen derecho a 15 días calendario de vacaciones',
    'vacation_days = 15',
    '{"days_per_year": 15, "proportional": true, "monetary_compensation": true}'::jsonb,
    'D.S. 008-2008-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '16'

UNION ALL

SELECT 
    lr.id,
    'INDEMNIFICATION',
    'Indemnización Microempresa',
    'Indemnización: 10 remuneraciones diarias por año, máximo 90 días',
    'indemnification = min(years_worked * 10 * daily_salary, 90 * daily_salary)',
    '{"rate_per_year": 10, "max_days": 90, "calculation_base": "daily_salary"}'::jsonb,
    'D.S. 008-2008-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '16';

-- Insert regime calculation rules for REMYPE Pequeña Empresa (17)
INSERT INTO regime_calculation_rules (
    labor_regime_id,
    rule_type,
    rule_name,
    rule_description,
    calculation_formula,
    rule_parameters,
    legal_reference,
    source_authority
) 
SELECT 
    lr.id,
    'MINIMUM_WAGE',
    'RMV Pequeña Empresa',
    'Salario básico no puede ser menor a la RMV vigente',
    'basic_salary >= get_legal_parameter(''RMV'')',
    '{"minimum_amount": 1130.00, "currency": "PEN"}'::jsonb,
    'D.S. 008-2008-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '17'

UNION ALL

SELECT 
    lr.id,
    'GRATIFICATION',
    'Media Gratificación',
    'Pequeñas empresas otorgan media remuneración en julio y diciembre',
    'gratification = (basic_salary + family_allowance) * 0.5',
    '{"rate": 0.5, "periods": ["july", "december"]}'::jsonb,
    'D.S. 008-2008-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '17'

UNION ALL

SELECT 
    lr.id,
    'CTS',
    'CTS Reducida',
    'CTS: 15 remuneraciones diarias por año, tope 90 remuneraciones diarias',
    'cts = min(months_worked * 15 * daily_salary / 12, 90 * daily_salary)',
    '{"rate": 0.5, "max_days": 90, "calculation_method": "daily_salary"}'::jsonb,
    'D.S. 008-2008-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '17'

UNION ALL

SELECT 
    lr.id,
    'VACATION',
    'Vacaciones 15 días',
    'Trabajadores REMYPE tienen derecho a 15 días calendario de vacaciones',
    'vacation_days = 15',
    '{"days_per_year": 15, "proportional": true, "monetary_compensation": true}'::jsonb,
    'D.S. 008-2008-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '17'

UNION ALL

SELECT 
    lr.id,
    'INDEMNIFICATION',
    'Indemnización Pequeña Empresa',
    'Indemnización: 20 remuneraciones diarias por año, máximo 120 días',
    'indemnification = min(years_worked * 20 * daily_salary, 120 * daily_salary)',
    '{"rate_per_year": 20, "max_days": 120, "calculation_base": "daily_salary"}'::jsonb,
    'D.S. 008-2008-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '17';

-- Insert regime calculation rules for Mining Regime (20)
INSERT INTO regime_calculation_rules (
    labor_regime_id,
    rule_type,
    rule_name,
    rule_description,
    calculation_formula,
    rule_parameters,
    legal_reference,
    source_authority
) 
SELECT 
    lr.id,
    'MINIMUM_WAGE',
    'Remuneración Mínima Minera',
    'Salario básico no puede ser menor a RMV + 25%',
    'basic_salary >= get_legal_parameter(''MIN_WAGE_MINING'')',
    '{"minimum_amount": 1412.50, "multiplier": 1.25, "base": "RMV"}'::jsonb,
    'D.S. 030-989-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '20'

UNION ALL

SELECT 
    lr.id,
    'GRATIFICATION',
    'Gratificación Minera Completa',
    'Gratificación completa más bonificaciones especiales del sector',
    'gratification = basic_salary + family_allowance + mining_bonus',
    '{"rate": 1.0, "includes_sector_bonus": true, "special_allowances": true}'::jsonb,
    'D.S. 030-989-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '20'

UNION ALL

SELECT 
    lr.id,
    'CTS',
    'CTS Minera Completa',
    'CTS completa con consideración de bonificaciones mineras',
    'cts = (basic_salary + family_allowance + mining_allowances + gratification/6) * months / 12',
    '{"rate": 1.0, "includes_mining_allowances": true, "special_calculation": true}'::jsonb,
    'D.S. 030-989-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '20'

UNION ALL

SELECT 
    lr.id,
    'VACATION',
    'Vacaciones Mineras 30 días',
    'Trabajadores mineros tienen derecho a 30 días calendario de vacaciones',
    'vacation_days = 30',
    '{"days_per_year": 30, "proportional": true, "includes_mining_bonus": true}'::jsonb,
    'D.S. 030-989-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '20'

UNION ALL

SELECT 
    lr.id,
    'PRODUCTIVITY_BONUS',
    'Bonificación por Productividad Minera',
    'Bonificación especial por productividad en actividades mineras',
    'productivity_bonus = basic_salary * productivity_rate / 100',
    '{"max_rate": 20, "calculation_base": "basic_salary", "performance_based": true}'::jsonb,
    'D.S. 030-989-TR',
    'MTPE'
FROM labor_regimes lr WHERE lr.code = '20';

-- Insert regime calculation rules for Construction Civil (21)
INSERT INTO regime_calculation_rules (
    labor_regime_id,
    rule_type,
    rule_name,
    rule_description,
    calculation_formula,
    rule_parameters,
    legal_reference,
    source_authority
) 
SELECT 
    lr.id,
    'MINIMUM_WAGE',
    'Jornal Básico Construcción Civil',
    'Jornal básico según categoría: Operario, Oficial, Peón',
    'daily_wage >= get_construction_minimum_wage(worker_category)',
    '{"operario": 86.80, "oficial": 68.10, "peon": 61.30, "currency": "PEN"}'::jsonb,
    'Convención Colectiva 2024-2025',
    'CONVENIO_COLECTIVO'
FROM labor_regimes lr WHERE lr.code = '21'

UNION ALL

SELECT 
    lr.id,
    'GRATIFICATION',
    'Gratificación Construcción Civil',
    'Fiestas Patrias: 40 jornales (7 meses), Navidad: 40 jornales (5 meses)',
    'gratification = daily_wage * 40 * (months_worked >= required_months ? 1 : months_worked/required_months)',
    '{"fiestas_patrias": {"amount": 40, "required_months": 7}, "navidad": {"amount": 40, "required_months": 5}}',
    'Convención Colectiva 2024-2025',
    'CONVENIO_COLECTIVO'
FROM labor_regimes lr WHERE lr.code = '21'

UNION ALL

SELECT 
    lr.id,
    'CTS',
    'CTS Construcción Civil',
    'CTS: 15% de las remuneraciones básicas durante el periodo trabajado',
    'cts = total_basic_wages * 0.15',
    '{"rate": 0.15, "calculation_base": "total_basic_wages", "method": "percentage"}'::jsonb,
    'Convención Colectiva 2024-2025',
    'CONVENIO_COLECTIVO'
FROM labor_regimes lr WHERE lr.code = '21'

UNION ALL

SELECT 
    lr.id,
    'VACATION',
    'Vacaciones Construcción Civil',
    'Vacaciones: 30 días + compensación vacacional 10% del salario básico anual',
    'vacation_compensation = annual_basic_salary * 0.10',
    '{"days_per_year": 30, "compensation_rate": 0.10, "calculation_base": "annual_basic_salary"}'::jsonb,
    'Convención Colectiva 2024-2025',
    'CONVENIO_COLECTIVO'
FROM labor_regimes lr WHERE lr.code = '21'

UNION ALL

SELECT 
    lr.id,
    'PRODUCTIVITY_BONUS',
    'BUC - Bonificación Unificada de la Construcción',
    'BUC: 32% operarios, 30% oficiales y peones del jornal básico',
    'buc = daily_wage * (worker_category == ''operario'' ? 0.32 : 0.30)',
    '{"operario_rate": 0.32, "oficial_peon_rate": 0.30, "calculation_base": "daily_wage"}'::jsonb,
    'Convención Colectiva 2024-2025',
    'CONVENIO_COLECTIVO'
FROM labor_regimes lr WHERE lr.code = '21'

ON CONFLICT (labor_regime_id, rule_type, effective_date) DO NOTHING;

-- Insert regime transition rules
INSERT INTO regime_transition_rules (
    from_regime_id,
    to_regime_id,
    transition_type,
    preserve_benefits,
    preserve_seniority,
    preserve_salary_level,
    preservation_rules,
    waiting_period_days,
    requires_employee_consent,
    notification_period_days,
    legal_reference
)
-- Microempresa to Pequeña Empresa (growth transition)
SELECT 
    lr_from.id,
    lr_to.id,
    'COMPANY_GROWTH',
    true,
    true,
    true,
    '{"benefits_to_preserve": ["seniority", "salary_level"], "new_benefits": ["half_gratification", "reduced_cts"], "grace_period_years": 1}'::jsonb,
    0,
    false,
    30,
    'D.S. 008-2008-TR'
FROM labor_regimes lr_from, labor_regimes lr_to
WHERE lr_from.code = '16' AND lr_to.code = '17'

UNION ALL

-- Pequeña Empresa to General Regime (growth transition)
SELECT 
    lr_from.id,
    lr_to.id,
    'COMPANY_GROWTH',
    true,
    true,
    true,
    '{"benefits_to_preserve": ["seniority", "salary_level"], "new_benefits": ["full_gratification", "full_cts"], "grace_period_years": 3}'::jsonb,
    0,
    false,
    30,
    'D.S. 008-2008-TR'
FROM labor_regimes lr_from, labor_regimes lr_to
WHERE lr_from.code = '17' AND lr_to.code = '01'

UNION ALL

-- General Regime to REMYPE (company downsizing - restricted)
SELECT 
    lr_from.id,
    lr_to.id,
    'COMPANY_CHANGE',
    true,
    true,
    true,
    '{"restriction": "cannot_downgrade_existing_workers", "new_workers_only": true, "waiting_period_after_termination": 365}'::jsonb,
    365,
    true,
    60,
    'D.S. 008-2008-TR'
FROM labor_regimes lr_from, labor_regimes lr_to
WHERE lr_from.code = '01' AND lr_to.code = '17'

UNION ALL

-- Mining to General Regime (sector change)
SELECT 
    lr_from.id,
    lr_to.id,
    'COMPANY_CHANGE',
    true,
    true,
    false, -- Salary may need adjustment due to mining premium
    '{"salary_adjustment": "remove_mining_premium", "preserve_base_benefits": true}'::jsonb,
    0,
    true,
    30,
    'D.S. 030-989-TR'
FROM labor_regimes lr_from, labor_regimes lr_to
WHERE lr_from.code = '20' AND lr_to.code = '01'

UNION ALL

-- Construction Civil to General Regime (sector change)
SELECT 
    lr_from.id,
    lr_to.id,
    'COMPANY_CHANGE',
    true,
    true,
    false, -- Different salary structure
    '{"salary_adjustment": "convert_daily_to_monthly", "preserve_seniority": true}'::jsonb,
    0,
    true,
    30,
    'Convención Colectiva 2024-2025'
FROM labor_regimes lr_from, labor_regimes lr_to
WHERE lr_from.code = '21' AND lr_to.code = '01';

-- Create function to calculate regime-specific gratification
CREATE OR REPLACE FUNCTION calculate_regime_gratification(
    p_employee_id UUID,
    p_period_year INTEGER,
    p_period_month INTEGER, -- 7 for July, 12 for December
    p_company_id UUID
)
RETURNS TABLE (
    gratification_amount DECIMAL(10,4),
    calculation_details JSONB,
    legal_compliance BOOLEAN,
    compliance_notes TEXT[]
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    emp_record RECORD;
    regime_rule RECORD;
    base_amount DECIMAL(10,4) := 0;
    final_amount DECIMAL(10,4) := 0;
    details JSONB := '{}';
    compliance_ok BOOLEAN := true;
    notes TEXT[] := '{}';
    months_worked INTEGER;
    family_allowance_amount DECIMAL(10,4);
BEGIN
    -- Get employee and regime information
    SELECT 
        e.*,
        lr.code as regime_code,
        lr.description as regime_description
    INTO emp_record
    FROM employees e
    JOIN labor_regimes lr ON e.labor_regime_id = lr.id
    WHERE e.id = p_employee_id AND e.company_id = p_company_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Employee not found';
    END IF;
    
    -- Get regime-specific gratification rule
    SELECT * INTO regime_rule
    FROM regime_calculation_rules rcr
    JOIN labor_regimes lr ON rcr.labor_regime_id = lr.id
    WHERE lr.code = emp_record.regime_code
    AND rcr.rule_type = 'GRATIFICATION'
    AND rcr.is_active = true
    AND rcr.effective_date <= CURRENT_DATE
    AND (rcr.end_date IS NULL OR rcr.end_date > CURRENT_DATE)
    ORDER BY rcr.effective_date DESC
    LIMIT 1;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No gratification rule found for regime %', emp_record.regime_code;
    END IF;
    
    -- Calculate months worked in the semester
    IF p_period_month = 7 THEN -- July gratification (Jan-Jun)
        months_worked := LEAST(6, EXTRACT(MONTH FROM AGE(
            DATE(p_period_year || '-06-30'),
            GREATEST(emp_record.hire_date, DATE(p_period_year || '-01-01'))
        )));
    ELSE -- December gratification (Jul-Dec)
        months_worked := LEAST(6, EXTRACT(MONTH FROM AGE(
            DATE(p_period_year || '-12-31'),
            GREATEST(emp_record.hire_date, DATE(p_period_year || '-07-01'))
        )));
    END IF;
    
    -- Get family allowance
    SELECT COALESCE(parameter_value, 113.0) INTO family_allowance_amount
    FROM legal_parameters 
    WHERE parameter_key = 'FAMILY_ALLOWANCE' AND is_active = true;
    
    -- Calculate based on regime
    CASE emp_record.regime_code
        WHEN '01' THEN -- General Regime: Full gratification
            IF months_worked >= 6 THEN
                base_amount := emp_record.basic_salary + 
                              (CASE WHEN emp_record.has_family_allowance THEN family_allowance_amount ELSE 0 END);
                final_amount := base_amount;
            ELSE
                -- Proportional gratification
                base_amount := emp_record.basic_salary + 
                              (CASE WHEN emp_record.has_family_allowance THEN family_allowance_amount ELSE 0 END);
                final_amount := base_amount * months_worked / 6.0;
                notes := array_append(notes, 'Gratificación proporcional por ' || months_worked || ' meses trabajados');
            END IF;
            
        WHEN '16' THEN -- Microempresa: No gratification
            final_amount := 0;
            notes := array_append(notes, 'Microempresas no otorgan gratificaciones según D.S. 008-2008-TR');
            
        WHEN '17' THEN -- Pequeña Empresa: Half gratification
            IF months_worked >= 6 THEN
                base_amount := emp_record.basic_salary + 
                              (CASE WHEN emp_record.has_family_allowance THEN family_allowance_amount ELSE 0 END);
                final_amount := base_amount * 0.5;
            ELSE
                -- Proportional half gratification
                base_amount := emp_record.basic_salary + 
                              (CASE WHEN emp_record.has_family_allowance THEN family_allowance_amount ELSE 0 END);
                final_amount := base_amount * 0.5 * months_worked / 6.0;
                notes := array_append(notes, 'Media gratificación proporcional por ' || months_worked || ' meses trabajados');
            END IF;
            
        WHEN '20' THEN -- Mining: Full gratification + mining bonuses
            IF months_worked >= 6 THEN
                base_amount := emp_record.basic_salary + 
                              (CASE WHEN emp_record.has_family_allowance THEN family_allowance_amount ELSE 0 END);
                -- Add mining-specific bonuses (simplified)
                final_amount := base_amount * 1.1; -- 10% mining bonus
                notes := array_append(notes, 'Gratificación minera incluye bonificaciones del sector');
            ELSE
                base_amount := emp_record.basic_salary + 
                              (CASE WHEN emp_record.has_family_allowance THEN family_allowance_amount ELSE 0 END);
                final_amount := base_amount * 1.1 * months_worked / 6.0;
                notes := array_append(notes, 'Gratificación minera proporcional con bonificaciones');
            END IF;
            
        WHEN '21' THEN -- Construction Civil: 40 daily wages
            IF (p_period_month = 7 AND months_worked >= 7) OR (p_period_month = 12 AND months_worked >= 5) THEN
                final_amount := emp_record.daily_wage * 40;
            ELSE
                -- Proportional gratification
                DECLARE
                    required_months INTEGER := CASE WHEN p_period_month = 7 THEN 7 ELSE 5 END;
                BEGIN
                    final_amount := emp_record.daily_wage * 40 * months_worked / required_months;
                    notes := array_append(notes, 'Gratificación construcción civil proporcional');
                END;
            END IF;
            
        ELSE
            -- Default to general regime calculation
            final_amount := emp_record.basic_salary;
            notes := array_append(notes, 'Cálculo por régimen general (no específico)');
    END CASE;
    
    -- Build calculation details
    details := jsonb_build_object(
        'regime_code', emp_record.regime_code,
        'regime_description', emp_record.regime_description,
        'period_year', p_period_year,
        'period_month', p_period_month,
        'months_worked', months_worked,
        'basic_salary', emp_record.basic_salary,
        'family_allowance', CASE WHEN emp_record.has_family_allowance THEN family_allowance_amount ELSE 0 END,
        'base_amount', base_amount,
        'final_amount', final_amount,
        'calculation_rule', regime_rule.rule_name,
        'legal_reference', regime_rule.legal_reference
    );
    
    -- Validate compliance
    IF months_worked < 1 THEN
        compliance_ok := false;
        notes := array_append(notes, 'Empleado no cumple tiempo mínimo para gratificación');
    END IF;
    
    RETURN QUERY SELECT final_amount, details, compliance_ok, notes;
END;
$$;

-- Create function to calculate regime-specific CTS
CREATE OR REPLACE FUNCTION calculate_regime_cts(
    p_employee_id UUID,
    p_period_start DATE,
    p_period_end DATE,
    p_company_id UUID
)
RETURNS TABLE (
    cts_amount DECIMAL(10,4),
    calculation_details JSONB,
    legal_compliance BOOLEAN,
    compliance_notes TEXT[]
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    emp_record RECORD;
    regime_rule RECORD;
    base_amount DECIMAL(10,4) := 0;
    final_amount DECIMAL(10,4) := 0;
    details JSONB := '{}';
    compliance_ok BOOLEAN := true;
    notes TEXT[] := '{}';
    months_worked DECIMAL(10,4);
    family_allowance_amount DECIMAL(10,4);
    avg_gratification DECIMAL(10,4) := 0;
BEGIN
    -- Get employee and regime information
    SELECT 
        e.*,
        lr.code as regime_code,
        lr.description as regime_description
    INTO emp_record
    FROM employees e
    JOIN labor_regimes lr ON e.labor_regime_id = lr.id
    WHERE e.id = p_employee_id AND e.company_id = p_company_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Employee not found';
    END IF;
    
    -- Get regime-specific CTS rule
    SELECT * INTO regime_rule
    FROM regime_calculation_rules rcr
    JOIN labor_regimes lr ON rcr.labor_regime_id = lr.id
    WHERE lr.code = emp_record.regime_code
    AND rcr.rule_type = 'CTS'
    AND rcr.is_active = true
    AND rcr.effective_date <= CURRENT_DATE
    AND (rcr.end_date IS NULL OR rcr.end_date > CURRENT_DATE)
    ORDER BY rcr.effective_date DESC
    LIMIT 1;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No CTS rule found for regime %', emp_record.regime_code;
    END IF;
    
    -- Calculate months worked in the period
    months_worked := EXTRACT(EPOCH FROM (p_period_end - p_period_start)) / (30.44 * 24 * 3600); -- Average days per month
    
    -- Get family allowance
    SELECT COALESCE(parameter_value, 113.0) INTO family_allowance_amount
    FROM legal_parameters 
    WHERE parameter_key = 'FAMILY_ALLOWANCE' AND is_active = true;
    
    -- Get average gratification (1/6 of annual gratification)
    SELECT COALESCE(AVG(amount), 0) / 6 INTO avg_gratification
    FROM gratification_calculations gc
    WHERE gc.employee_id = p_employee_id
    AND gc.period_year = EXTRACT(YEAR FROM p_period_end)
    AND gc.is_approved = true;
    
    -- Calculate based on regime
    CASE emp_record.regime_code
        WHEN '01' THEN -- General Regime: Full CTS
            base_amount := emp_record.basic_salary + 
                          (CASE WHEN emp_record.has_family_allowance THEN family_allowance_amount ELSE 0 END) +
                          avg_gratification;
            final_amount := base_amount * months_worked / 12.0;
            
        WHEN '16' THEN -- Microempresa: No CTS
            final_amount := 0;
            notes := array_append(notes, 'Microempresas no otorgan CTS según D.S. 008-2008-TR');
            
        WHEN '17' THEN -- Pequeña Empresa: Reduced CTS (15 daily wages per year, max 90)
            DECLARE
                daily_salary DECIMAL(10,4) := emp_record.basic_salary / 30.0;
                cts_days DECIMAL(10,4);
            BEGIN
                cts_days := LEAST(months_worked * 15 / 12.0, 90);
                final_amount := daily_salary * cts_days;
                notes := array_append(notes, 'CTS REMYPE: ' || cts_days || ' días de remuneración');
            END;
            
        WHEN '20' THEN -- Mining: Full CTS with mining allowances
            base_amount := emp_record.basic_salary + 
                          (CASE WHEN emp_record.has_family_allowance THEN family_allowance_amount ELSE 0 END) +
                          avg_gratification +
                          (emp_record.basic_salary * 0.1); -- 10% mining allowance
            final_amount := base_amount * months_worked / 12.0;
            notes := array_append(notes, 'CTS minera incluye bonificaciones del sector');
            
        WHEN '21' THEN -- Construction Civil: 15% of basic wages
            DECLARE
                total_basic_wages DECIMAL(10,4);
            BEGIN
                -- Get total basic wages for the period (simplified)
                total_basic_wages := emp_record.basic_salary * months_worked;
                final_amount := total_basic_wages * 0.15;
                notes := array_append(notes, 'CTS construcción civil: 15% de remuneraciones básicas');
            END;
            
        ELSE
            -- Default calculation
            base_amount := emp_record.basic_salary;
            final_amount := base_amount * months_worked / 12.0;
            notes := array_append(notes, 'Cálculo CTS por régimen general');
    END CASE;
    
    -- Build calculation details
    details := jsonb_build_object(
        'regime_code', emp_record.regime_code,
        'regime_description', emp_record.regime_description,
        'period_start', p_period_start,
        'period_end', p_period_end,
        'months_worked', months_worked,
        'basic_salary', emp_record.basic_salary,
        'family_allowance', CASE WHEN emp_record.has_family_allowance THEN family_allowance_amount ELSE 0 END,
        'avg_gratification_sixth', avg_gratification,
        'base_amount', base_amount,
        'final_amount', final_amount,
        'calculation_rule', regime_rule.rule_name,
        'legal_reference', regime_rule.legal_reference
    );
    
    -- Validate compliance
    IF months_worked < 1 THEN
        compliance_ok := false;
        notes := array_append(notes, 'Empleado no cumple tiempo mínimo para CTS');
    END IF;
    
    RETURN QUERY SELECT final_amount, details, compliance_ok, notes;
END;
$$;

-- Create function to calculate regime-specific vacation
CREATE OR REPLACE FUNCTION calculate_regime_vacation(
    p_employee_id UUID,
    p_vacation_year INTEGER,
    p_company_id UUID
)
RETURNS TABLE (
    vacation_days INTEGER,
    vacation_amount DECIMAL(10,4),
    calculation_details JSONB,
    legal_compliance BOOLEAN,
    compliance_notes TEXT[]
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    emp_record RECORD;
    regime_rule RECORD;
    days_earned INTEGER := 0;
    vacation_pay DECIMAL(10,4) := 0;
    details JSONB := '{}';
    compliance_ok BOOLEAN := true;
    notes TEXT[] := '{}';
    months_worked INTEGER;
    daily_salary DECIMAL(10,4);
BEGIN
    -- Get employee and regime information
    SELECT 
        e.*,
        lr.code as regime_code,
        lr.description as regime_description
    INTO emp_record
    FROM employees e
    JOIN labor_regimes lr ON e.labor_regime_id = lr.id
    WHERE e.id = p_employee_id AND e.company_id = p_company_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Employee not found';
    END IF;
    
    -- Get regime-specific vacation rule
    SELECT * INTO regime_rule
    FROM regime_calculation_rules rcr
    JOIN labor_regimes lr ON rcr.labor_regime_id = lr.id
    WHERE lr.code = emp_record.regime_code
    AND rcr.rule_type = 'VACATION'
    AND rcr.is_active = true
    AND rcr.effective_date <= CURRENT_DATE
    AND (rcr.end_date IS NULL OR rcr.end_date > CURRENT_DATE)
    ORDER BY rcr.effective_date DESC
    LIMIT 1;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No vacation rule found for regime %', emp_record.regime_code;
    END IF;
    
    -- Calculate months worked in the vacation year
    months_worked := LEAST(12, EXTRACT(MONTH FROM AGE(
        DATE(p_vacation_year || '-12-31'),
        GREATEST(emp_record.hire_date, DATE(p_vacation_year || '-01-01'))
    )));
    
    -- Calculate daily salary
    daily_salary := CASE 
        WHEN emp_record.regime_code = '21' THEN emp_record.daily_wage -- Construction uses daily wage
        ELSE emp_record.basic_salary / 30.0 -- Others use monthly salary / 30
    END;
    
    -- Calculate based on regime
    CASE emp_record.regime_code
        WHEN '01', '20' THEN -- General and Mining: 30 days
            IF months_worked >= 12 THEN
                days_earned := 30;
                vacation_pay := daily_salary * 30;
            ELSE
                days_earned := ROUND(30.0 * months_worked / 12.0);
                vacation_pay := daily_salary * days_earned;
                notes := array_append(notes, 'Vacaciones proporcionales por ' || months_worked || ' meses trabajados');
            END IF;
            
        WHEN '16', '17' THEN -- REMYPE: 15 days
            IF months_worked >= 12 THEN
                days_earned := 15;
                vacation_pay := daily_salary * 15;
            ELSE
                days_earned := ROUND(15.0 * months_worked / 12.0);
                vacation_pay := daily_salary * days_earned;
                notes := array_append(notes, 'Vacaciones REMYPE proporcionales por ' || months_worked || ' meses trabajados');
            END IF;
            
        WHEN '21' THEN -- Construction Civil: 30 days + 10% compensation
            IF months_worked >= 12 THEN
                days_earned := 30;
                vacation_pay := daily_salary * 30;
                -- Add 10% vacation compensation
                vacation_pay := vacation_pay + (emp_record.basic_salary * 12 * 0.10);
                notes := array_append(notes, 'Vacaciones construcción civil incluyen compensación del 10%');
            ELSE
                days_earned := ROUND(30.0 * months_worked / 12.0);
                vacation_pay := daily_salary * days_earned;
                vacation_pay := vacation_pay + (emp_record.basic_salary * months_worked * 0.10);
                notes := array_append(notes, 'Vacaciones construcción civil proporcionales con compensación');
            END IF;
            
        ELSE
            -- Default to 30 days
            days_earned := CASE WHEN months_worked >= 12 THEN 30 ELSE ROUND(30.0 * months_worked / 12.0) END;
            vacation_pay := daily_salary * days_earned;
    END CASE;
    
    -- Build calculation details
    details := jsonb_build_object(
        'regime_code', emp_record.regime_code,
        'regime_description', emp_record.regime_description,
        'vacation_year', p_vacation_year,
        'months_worked', months_worked,
        'daily_salary', daily_salary,
        'days_earned', days_earned,
        'vacation_pay', vacation_pay,
        'calculation_rule', regime_rule.rule_name,
        'legal_reference', regime_rule.legal_reference
    );
    
    -- Validate compliance
    IF months_worked < 1 THEN
        compliance_ok := false;
        notes := array_append(notes, 'Empleado no cumple tiempo mínimo para vacaciones');
    END IF;
    
    RETURN QUERY SELECT days_earned, vacation_pay, details, compliance_ok, notes;
END;
$$;

-- Create function to calculate regime-specific indemnification
CREATE OR REPLACE FUNCTION calculate_regime_indemnification(
    p_employee_id UUID,
    p_termination_date DATE,
    p_termination_reason VARCHAR(50),
    p_company_id UUID
)
RETURNS TABLE (
    indemnification_amount DECIMAL(10,4),
    calculation_details JSONB,
    legal_compliance BOOLEAN,
    compliance_notes TEXT[]
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    emp_record RECORD;
    regime_rule RECORD;
    years_worked DECIMAL(10,4);
    final_amount DECIMAL(10,4) := 0;
    details JSONB := '{}';
    compliance_ok BOOLEAN := true;
    notes TEXT[] := '{}';
    daily_salary DECIMAL(10,4);
    monthly_salary DECIMAL(10,4);
BEGIN
    -- Get employee and regime information
    SELECT 
        e.*,
        lr.code as regime_code,
        lr.description as regime_description
    INTO emp_record
    FROM employees e
    JOIN labor_regimes lr ON e.labor_regime_id = lr.id
    WHERE e.id = p_employee_id AND e.company_id = p_company_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Employee not found';
    END IF;
    
    -- Get regime-specific indemnification rule
    SELECT * INTO regime_rule
    FROM regime_calculation_rules rcr
    JOIN labor_regimes lr ON rcr.labor_regime_id = lr.id
    WHERE lr.code = emp_record.regime_code
    AND rcr.rule_type = 'INDEMNIFICATION'
    AND rcr.is_active = true
    AND rcr.effective_date <= CURRENT_DATE
    AND (rcr.end_date IS NULL OR rcr.end_date > CURRENT_DATE)
    ORDER BY rcr.effective_date DESC
    LIMIT 1;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'No indemnification rule found for regime %', emp_record.regime_code;
    END IF;
    
    -- Calculate years worked
    years_worked := EXTRACT(EPOCH FROM (p_termination_date - emp_record.hire_date)) / (365.25 * 24 * 3600);
    
    -- Calculate salaries
    daily_salary := CASE 
        WHEN emp_record.regime_code = '21' THEN emp_record.daily_wage
        ELSE emp_record.basic_salary / 30.0
    END;
    monthly_salary := emp_record.basic_salary;
    
    -- Only calculate if termination is unjustified
    IF p_termination_reason NOT IN ('RESIGNATION', 'JUSTIFIED_DISMISSAL', 'MUTUAL_AGREEMENT') THEN
        
        -- Calculate based on regime
        CASE emp_record.regime_code
            WHEN '01', '20' THEN -- General and Mining: 1.5 monthly salaries per year, max 12
                final_amount := LEAST(years_worked * 1.5 * monthly_salary, 12 * monthly_salary);
                notes := array_append(notes, 'Indemnización: 1.5 sueldos por año, máximo 12 sueldos');
                
            WHEN '16' THEN -- Microempresa: 10 daily salaries per year, max 90 days
                final_amount := LEAST(years_worked * 10 * daily_salary, 90 * daily_salary);
                notes := array_append(notes, 'Indemnización microempresa: 10 remuneraciones diarias por año, máximo 90 días');
                
            WHEN '17' THEN -- Pequeña Empresa: 20 daily salaries per year, max 120 days
                final_amount := LEAST(years_worked * 20 * daily_salary, 120 * daily_salary);
                notes := array_append(notes, 'Indemnización pequeña empresa: 20 remuneraciones diarias por año, máximo 120 días');
                
            WHEN '21' THEN -- Construction Civil: Same as general regime
                final_amount := LEAST(years_worked * 1.5 * monthly_salary, 12 * monthly_salary);
                notes := array_append(notes, 'Indemnización construcción civil: 1.5 sueldos por año, máximo 12 sueldos');
                
            ELSE
                -- Default calculation
                final_amount := years_worked * monthly_salary;
                notes := array_append(notes, 'Cálculo de indemnización por régimen general');
        END CASE;
        
    ELSE
        final_amount := 0;
        notes := array_append(notes, 'No corresponde indemnización por tipo de cese: ' || p_termination_reason);
    END IF;
    
    -- Build calculation details
    details := jsonb_build_object(
        'regime_code', emp_record.regime_code,
        'regime_description', emp_record.regime_description,
        'hire_date', emp_record.hire_date,
        'termination_date', p_termination_date,
        'termination_reason', p_termination_reason,
        'years_worked', years_worked,
        'monthly_salary', monthly_salary,
        'daily_salary', daily_salary,
        'final_amount', final_amount,
        'calculation_rule', regime_rule.rule_name,
        'legal_reference', regime_rule.legal_reference
    );
    
    -- Validate compliance
    IF years_worked < 0.25 THEN -- Less than 3 months
        compliance_ok := false;
        notes := array_append(notes, 'Empleado no cumple tiempo mínimo para indemnización (3 meses)');
    END IF;
    
    RETURN QUERY SELECT final_amount, details, compliance_ok, notes;
END;
$$;

-- Create function to validate regime transition
CREATE OR REPLACE FUNCTION validate_regime_transition(
    p_employee_id UUID,
    p_from_regime_code VARCHAR(2),
    p_to_regime_code VARCHAR(2),
    p_transition_type VARCHAR(30),
    p_company_id UUID
)
RETURNS TABLE (
    is_valid BOOLEAN,
    validation_errors TEXT[],
    validation_warnings TEXT[],
    transition_requirements JSONB
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    emp_record RECORD;
    transition_rule RECORD;
    errors TEXT[] := '{}';
    warnings TEXT[] := '{}';
    requirements JSONB := '{}';
    is_valid_result BOOLEAN := true;
    last_transition_date DATE;
BEGIN
    -- Get employee information
    SELECT * INTO emp_record
    FROM employees e
    WHERE e.id = p_employee_id AND e.company_id = p_company_id;
    
    IF NOT FOUND THEN
        errors := array_append(errors, 'Employee not found');
        is_valid_result := false;
    END IF;
    
    -- Get transition rule
    SELECT rtr.* INTO transition_rule
    FROM regime_transition_rules rtr
    JOIN labor_regimes lr_from ON rtr.from_regime_id = lr_from.id
    JOIN labor_regimes lr_to ON rtr.to_regime_id = lr_to.id
    WHERE lr_from.code = p_from_regime_code
    AND lr_to.code = p_to_regime_code
    AND rtr.transition_type = p_transition_type
    AND rtr.is_active = true
    AND rtr.effective_date <= CURRENT_DATE
    AND (rtr.end_date IS NULL OR rtr.end_date > CURRENT_DATE);
    
    IF NOT FOUND THEN
        errors := array_append(errors, 'No valid transition rule found for this regime change');
        is_valid_result := false;
    ELSE
        -- Check waiting period
        SELECT MAX(effective_date) INTO last_transition_date
        FROM employee_regime_history
        WHERE employee_id = p_employee_id;
        
        IF last_transition_date IS NOT NULL AND 
           (CURRENT_DATE - last_transition_date) < transition_rule.waiting_period_days THEN
            errors := array_append(errors, 'Waiting period not met: ' || transition_rule.waiting_period_days || ' days required');
            is_valid_result := false;
        END IF;
        
        -- Check specific restrictions
        IF transition_rule.restrictions ? 'cannot_downgrade_existing_workers' AND
           p_transition_type = 'COMPANY_CHANGE' AND
           p_from_regime_code = '01' AND p_to_regime_code IN ('16', '17') THEN
            errors := array_append(errors, 'Cannot downgrade existing workers from general regime to REMYPE');
            is_valid_result := false;
        END IF;
        
        -- Add warnings for benefit changes
        IF NOT transition_rule.preserve_benefits THEN
            warnings := array_append(warnings, 'Some benefits may be lost in this transition');
        END IF;
        
        IF NOT transition_rule.preserve_salary_level THEN
            warnings := array_append(warnings, 'Salary adjustments may be required');
        END IF;
        
        -- Build requirements
        requirements := jsonb_build_object(
            'requires_employee_consent', transition_rule.requires_employee_consent,
            'requires_authority_approval', transition_rule.requires_authority_approval,
            'notification_period_days', transition_rule.notification_period_days,
            'waiting_period_days', transition_rule.waiting_period_days,
            'preserve_benefits', transition_rule.preserve_benefits,
            'preserve_seniority', transition_rule.preserve_seniority,
            'preserve_salary_level', transition_rule.preserve_salary_level,
            'preservation_rules', transition_rule.preservation_rules,
            'legal_reference', transition_rule.legal_reference
        );
    END IF;
    
    RETURN QUERY SELECT is_valid_result, errors, warnings, requirements;
END;
$$;

-- Create function to process regime transition
CREATE OR REPLACE FUNCTION process_regime_transition(
    p_employee_id UUID,
    p_to_regime_code VARCHAR(2),
    p_transition_type VARCHAR(30),
    p_effective_date DATE,
    p_change_reason TEXT,
    p_company_id UUID
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    emp_record RECORD;
    from_regime_code VARCHAR(2);
    to_regime_id UUID;
    transition_id UUID;
    validation_result RECORD;
BEGIN
    -- Get current employee regime
    SELECT 
        e.*,
        lr.code as current_regime_code
    INTO emp_record
    FROM employees e
    JOIN labor_regimes lr ON e.labor_regime_id = lr.id
    WHERE e.id = p_employee_id AND e.company_id = p_company_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Employee not found';
    END IF;
    
    from_regime_code := emp_record.current_regime_code;
    
    -- Get target regime ID
    SELECT id INTO to_regime_id
    FROM labor_regimes
    WHERE code = p_to_regime_code;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Target regime not found: %', p_to_regime_code;
    END IF;
    
    -- Validate transition
    SELECT * INTO validation_result
    FROM validate_regime_transition(
        p_employee_id,
        from_regime_code,
        p_to_regime_code,
        p_transition_type,
        p_company_id
    );
    
    IF NOT validation_result.is_valid THEN
        RAISE EXCEPTION 'Invalid regime transition: %', array_to_string(validation_result.validation_errors, ', ');
    END IF;
    
    -- Create transition record
    INSERT INTO employee_regime_history (
        employee_id,
        company_id,
        from_regime_id,
        to_regime_id,
        transition_type,
        effective_date,
        change_reason,
        requested_by,
        status
    ) VALUES (
        p_employee_id,
        p_company_id,
        emp_record.labor_regime_id,
        to_regime_id,
        p_transition_type,
        p_effective_date,
        p_change_reason,
        auth.uid(),
        'PENDING'
    ) RETURNING id INTO transition_id;
    
    -- Log the transition request
    PERFORM log_audit_event(
        p_company_id,
        'CREATE',
        'employee_regime_history',
        transition_id,
        'Regime transition requested: ' || from_regime_code || ' -> ' || p_to_regime_code,
        NULL,
        to_jsonb(ROW(transition_id, p_employee_id, from_regime_code, p_to_regime_code, p_transition_type)),
        NULL,
        jsonb_build_object('transition_type', p_transition_type, 'effective_date', p_effective_date)
    );
    
    RETURN transition_id;
END;
$$;

-- Create function to get regime calculation summary
CREATE OR REPLACE FUNCTION get_regime_calculation_summary(
    p_employee_id UUID,
    p_calculation_date DATE,
    p_company_id UUID
)
RETURNS TABLE (
    regime_code VARCHAR(2),
    regime_description VARCHAR(200),
    minimum_wage DECIMAL(10,4),
    gratification_rate DECIMAL(4,2),
    cts_rate DECIMAL(4,2),
    vacation_days INTEGER,
    overtime_day_rate DECIMAL(5,2),
    overtime_night_rate DECIMAL(5,2),
    indemnification_rate DECIMAL(4,2),
    special_benefits JSONB
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    emp_record RECORD;
    regime_benefits RECORD;
BEGIN
    -- Get employee and regime information
    SELECT 
        e.*,
        lr.code as regime_code,
        lr.description as regime_description
    INTO emp_record
    FROM employees e
    JOIN labor_regimes lr ON e.labor_regime_id = lr.id
    WHERE e.id = p_employee_id AND e.company_id = p_company_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Employee not found';
    END IF;
    
    -- Get regime benefits
    SELECT * INTO regime_benefits
    FROM regime_benefits rb
    WHERE rb.labor_regime_id = emp_record.labor_regime_id
    AND rb.is_active = true
    AND rb.effective_date <= p_calculation_date
    AND (rb.end_date IS NULL OR rb.end_date > p_calculation_date)
    ORDER BY rb.effective_date DESC
    LIMIT 1;
    
    RETURN QUERY
    SELECT 
        emp_record.regime_code,
        emp_record.regime_description,
        CASE 
            WHEN emp_record.regime_code = '20' THEN 1412.50 -- Mining minimum
            ELSE 1130.00 -- Standard RMV
        END as minimum_wage,
        COALESCE(regime_benefits.gratification_rate, 1.00),
        COALESCE(regime_benefits.cts_rate, 1.00),
        COALESCE(regime_benefits.vacation_days, 30),
        COALESCE(regime_benefits.overtime_rate_day, 25.00),
        COALESCE(regime_benefits.overtime_rate_night, 35.00),
        COALESCE(regime_benefits.indemnification_rate, 1.50),
        jsonb_build_object(
            'has_family_allowance', COALESCE(regime_benefits.has_family_allowance, true),
            'has_night_shift_bonus', COALESCE(regime_benefits.has_night_shift_bonus, true),
            'has_productivity_bonus', COALESCE(regime_benefits.has_productivity_bonus, false),
            'essalud_rate', COALESCE(regime_benefits.essalud_rate, 9.00),
            'senati_rate', COALESCE(regime_benefits.senati_rate, 0.75),
            'sencico_rate', COALESCE(regime_benefits.sencico_rate, 0.00)
        ) as special_benefits;
END;
$$;

-- Grant necessary permissions
GRANT SELECT ON regime_calculation_rules TO authenticated;
GRANT SELECT ON regime_transition_rules TO authenticated;
GRANT SELECT, INSERT, UPDATE ON employee_regime_history TO authenticated;

-- Grant execute permissions on functions
GRANT EXECUTE ON FUNCTION calculate_regime_gratification(UUID, INTEGER, INTEGER, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION calculate_regime_cts(UUID, DATE, DATE, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION calculate_regime_vacation(UUID, INTEGER, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION calculate_regime_indemnification(UUID, DATE, VARCHAR(50), UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION validate_regime_transition(UUID, VARCHAR(2), VARCHAR(2), VARCHAR(30), UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION process_regime_transition(UUID, VARCHAR(2), VARCHAR(30), DATE, TEXT, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION get_regime_calculation_summary(UUID, DATE, UUID) TO authenticated;

-- Add comments for documentation
COMMENT ON TABLE regime_calculation_rules IS 'Reglas específicas de cálculo por régimen laboral (gratificaciones, CTS, vacaciones, etc.)';
COMMENT ON TABLE regime_transition_rules IS 'Reglas para transiciones entre regímenes laborales con preservación de beneficios';
COMMENT ON TABLE employee_regime_history IS 'Historial de cambios de régimen laboral de empleados con workflow de aprobación';

COMMENT ON FUNCTION calculate_regime_gratification(UUID, INTEGER, INTEGER, UUID) IS 'Calcula gratificación específica según régimen laboral (completa, media, o ninguna)';
COMMENT ON FUNCTION calculate_regime_cts(UUID, DATE, DATE, UUID) IS 'Calcula CTS específica según régimen laboral con fórmulas diferenciadas';
COMMENT ON FUNCTION calculate_regime_vacation(UUID, INTEGER, UUID) IS 'Calcula vacaciones según régimen (30 días general, 15 días REMYPE)';
COMMENT ON FUNCTION calculate_regime_indemnification(UUID, DATE, VARCHAR(50), UUID) IS 'Calcula indemnización por despido según régimen laboral';
COMMENT ON FUNCTION validate_regime_transition(UUID, VARCHAR(2), VARCHAR(2), VARCHAR(30), UUID) IS 'Valida transición entre regímenes laborales según normativa';
COMMENT ON FUNCTION process_regime_transition(UUID, VARCHAR(2), VARCHAR(30), DATE, TEXT, UUID) IS 'Procesa cambio de régimen laboral con workflow de aprobación';
COMMENT ON FUNCTION get_regime_calculation_summary(UUID, DATE, UUID) IS 'Obtiene resumen de parámetros de cálculo por régimen laboral';

-- Create view for regime comparison
CREATE OR REPLACE VIEW v_regime_comparison AS
SELECT 
    lr.code,
    lr.description,
    rb.vacation_days,
    rb.gratification_rate,
    rb.cts_rate,
    rb.minimum_wage_multiplier,
    rb.overtime_rate_day,
    rb.overtime_rate_night,
    rb.indemnification_rate,
    rb.indemnification_max_amount,
    rb.has_family_allowance,
    rb.has_night_shift_bonus,
    rb.has_productivity_bonus,
    rb.essalud_rate,
    rb.senati_rate,
    rb.sencico_rate
FROM labor_regimes lr
LEFT JOIN regime_benefits rb ON lr.id = rb.labor_regime_id AND rb.is_active = true
WHERE lr.is_active = true
ORDER BY lr.code;

GRANT SELECT ON v_regime_comparison TO authenticated;
ALTER VIEW v_regime_comparison SET (security_barrier = true);

COMMENT ON VIEW v_regime_comparison IS 'Vista comparativa de beneficios y tasas por régimen laboral';
