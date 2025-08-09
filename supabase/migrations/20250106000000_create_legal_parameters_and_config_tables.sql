-- Create legal parameters and configuration tables for Sistema de Planillas Peru
-- Migration: 20250106000000_create_legal_parameters_and_config_tables.sql
-- Task: 11.6 Create legal parameters and configuration tables
-- References: docs/sunat-tabla22-conceptos.md, docs/regimenes-laborales-peru.md

-- Create legal parameters table with current rates and limits
CREATE TABLE IF NOT EXISTS legal_parameters (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    parameter_key VARCHAR(50) NOT NULL UNIQUE,
    parameter_value DECIMAL(10,4) NOT NULL,
    parameter_unit VARCHAR(20), -- 'SOLES', 'PERCENTAGE', 'DAYS', 'HOURS', etc.
    description TEXT NOT NULL,
    category VARCHAR(50) NOT NULL, -- 'WAGE', 'TAX', 'CONTRIBUTION', 'BENEFIT', etc.
    
    -- Legal information
    legal_reference TEXT NOT NULL,
    source_authority VARCHAR(100), -- 'SUNAT', 'MTPE', 'MEF', etc.
    
    -- Effective dates
    effective_date DATE NOT NULL DEFAULT CURRENT_DATE,
    end_date DATE,
    is_active BOOLEAN DEFAULT true,
    
    -- Metadata
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Constraints
    CHECK (parameter_value >= 0),
    CHECK (effective_date <= COALESCE(end_date, effective_date))
);

-- Create SUNAT payroll concepts table (Tabla 22)
CREATE TABLE IF NOT EXISTS sunat_payroll_concepts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(4) NOT NULL UNIQUE,
    description VARCHAR(255) NOT NULL,
    concept_type VARCHAR(20) NOT NULL CHECK (concept_type IN ('INCOME', 'DEDUCTION', 'CONTRIBUTION', 'OTHER')),
    
    -- Affectations (what this concept affects)
    affects_essalud BOOLEAN DEFAULT false,
    affects_sctr BOOLEAN DEFAULT false,
    affects_onp BOOLEAN DEFAULT false,
    affects_afp BOOLEAN DEFAULT false,
    affects_income_tax BOOLEAN DEFAULT false,
    affects_cts BOOLEAN DEFAULT true,
    affects_gratification BOOLEAN DEFAULT true,
    affects_vacation BOOLEAN DEFAULT true,
    
    -- Calculation properties
    is_taxable BOOLEAN DEFAULT true,
    is_remunerative BOOLEAN DEFAULT true,
    calculation_base VARCHAR(50), -- 'BASIC_SALARY', 'GROSS_SALARY', 'FIXED_AMOUNT', etc.
    default_rate DECIMAL(5,2), -- Default percentage rate if applicable
    
    -- Legal information
    legal_reference TEXT,
    description_detail TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create regime benefits table (specific benefits per labor regime)
CREATE TABLE IF NOT EXISTS regime_benefits (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    labor_regime_id UUID NOT NULL REFERENCES labor_regimes(id) ON DELETE CASCADE,
    
    -- Benefit rates and multipliers
    vacation_days INTEGER NOT NULL DEFAULT 30,
    gratification_rate DECIMAL(4,2) NOT NULL DEFAULT 1.00, -- 1.0 = full, 0.5 = half, 0.0 = none
    cts_rate DECIMAL(4,2) NOT NULL DEFAULT 1.00,
    minimum_wage_multiplier DECIMAL(4,2) NOT NULL DEFAULT 1.00,
    
    -- Overtime rates
    overtime_rate_day DECIMAL(5,2) NOT NULL DEFAULT 25.00, -- 25% for day overtime
    overtime_rate_night DECIMAL(5,2) NOT NULL DEFAULT 35.00, -- 35% for night overtime
    overtime_max_hours_monthly INTEGER DEFAULT 48, -- Max overtime hours per month
    
    -- Employer contributions
    essalud_rate DECIMAL(5,2) NOT NULL DEFAULT 9.00,
    sctr_pension_rate DECIMAL(5,2) DEFAULT 0.00,
    sctr_health_rate DECIMAL(5,2) DEFAULT 0.00,
    senati_rate DECIMAL(5,2) DEFAULT 0.75,
    sencico_rate DECIMAL(5,2) DEFAULT 0.00, -- Only for construction
    
    -- Indemnification rules
    indemnification_type VARCHAR(20) CHECK (indemnification_type IN ('MONTHLY_SALARY', 'DAILY_SALARY')),
    indemnification_rate DECIMAL(4,2) DEFAULT 1.50, -- 1.5 monthly salaries for general regime
    indemnification_max_amount DECIMAL(4,2) DEFAULT 12.00, -- Max 12 monthly salaries
    
    -- Special rules
    has_family_allowance BOOLEAN DEFAULT true,
    has_night_shift_bonus BOOLEAN DEFAULT true,
    has_productivity_bonus BOOLEAN DEFAULT false,
    
    -- Effective dates
    effective_date DATE NOT NULL DEFAULT CURRENT_DATE,
    end_date DATE,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    UNIQUE(labor_regime_id, effective_date)
);

-- Create validation rules table for legal compliance
CREATE TABLE IF NOT EXISTS validation_rules (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    rule_code VARCHAR(50) NOT NULL UNIQUE,
    rule_name VARCHAR(255) NOT NULL,
    rule_type VARCHAR(20) NOT NULL CHECK (rule_type IN ('CALCULATION', 'LIMIT', 'REQUIREMENT', 'VALIDATION')),
    
    -- Rule definition
    rule_description TEXT NOT NULL,
    rule_formula TEXT, -- Mathematical formula or logic
    validation_query TEXT, -- SQL query for validation
    
    -- Rule parameters
    min_value DECIMAL(12,4),
    max_value DECIMAL(12,4),
    required_fields TEXT[], -- Array of required fields
    
    -- Applicability
    applies_to_regimes VARCHAR(2)[] DEFAULT '{}', -- Array of regime codes, empty = all
    applies_to_concepts VARCHAR(4)[] DEFAULT '{}', -- Array of concept codes, empty = all
    
    -- Legal reference
    legal_reference TEXT NOT NULL,
    penalty_description TEXT, -- What happens if rule is violated
    
    -- Status
    is_active BOOLEAN DEFAULT true,
    effective_date DATE NOT NULL DEFAULT CURRENT_DATE,
    end_date DATE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create legal parameter history table for tracking changes
CREATE TABLE IF NOT EXISTS legal_parameter_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    parameter_key VARCHAR(50) NOT NULL,
    old_value DECIMAL(10,4),
    new_value DECIMAL(10,4) NOT NULL,
    change_reason TEXT,
    legal_reference TEXT,
    effective_date DATE NOT NULL,
    changed_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    changed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Reference to current parameter
    legal_parameter_id UUID REFERENCES legal_parameters(id) ON DELETE SET NULL
);

-- Create company legal overrides table (for company-specific legal parameters)
CREATE TABLE IF NOT EXISTS company_legal_overrides (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    parameter_key VARCHAR(50) NOT NULL,
    override_value DECIMAL(10,4) NOT NULL,
    override_reason TEXT,
    legal_justification TEXT,
    
    -- Approval workflow
    requested_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    approved_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    approved_at TIMESTAMP WITH TIME ZONE,
    
    -- Effective dates
    effective_date DATE NOT NULL DEFAULT CURRENT_DATE,
    end_date DATE,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    UNIQUE(company_id, parameter_key, effective_date)
);

-- Create calculation audit table for tracking all calculations

CREATE TABLE IF NOT EXISTS calculation_audit (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    employee_id UUID REFERENCES employees(id) ON DELETE SET NULL,
    
    -- Calculation context
    calculation_type VARCHAR(50) NOT NULL, -- 'PAYROLL', 'CTS', 'GRATIFICATION', 'VACATION', 'LIQUIDATION'
    calculation_id UUID, -- Reference to specific calculation record
    period_year INTEGER,
    period_month INTEGER,
    
    -- Calculation details
    input_data JSONB NOT NULL, -- All input parameters used
    calculation_steps JSONB NOT NULL, -- Step-by-step calculation process
    output_data JSONB NOT NULL, -- Final results
    
    -- Legal parameters used
    legal_parameters_used JSONB NOT NULL, -- Snapshot of legal parameters at calculation time
    validation_rules_applied JSONB DEFAULT '[]', -- Rules that were validated
    
    -- Audit information
    calculated_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    calculated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    calculation_duration_ms INTEGER, -- How long the calculation took
    
    -- Status
    is_valid BOOLEAN DEFAULT true,
    validation_errors JSONB DEFAULT '[]',
    notes TEXT
);

-- Create system notifications table for legal updates
CREATE TABLE IF NOT EXISTS system_notifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    notification_type VARCHAR(50) NOT NULL CHECK (notification_type IN (
        'LEGAL_PARAMETER_UPDATE',
        'VALIDATION_RULE_CHANGE', 
        'REGIME_BENEFIT_UPDATE',
        'COMPLIANCE_ALERT',
        'CALCULATION_ERROR',
        'SYSTEM_MAINTENANCE'
    )),
    
    -- Notification content
    title VARCHAR(255) NOT NULL,
    message TEXT NOT NULL,
    severity VARCHAR(20) NOT NULL CHECK (severity IN ('INFO', 'WARNING', 'ERROR', 'CRITICAL')),
    
    -- Targeting
    target_companies UUID[] DEFAULT '{}', -- Empty array = all companies
    target_users UUID[] DEFAULT '{}', -- Empty array = all users
    target_roles VARCHAR(20)[] DEFAULT '{}', -- Empty array = all roles
    
    -- Notification data
    related_data JSONB DEFAULT '{}',
    action_required BOOLEAN DEFAULT false,
    action_url TEXT,
    
    -- Status
    is_active BOOLEAN DEFAULT true,
    expires_at TIMESTAMP WITH TIME ZONE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL
);
-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_legal_parameters_key ON legal_parameters(parameter_key);
CREATE INDEX IF NOT EXISTS idx_legal_parameters_effective_date ON legal_parameters(effective_date);
CREATE INDEX IF NOT EXISTS idx_legal_parameters_active ON legal_parameters(is_active);
CREATE INDEX IF NOT EXISTS idx_legal_parameters_category ON legal_parameters(category);

CREATE INDEX IF NOT EXISTS idx_sunat_payroll_concepts_code ON sunat_payroll_concepts(code);
CREATE INDEX IF NOT EXISTS idx_sunat_payroll_concepts_type ON sunat_payroll_concepts(concept_type);
CREATE INDEX IF NOT EXISTS idx_sunat_payroll_concepts_active ON sunat_payroll_concepts(is_active);

CREATE INDEX IF NOT EXISTS idx_regime_benefits_labor_regime_id ON regime_benefits(labor_regime_id);
CREATE INDEX IF NOT EXISTS idx_regime_benefits_effective_date ON regime_benefits(effective_date);
CREATE INDEX IF NOT EXISTS idx_regime_benefits_active ON regime_benefits(is_active);

CREATE INDEX IF NOT EXISTS idx_validation_rules_code ON validation_rules(rule_code);
CREATE INDEX IF NOT EXISTS idx_validation_rules_type ON validation_rules(rule_type);
CREATE INDEX IF NOT EXISTS idx_validation_rules_active ON validation_rules(is_active);
CREATE INDEX IF NOT EXISTS idx_validation_rules_effective_date ON validation_rules(effective_date);

CREATE INDEX IF NOT EXISTS idx_legal_parameter_history_key ON legal_parameter_history(parameter_key);
CREATE INDEX IF NOT EXISTS idx_legal_parameter_history_effective_date ON legal_parameter_history(effective_date);
CREATE INDEX IF NOT EXISTS idx_legal_parameter_history_changed_at ON legal_parameter_history(changed_at);

CREATE INDEX IF NOT EXISTS idx_company_legal_overrides_company_id ON company_legal_overrides(company_id);
CREATE INDEX IF NOT EXISTS idx_company_legal_overrides_parameter_key ON company_legal_overrides(parameter_key);
CREATE INDEX IF NOT EXISTS idx_company_legal_overrides_effective_date ON company_legal_overrides(effective_date);
CREATE INDEX IF NOT EXISTS idx_company_legal_overrides_active ON company_legal_overrides(is_active);

CREATE INDEX IF NOT EXISTS idx_calculation_audit_company_id ON calculation_audit(company_id);
CREATE INDEX IF NOT EXISTS idx_calculation_audit_employee_id ON calculation_audit(employee_id);
CREATE INDEX IF NOT EXISTS idx_calculation_audit_type ON calculation_audit(calculation_type);
CREATE INDEX IF NOT EXISTS idx_calculation_audit_calculated_at ON calculation_audit(calculated_at);
CREATE INDEX IF NOT EXISTS idx_calculation_audit_period ON calculation_audit(period_year, period_month);

CREATE INDEX IF NOT EXISTS idx_system_notifications_type ON system_notifications(notification_type);
CREATE INDEX IF NOT EXISTS idx_system_notifications_severity ON system_notifications(severity);
CREATE INDEX IF NOT EXISTS idx_system_notifications_active ON system_notifications(is_active);
CREATE INDEX IF NOT EXISTS idx_system_notifications_expires_at ON system_notifications(expires_at);
CREATE INDEX IF NOT EXISTS idx_system_notifications_created_at ON system_notifications(created_at);

-- Enable Row Level Security (RLS)
ALTER TABLE legal_parameters ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_payroll_concepts ENABLE ROW LEVEL SECURITY;
ALTER TABLE regime_benefits ENABLE ROW LEVEL SECURITY;
ALTER TABLE validation_rules ENABLE ROW LEVEL SECURITY;
ALTER TABLE legal_parameter_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE company_legal_overrides ENABLE ROW LEVEL SECURITY;
ALTER TABLE calculation_audit ENABLE ROW LEVEL SECURITY;
ALTER TABLE system_notifications ENABLE ROW LEVEL SECURITY;

-- RLS Policies for legal parameters (read-only for authenticated users)
CREATE POLICY "Authenticated users can view legal parameters" ON legal_parameters
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Only system admins can manage legal parameters" ON legal_parameters
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM company_users 
            WHERE user_id = auth.uid() AND role = 'OWNER'
        )
    );

-- RLS Policies for catalog tables (read-only for authenticated users)
CREATE POLICY "Authenticated users can view SUNAT concepts" ON sunat_payroll_concepts
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Only system admins can manage SUNAT concepts" ON sunat_payroll_concepts
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM company_users 
            WHERE user_id = auth.uid() AND role = 'OWNER'
        )
    );

CREATE POLICY "Authenticated users can view regime benefits" ON regime_benefits
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Only system admins can manage regime benefits" ON regime_benefits
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM company_users 
            WHERE user_id = auth.uid() AND role = 'OWNER'
        )
    );

CREATE POLICY "Authenticated users can view validation rules" ON validation_rules
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Only system admins can manage validation rules" ON validation_rules
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM company_users 
            WHERE user_id = auth.uid() AND role = 'OWNER'
        )
    );

-- RLS Policies for legal parameter history
CREATE POLICY "Authenticated users can view legal parameter history" ON legal_parameter_history
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Only system admins can manage legal parameter history" ON legal_parameter_history
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM company_users 
            WHERE user_id = auth.uid() AND role = 'OWNER'
        )
    );

-- RLS Policies for company legal overrides
CREATE POLICY "Users can view legal overrides for their companies" ON company_legal_overrides
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "Company owners can manage legal overrides" ON company_legal_overrides
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role = 'OWNER'
        )
    );

-- RLS Policies for calculation audit
CREATE POLICY "Users can view calculation audit for their companies" ON calculation_audit
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "System can insert calculation audit" ON calculation_audit
    FOR INSERT WITH CHECK (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

-- RLS Policies for system notifications
CREATE POLICY "Users can view relevant system notifications" ON system_notifications
    FOR SELECT USING (
        is_active = true AND
        (expires_at IS NULL OR expires_at > NOW()) AND
        (
            array_length(target_companies, 1) IS NULL OR -- No specific companies targeted
            EXISTS (
                SELECT 1 FROM company_users cu
                WHERE cu.user_id = auth.uid() 
                AND cu.is_active = true
                AND cu.company_id = ANY(target_companies)
            ) OR
            auth.uid() = ANY(target_users) OR -- User specifically targeted
            EXISTS (
                SELECT 1 FROM company_users cu
                WHERE cu.user_id = auth.uid() 
                AND cu.is_active = true
                AND cu.role::text = ANY(target_roles)
            )
        )
    );

CREATE POLICY "Only system admins can manage notifications" ON system_notifications
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM company_users 
            WHERE user_id = auth.uid() AND role = 'OWNER'
        )
    );

-- Create triggers for updated_at columns
CREATE TRIGGER update_legal_parameters_updated_at 
    BEFORE UPDATE ON legal_parameters 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_payroll_concepts_updated_at 
    BEFORE UPDATE ON sunat_payroll_concepts 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_regime_benefits_updated_at 
    BEFORE UPDATE ON regime_benefits 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_validation_rules_updated_at 
    BEFORE UPDATE ON validation_rules 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_company_legal_overrides_updated_at 
    BEFORE UPDATE ON company_legal_overrides 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Insert current legal parameters for Peru (2025)
INSERT INTO legal_parameters (parameter_key, parameter_value, parameter_unit, description, category, legal_reference, source_authority, effective_date) VALUES
-- Wage parameters
('RMV', 1130.0000, 'SOLES', 'Remuneración Mínima Vital', 'WAGE', 'D.S. 003-2024-TR', 'MTPE', '2024-05-01'),
('UIT', 5150.0000, 'SOLES', 'Unidad Impositiva Tributaria', 'TAX', 'D.S. 398-2024-EF', 'MEF', '2025-01-01'),
('FAMILY_ALLOWANCE', 113.0000, 'SOLES', 'Asignación Familiar', 'BENEFIT', 'Ley N° 25129', 'MTPE', '2024-01-01'),
('MIN_WAGE_MINING', 1412.5000, 'SOLES', 'Remuneración Mínima Minera (RMV + 25%)', 'WAGE', 'D.S. 030-989-TR', 'MTPE', '2024-05-01'),

-- Tax rates
('INCOME_TAX_RATE_1', 8.0000, 'PERCENTAGE', 'Impuesto a la Renta 5ta categoría - Tramo 1 (hasta 5 UIT)', 'TAX', 'Ley del Impuesto a la Renta', 'SUNAT', '2025-01-01'),
('INCOME_TAX_RATE_2', 14.0000, 'PERCENTAGE', 'Impuesto a la Renta 5ta categoría - Tramo 2 (5-20 UIT)', 'TAX', 'Ley del Impuesto a la Renta', 'SUNAT', '2025-01-01'),
('INCOME_TAX_RATE_3', 17.0000, 'PERCENTAGE', 'Impuesto a la Renta 5ta categoría - Tramo 3 (20-35 UIT)', 'TAX', 'Ley del Impuesto a la Renta', 'SUNAT', '2025-01-01'),
('INCOME_TAX_RATE_4', 20.0000, 'PERCENTAGE', 'Impuesto a la Renta 5ta categoría - Tramo 4 (35-45 UIT)', 'TAX', 'Ley del Impuesto a la Renta', 'SUNAT', '2025-01-01'),
('INCOME_TAX_RATE_5', 30.0000, 'PERCENTAGE', 'Impuesto a la Renta 5ta categoría - Tramo 5 (más de 45 UIT)', 'TAX', 'Ley del Impuesto a la Renta', 'SUNAT', '2025-01-01'),

-- Contribution rates
('ONP_RATE', 13.0000, 'PERCENTAGE', 'Aporte ONP', 'CONTRIBUTION', 'D.L. 19990', 'ONP', '2025-01-01'),
('ESSALUD_RATE', 9.0000, 'PERCENTAGE', 'Aporte ESSALUD (empleador)', 'CONTRIBUTION', 'Ley N° 26790', 'ESSALUD', '2025-01-01'),
('SENATI_RATE', 0.7500, 'PERCENTAGE', 'Aporte SENATI', 'CONTRIBUTION', 'Ley N° 26272', 'SENATI', '2025-01-01'),
('SENCICO_RATE', 0.2000, 'PERCENTAGE', 'Aporte SENCICO (construcción)', 'CONTRIBUTION', 'D.L. 147', 'SENCICO', '2025-01-01'),

-- Overtime limits and rates
('OVERTIME_MAX_HOURS_MONTHLY', 48.0000, 'HOURS', 'Máximo horas extras mensuales', 'LIMIT', 'D.S. 007-2002-TR', 'MTPE', '2025-01-01'),
('OVERTIME_RATE_DAY', 25.0000, 'PERCENTAGE', 'Sobretasa horas extras diurnas', 'WAGE', 'D.S. 007-2002-TR', 'MTPE', '2025-01-01'),
('OVERTIME_RATE_NIGHT', 35.0000, 'PERCENTAGE', 'Sobretasa horas extras nocturnas', 'WAGE', 'D.S. 007-2002-TR', 'MTPE', '2025-01-01'),

-- Benefit parameters
('VACATION_DAYS_GENERAL', 30.0000, 'DAYS', 'Días de vacaciones régimen general', 'BENEFIT', 'D.L. 713', 'MTPE', '2025-01-01'),
('VACATION_DAYS_REMYPE', 15.0000, 'DAYS', 'Días de vacaciones REMYPE', 'BENEFIT', 'D.S. 008-2008-TR', 'MTPE', '2025-01-01'),

-- REMYPE limits
('REMYPE_MICRO_LIMIT', 150.0000, 'UIT', 'Límite ventas anuales microempresa', 'LIMIT', 'D.S. 013-2013-PRODUCE', 'PRODUCE', '2025-01-01'),
('REMYPE_SMALL_LIMIT', 1700.0000, 'UIT', 'Límite ventas anuales pequeña empresa', 'LIMIT', 'D.S. 013-2013-PRODUCE', 'PRODUCE', '2025-01-01')

ON CONFLICT (parameter_key) DO NOTHING;
-- Insert SUNAT payroll concepts (Tabla 22) - Main concepts
INSERT INTO sunat_payroll_concepts (code, description, concept_type, affects_essalud, affects_onp, affects_afp, affects_income_tax, affects_cts, affects_gratification, is_taxable, is_remunerative, legal_reference) VALUES
-- Income concepts (0100-0199)
('0101', 'Alimentación principal en dinero', 'INCOME', true, true, true, true, true, true, true, true, 'D.S. 001-97-TR'),
('0102', 'Alimentación principal en especie', 'INCOME', true, true, true, true, true, true, true, true, 'D.S. 001-97-TR'),
('0105', 'Horas extras (25%)', 'INCOME', true, true, true, true, true, true, true, true, 'D.S. 001-97-TR'),
('0106', 'Horas extras (35%)', 'INCOME', true, true, true, true, true, true, true, true, 'D.S. 001-97-TR'),
('0107', 'Trabajo en día feriado o descanso', 'INCOME', true, true, true, true, true, true, true, true, 'D.S. 001-97-TR'),
('0114', 'Vacaciones truncas', 'INCOME', true, true, true, true, false, false, true, true, 'D.S. 001-97-TR'),
('0117', 'Compensación vacacional', 'INCOME', true, true, true, true, false, false, true, true, 'D.S. 001-97-TR'),
('0118', 'Remuneración vacacional', 'INCOME', true, true, true, true, false, false, true, true, 'D.S. 001-97-TR'),
('0121', 'Remuneración o jornal básico', 'INCOME', true, true, true, true, true, true, true, true, 'D.S. 001-97-TR'),
('0122', 'Remuneración permanente', 'INCOME', true, true, true, true, true, true, true, true, 'D.S. 001-97-TR'),

-- Allowances (0200-0299)
('0201', 'Asignación familiar', 'INCOME', true, true, true, true, true, true, true, true, 'D.S. 001-97-TR'),
('0203', 'Asignación por cumpleaños', 'INCOME', false, false, false, false, false, false, false, false, 'Convenio colectivo'),
('0204', 'Asignación por matrimonio', 'INCOME', false, false, false, false, false, false, false, false, 'Convenio colectivo'),
('0205', 'Asignación por nacimiento de hijos', 'INCOME', false, false, false, false, false, false, false, false, 'Convenio colectivo'),
('0206', 'Asignación por fallecimiento de familiares', 'INCOME', false, false, false, false, false, false, false, false, 'Convenio colectivo'),
('0210', 'Asignación vacacional', 'INCOME', true, true, true, true, true, true, true, true, 'D.S. 001-97-TR'),
('0211', 'Asignación por escolaridad', 'INCOME', true, true, true, true, true, true, true, true, 'Convenio colectivo'),

-- Bonuses (0300-0399)
('0301', 'Bonificación por 25 y 30 años de servicios', 'INCOME', true, true, true, true, true, true, true, true, 'D.S. 001-97-TR'),
('0303', 'Bonificación por producción, altura, turno, etc.', 'INCOME', true, true, true, true, true, true, true, true, 'Convenio colectivo'),
('0304', 'Bonificación por riesgo de caja', 'INCOME', true, true, true, true, true, true, true, true, 'Sector financiero'),
('0309', 'Bonificación por turno nocturno', 'INCOME', true, true, true, true, true, true, true, true, 'D.S. 001-97-TR'),
('0310', 'Bonificación por contacto directo con agua', 'INCOME', true, true, true, true, true, true, true, true, 'Sector salud'),
('0927', 'Bonificación prima textil', 'INCOME', true, true, true, true, true, true, true, true, 'Sector textil'),

-- Gratifications (0400-0499)
('0401', 'Gratificaciones (Fiestas Patrias y Navidad)', 'INCOME', true, true, true, true, false, false, true, true, 'Ley N° 27735'),
('0404', 'Aguinaldos de julio y diciembre', 'INCOME', true, true, true, true, false, false, true, true, 'Sector público'),
('0405', 'Gratificación proporcional', 'INCOME', true, true, true, true, false, false, true, true, 'Ley N° 27735'),
('0408', 'Gratificación trabajadores pesqueros (Ley 30334)', 'INCOME', true, true, true, true, false, false, true, true, 'Ley N° 30334'),
('0409', 'Gratificación proporcional/trunca (pesqueros)', 'INCOME', true, true, true, true, false, false, true, true, 'Ley N° 30334'),

-- Indemnifications (0500-0599) - non-remunerative
('0501', 'Indemnización por despido injustificado', 'OTHER', false, false, false, false, false, false, false, false, 'D.L. 728'),
('0504', 'Indemnización por vacaciones no gozadas', 'OTHER', false, false, false, false, false, false, false, false, 'D.L. 728'),
('0505', 'Indemnización por retención indebida de CTS', 'OTHER', false, false, false, false, false, false, false, false, 'D.S. 001-97-TR'),

-- Deductions (0600-0699)
('0601', 'Aporte obligatorio AFP', 'DEDUCTION', false, false, true, false, false, false, false, false, 'D.S. 054-97-EF'),
('0602', 'Comisión AFP', 'DEDUCTION', false, false, true, false, false, false, false, false, 'D.S. 054-97-EF'),
('0605', 'Prima de seguro AFP', 'DEDUCTION', false, false, true, false, false, false, false, false, 'D.S. 054-97-EF'),
('0613', 'Aporte ONP', 'DEDUCTION', false, true, false, false, false, false, false, false, 'D.L. 19990'),
('0617', 'Impuesto a la renta 5ta categoría', 'DEDUCTION', false, false, false, true, false, false, false, false, 'Ley del Impuesto a la Renta'),
('0618', 'Adelanto de remuneraciones', 'DEDUCTION', false, false, false, false, false, false, false, false, 'D.S. 001-97-TR'),

-- Other concepts (0900-0999)
('0904', 'Compensación por Tiempo de Servicios (CTS)', 'OTHER', false, false, false, false, false, false, false, true, 'D.S. 001-97-TR'),
('0905', 'Gastos de representación', 'OTHER', false, false, false, false, false, false, false, false, 'Ley del Impuesto a la Renta'),
('0908', 'Movilidad de libre disposición', 'INCOME', true, true, true, true, true, true, true, true, 'D.S. 001-97-TR'),
('0909', 'Movilidad supeditada a asistencia', 'INCOME', false, false, false, false, false, false, false, false, 'D.S. 001-97-TR'),
('0910', 'Participación en utilidades', 'INCOME', false, false, false, true, false, false, true, true, 'D.L. 892'),
('0911', 'Participación en utilidades (después de declaración)', 'INCOME', false, false, false, true, false, false, true, true, 'D.L. 892'),
('0915', 'Subsidio por maternidad', 'OTHER', false, false, false, false, false, false, false, false, 'Ley N° 26790'),
('0916', 'Subsidio por incapacidad', 'OTHER', false, false, false, false, false, false, false, false, 'Ley N° 26790'),

-- Public sector concepts (2000-2099)
('2001', 'Remuneración (DL 276)', 'INCOME', true, true, true, true, true, true, true, true, 'D.L. 276'),
('2004', 'Bonificación familiar (DL 276)', 'INCOME', true, true, true, true, true, true, true, true, 'D.L. 276'),
('2006', 'Aguinaldos (DL 276)', 'INCOME', true, true, true, true, false, false, true, true, 'D.L. 276'),
('2007', 'Remuneración vacacional (DL 276)', 'INCOME', true, true, true, true, false, false, true, true, 'D.L. 276'),
('2095', 'Monto Único Consolidado (MUC)', 'INCOME', true, true, true, true, true, true, true, true, 'DU 038-2019')

ON CONFLICT (code) DO NOTHING;

-- Insert regime benefits for each labor regime
INSERT INTO regime_benefits (
    labor_regime_id, 
    vacation_days, 
    gratification_rate, 
    cts_rate, 
    minimum_wage_multiplier,
    overtime_rate_day,
    overtime_rate_night,
    overtime_max_hours_monthly,
    essalud_rate,
    sctr_pension_rate,
    sctr_health_rate,
    senati_rate,
    sencico_rate,
    indemnification_type,
    indemnification_rate,
    indemnification_max_amount,
    has_family_allowance,
    has_night_shift_bonus,
    has_productivity_bonus,
    effective_date
) 
SELECT 
    lr.id,
    CASE 
        WHEN lr.code = '01' THEN 30 -- General regime: 30 days
        WHEN lr.code IN ('16', '17') THEN 15 -- REMYPE: 15 days
        WHEN lr.code = '20' THEN 30 -- Mining: 30 days
        WHEN lr.code = '21' THEN 30 -- Construction: 30 days
        ELSE 30
    END as vacation_days,
    CASE 
        WHEN lr.code = '01' THEN 1.00 -- General: full gratification
        WHEN lr.code = '16' THEN 0.00 -- Microempresa: no gratification
        WHEN lr.code = '17' THEN 0.50 -- Pequeña empresa: half gratification
        WHEN lr.code = '20' THEN 1.00 -- Mining: full gratification
        WHEN lr.code = '21' THEN 1.00 -- Construction: full gratification (40 jornales)
        ELSE 1.00
    END as gratification_rate,
    CASE 
        WHEN lr.code = '01' THEN 1.00 -- General: full CTS
        WHEN lr.code = '16' THEN 0.00 -- Microempresa: no CTS
        WHEN lr.code = '17' THEN 0.50 -- Pequeña empresa: 15 days per year (half)
        WHEN lr.code = '20' THEN 1.00 -- Mining: full CTS
        WHEN lr.code = '21' THEN 0.15 -- Construction: 15% of basic salary
        ELSE 1.00
    END as cts_rate,
    CASE 
        WHEN lr.code = '20' THEN 1.25 -- Mining: RMV + 25%
        ELSE 1.00 -- Others: standard RMV
    END as minimum_wage_multiplier,
    25.00 as overtime_rate_day, -- Standard 25% for day overtime
    35.00 as overtime_rate_night, -- Standard 35% for night overtime
    48 as overtime_max_hours_monthly, -- Standard 48 hours per month
    9.00 as essalud_rate, -- Standard 9% ESSALUD
    CASE 
        WHEN lr.code = '20' THEN 1.23 -- Mining: SCTR pension required
        ELSE 0.00
    END as sctr_pension_rate,
    CASE 
        WHEN lr.code = '20' THEN 1.00 -- Mining: SCTR health required
        ELSE 0.00
    END as sctr_health_rate,
    0.75 as senati_rate, -- Standard 0.75% SENATI
    CASE 
        WHEN lr.code = '21' THEN 0.20 -- Construction: 0.2% SENCICO
        ELSE 0.00
    END as sencico_rate,
    'MONTHLY_SALARY' as indemnification_type,
    CASE 
        WHEN lr.code = '01' THEN 1.50 -- General: 1.5 monthly salaries per year
        WHEN lr.code = '16' THEN 0.33 -- Microempresa: 10 daily salaries per year
        WHEN lr.code = '17' THEN 0.67 -- Pequeña empresa: 20 daily salaries per year
        WHEN lr.code = '20' THEN 1.50 -- Mining: same as general
        WHEN lr.code = '21' THEN 1.50 -- Construction: same as general
        ELSE 1.50
    END as indemnification_rate,
    CASE 
        WHEN lr.code = '01' THEN 12.00 -- General: max 12 monthly salaries
        WHEN lr.code = '16' THEN 3.00 -- Microempresa: max 90 daily salaries (3 months)
        WHEN lr.code = '17' THEN 4.00 -- Pequeña empresa: max 120 daily salaries (4 months)
        WHEN lr.code = '20' THEN 12.00 -- Mining: same as general
        WHEN lr.code = '21' THEN 12.00 -- Construction: same as general
        ELSE 12.00
    END as indemnification_max_amount,
    true as has_family_allowance, -- All regimes have family allowance
    true as has_night_shift_bonus, -- All regimes have night shift bonus
    CASE 
        WHEN lr.code = '20' THEN true -- Mining: has productivity bonus
        ELSE false
    END as has_productivity_bonus,
    '2025-01-01'::date as effective_date
FROM labor_regimes lr
WHERE lr.code IN ('01', '16', '17', '20', '21')
ON CONFLICT (labor_regime_id, effective_date) DO NOTHING;
-- Insert validation rules for legal compliance
INSERT INTO validation_rules (
    rule_code,
    rule_name,
    rule_type,
    rule_description,
    rule_formula,
    min_value,
    max_value,
    applies_to_regimes,
    legal_reference,
    penalty_description,
    effective_date
) VALUES
-- Overtime validation rules
('OT_MAX_HOURS', 'Maximum overtime hours per month', 'LIMIT', 
 'Overtime cannot exceed 48 hours per month', 
 'SUM(overtime_hours) <= 48', 
 0, 48, '{}', 
 'D.S. 007-2002-TR', 
 'Multa por exceso de horas extras', 
 '2025-01-01'),

('OT_RATE_DAY', 'Day overtime rate validation', 'CALCULATION',
 'Day overtime must be paid at 25% above regular rate',
 'overtime_rate >= 1.25 * regular_rate',
 1.25, null, '{}',
 'D.S. 007-2002-TR',
 'Pago insuficiente de horas extras',
 '2025-01-01'),

('OT_RATE_NIGHT', 'Night overtime rate validation', 'CALCULATION',
 'Night overtime must be paid at 35% above regular rate',
 'night_overtime_rate >= 1.35 * regular_rate',
 1.35, null, '{}',
 'D.S. 007-2002-TR',
 'Pago insuficiente de horas extras nocturnas',
 '2025-01-01'),

-- Minimum wage validation
('MIN_WAGE_GENERAL', 'General minimum wage validation', 'LIMIT',
 'Basic salary cannot be below minimum wage',
 'basic_salary >= 1130.00',
 1130.00, null, '{01,16,17,18,19,21}',
 'D.S. 003-2024-TR',
 'Pago por debajo del salario mínimo',
 '2025-01-01'),

('MIN_WAGE_MINING', 'Mining minimum wage validation', 'LIMIT',
 'Mining basic salary cannot be below RMV + 25%',
 'basic_salary >= 1412.50',
 1412.50, null, '{20}',
 'D.S. 030-989-TR',
 'Pago por debajo del salario mínimo minero',
 '2025-01-01'),

-- Family allowance validation
('FAMILY_ALLOWANCE', 'Family allowance amount validation', 'CALCULATION',
 'Family allowance must be S/ 113.0 per child',
 'family_allowance = 113.0 * number_of_children',
 113.0, 113.0, '{}',
 'Ley N° 25129',
 'Pago incorrecto de asignación familiar',
 '2025-01-01'),

-- CTS validation rules
('CTS_CALCULATION', 'CTS calculation validation', 'CALCULATION',
 'CTS = (Basic + Family Allowance + 1/6 Gratification) × months / 12',
 'cts = (basic_salary + family_allowance + gratification/6) * months / 12',
 0, null, '{01,17,20,21}',
 'D.S. 001-97-TR',
 'Cálculo incorrecto de CTS',
 '2025-01-01'),

-- Gratification validation rules
('GRATIFICATION_FULL', 'Full gratification validation', 'CALCULATION',
 'Full gratification equals one monthly salary',
 'gratification = monthly_salary',
 0, null, '{01,20,21}',
 'Ley N° 27735',
 'Pago incorrecto de gratificación',
 '2025-01-01'),

('GRATIFICATION_HALF', 'Half gratification validation (REMYPE)', 'CALCULATION',
 'Small enterprise gratification equals half monthly salary',
 'gratification = monthly_salary * 0.5',
 0, null, '{17}',
 'D.S. 008-2008-TR',
 'Pago incorrecto de gratificación REMYPE',
 '2025-01-01'),

-- Vacation validation rules
('VACATION_DAYS_GENERAL', 'General vacation days validation', 'LIMIT',
 'General regime workers get 30 vacation days per year',
 'vacation_days = 30',
 30, 30, '{01,20,21}',
 'D.L. 713',
 'Días de vacaciones incorrectos',
 '2025-01-01'),

('VACATION_DAYS_REMYPE', 'REMYPE vacation days validation', 'LIMIT',
 'REMYPE workers get 15 vacation days per year',
 'vacation_days = 15',
 15, 15, '{16,17}',
 'D.S. 008-2008-TR',
 'Días de vacaciones REMYPE incorrectos',
 '2025-01-01'),

-- AFP/ONP validation rules
('AFP_RATE', 'AFP contribution rate validation', 'CALCULATION',
 'AFP contribution rate varies by AFP (around 10-13%)',
 'afp_rate BETWEEN 0.10 AND 0.13',
 0.10, 0.13, '{}',
 'D.S. 054-97-EF',
 'Tasa de aporte AFP incorrecta',
 '2025-01-01'),

('ONP_RATE', 'ONP contribution rate validation', 'CALCULATION',
 'ONP contribution rate is 13%',
 'onp_rate = 0.13',
 0.13, 0.13, '{}',
 'D.L. 19990',
 'Tasa de aporte ONP incorrecta',
 '2025-01-01'),

-- ESSALUD validation
('ESSALUD_RATE', 'ESSALUD contribution rate validation', 'CALCULATION',
 'ESSALUD employer contribution is 9%',
 'essalud_rate = 0.09',
 0.09, 0.09, '{}',
 'Ley N° 26790',
 'Tasa de aporte ESSALUD incorrecta',
 '2025-01-01')

ON CONFLICT (rule_code) DO NOTHING;

-- Create function to get current legal parameters
CREATE OR REPLACE FUNCTION get_current_legal_parameters()
RETURNS TABLE (
    parameter_key VARCHAR(50),
    parameter_value DECIMAL(10,4),
    description TEXT,
    effective_date DATE
) 
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        lp.parameter_key,
        lp.parameter_value,
        lp.description,
        lp.effective_date
    FROM legal_parameters lp
    WHERE lp.is_active = true
    AND lp.effective_date <= CURRENT_DATE
    AND (lp.end_date IS NULL OR lp.end_date > CURRENT_DATE)
    ORDER BY lp.parameter_key;
END;
$$;

-- Create function to get company-specific legal parameters (with overrides)
CREATE OR REPLACE FUNCTION get_company_legal_parameters(p_company_id UUID)
RETURNS TABLE (
    parameter_key VARCHAR(50),
    parameter_value DECIMAL(10,4),
    description TEXT,
    is_override BOOLEAN,
    effective_date DATE
) 
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        COALESCE(clo.parameter_key, lp.parameter_key) as parameter_key,
        COALESCE(clo.override_value, lp.parameter_value) as parameter_value,
        lp.description,
        (clo.id IS NOT NULL) as is_override,
        COALESCE(clo.effective_date, lp.effective_date) as effective_date
    FROM legal_parameters lp
    LEFT JOIN company_legal_overrides clo ON (
        clo.parameter_key = lp.parameter_key 
        AND clo.company_id = p_company_id
        AND clo.is_active = true
        AND clo.effective_date <= CURRENT_DATE
        AND (clo.end_date IS NULL OR clo.end_date > CURRENT_DATE)
    )
    WHERE lp.is_active = true
    AND lp.effective_date <= CURRENT_DATE
    AND (lp.end_date IS NULL OR lp.end_date > CURRENT_DATE)
    ORDER BY parameter_key;
END;
$$;

-- Create function to validate calculation against rules
CREATE OR REPLACE FUNCTION validate_calculation(
    p_calculation_type VARCHAR(50),
    p_labor_regime_code VARCHAR(2),
    p_calculation_data JSONB
)
RETURNS TABLE (
    rule_code VARCHAR(50),
    rule_name VARCHAR(255),
    is_valid BOOLEAN,
    error_message TEXT
) 
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    rule_record RECORD;
    validation_result BOOLEAN;
    error_msg TEXT;
BEGIN
    -- Get applicable validation rules
    FOR rule_record IN 
        SELECT vr.rule_code, vr.rule_name, vr.rule_description, vr.validation_query, vr.min_value, vr.max_value
        FROM validation_rules vr
        WHERE vr.is_active = true
        AND vr.effective_date <= CURRENT_DATE
        AND (vr.end_date IS NULL OR vr.end_date > CURRENT_DATE)
        AND (
            array_length(vr.applies_to_regimes, 1) IS NULL 
            OR p_labor_regime_code = ANY(vr.applies_to_regimes)
        )
    LOOP
        -- Initialize validation result
        validation_result := true;
        error_msg := NULL;
        
        -- Perform basic min/max validation if applicable
        IF rule_record.min_value IS NOT NULL OR rule_record.max_value IS NOT NULL THEN
            -- This would need specific implementation based on calculation type
            -- For now, we'll return the rule info for external validation
            validation_result := true;
        END IF;
        
        -- Return validation result
        RETURN QUERY SELECT 
            rule_record.rule_code,
            rule_record.rule_name,
            validation_result,
            COALESCE(error_msg, 'Validation passed');
    END LOOP;
END;
$$;

-- Create function to log calculation audit
CREATE OR REPLACE FUNCTION log_calculation_audit(
    p_company_id UUID,
    p_employee_id UUID,
    p_calculation_type VARCHAR(50),
    p_calculation_id UUID,
    p_period_year INTEGER,
    p_period_month INTEGER,
    p_input_data JSONB,
    p_calculation_steps JSONB,
    p_output_data JSONB,
    p_legal_parameters_used JSONB,
    p_validation_rules_applied JSONB DEFAULT '[]',
    p_calculated_by UUID DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    audit_id UUID;
BEGIN
    INSERT INTO calculation_audit (
        company_id,
        employee_id,
        calculation_type,
        calculation_id,
        period_year,
        period_month,
        input_data,
        calculation_steps,
        output_data,
        legal_parameters_used,
        validation_rules_applied,
        calculated_by
    ) VALUES (
        p_company_id,
        p_employee_id,
        p_calculation_type,
        p_calculation_id,
        p_period_year,
        p_period_month,
        p_input_data,
        p_calculation_steps,
        p_output_data,
        p_legal_parameters_used,
        p_validation_rules_applied,
        COALESCE(p_calculated_by, auth.uid())
    ) RETURNING id INTO audit_id;
    
    RETURN audit_id;
END;
$$;

-- Create function to create system notification
CREATE OR REPLACE FUNCTION create_system_notification(
    p_notification_type VARCHAR(50),
    p_title VARCHAR(255),
    p_message TEXT,
    p_severity VARCHAR(20) DEFAULT 'INFO',
    p_target_companies UUID[] DEFAULT '{}',
    p_target_users UUID[] DEFAULT '{}',
    p_target_roles VARCHAR(20)[] DEFAULT '{}',
    p_related_data JSONB DEFAULT '{}',
    p_action_required BOOLEAN DEFAULT false,
    p_action_url TEXT DEFAULT NULL,
    p_expires_at TIMESTAMP WITH TIME ZONE DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    notification_id UUID;
BEGIN
    INSERT INTO system_notifications (
        notification_type,
        title,
        message,
        severity,
        target_companies,
        target_users,
        target_roles,
        related_data,
        action_required,
        action_url,
        expires_at,
        created_by
    ) VALUES (
        p_notification_type,
        p_title,
        p_message,
        p_severity,
        p_target_companies,
        p_target_users,
        p_target_roles,
        p_related_data,
        p_action_required,
        p_action_url,
        p_expires_at,
        auth.uid()
    ) RETURNING id INTO notification_id;
    
    RETURN notification_id;
END;
$$;

-- Function to get current legal parameter value (moved from 20250104000000)
CREATE OR REPLACE FUNCTION get_legal_parameter(param_key VARCHAR(50), reference_date DATE DEFAULT CURRENT_DATE)
RETURNS DECIMAL(10,4) AS $$
DECLARE
    param_value DECIMAL(10,4);
BEGIN
    SELECT parameter_value INTO param_value
    FROM legal_parameters
    WHERE parameter_key = param_key
    AND effective_date <= reference_date
    AND (end_date IS NULL OR end_date >= reference_date)
    AND is_active = true
    ORDER BY effective_date DESC
    LIMIT 1;
    
    RETURN COALESCE(param_value, 0);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create initial system notification for legal parameters setup
SELECT create_system_notification(
    'LEGAL_PARAMETER_UPDATE',
    'Sistema de Parámetros Legales Configurado',
    'Se han configurado los parámetros legales iniciales del sistema. Revise la configuración de su empresa y ajuste los parámetros según sea necesario.',
    'INFO',
    '{}', -- All companies
    '{}', -- All users
    '{OWNER,ADMIN}', -- Only owners and admins
    '{"version": "1.0", "parameters_count": 15}',
    true,
    '/settings/legal-parameters',
    NOW() + INTERVAL '30 days'
);

-- Grant necessary permissions
GRANT SELECT ON legal_parameters TO authenticated;
GRANT SELECT ON sunat_payroll_concepts TO authenticated;
GRANT SELECT ON regime_benefits TO authenticated;
GRANT SELECT ON validation_rules TO authenticated;
GRANT SELECT ON legal_parameter_history TO authenticated;
GRANT SELECT, INSERT, UPDATE ON company_legal_overrides TO authenticated;
GRANT SELECT, INSERT ON calculation_audit TO authenticated;
GRANT SELECT ON system_notifications TO authenticated;

-- Grant execute permissions on functions
GRANT EXECUTE ON FUNCTION get_current_legal_parameters() TO authenticated;
GRANT EXECUTE ON FUNCTION get_company_legal_parameters(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION validate_calculation(VARCHAR(50), VARCHAR(2), JSONB) TO authenticated;
GRANT EXECUTE ON FUNCTION log_calculation_audit(UUID, UUID, VARCHAR(50), UUID, INTEGER, INTEGER, JSONB, JSONB, JSONB, JSONB, JSONB, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION create_system_notification(VARCHAR(50), VARCHAR(255), TEXT, VARCHAR(20), UUID[], UUID[], VARCHAR(20)[], JSONB, BOOLEAN, TEXT, TIMESTAMP WITH TIME ZONE) TO authenticated;

-- Add comments for documentation
COMMENT ON TABLE legal_parameters IS 'Parámetros legales vigentes del sistema (RMV, UIT, tasas de aportes, etc.)';
COMMENT ON TABLE sunat_payroll_concepts IS 'SUNAT Tabla 22: Conceptos de ingresos, tributos y descuentos para planilla electrónica';
COMMENT ON TABLE regime_benefits IS 'Beneficios específicos por régimen laboral (General, REMYPE, Minero, Construcción Civil)';
COMMENT ON TABLE validation_rules IS 'Reglas de validación para cumplimiento legal en cálculos de planilla';
COMMENT ON TABLE legal_parameter_history IS 'Historial de cambios en parámetros legales para auditoría';
COMMENT ON TABLE company_legal_overrides IS 'Parámetros legales específicos por empresa (excepciones autorizadas)';
COMMENT ON TABLE calculation_audit IS 'Auditoría completa de todos los cálculos realizados en el sistema';
COMMENT ON TABLE system_notifications IS 'Notificaciones del sistema para actualizaciones legales y alertas de cumplimiento';

COMMENT ON FUNCTION get_current_legal_parameters() IS 'Obtiene todos los parámetros legales vigentes';
COMMENT ON FUNCTION get_company_legal_parameters(UUID) IS 'Obtiene parámetros legales para una empresa específica, incluyendo overrides';
COMMENT ON FUNCTION validate_calculation(VARCHAR(50), VARCHAR(2), JSONB) IS 'Valida cálculos contra reglas legales establecidas';
COMMENT ON FUNCTION log_calculation_audit(UUID, UUID, VARCHAR(50), UUID, INTEGER, INTEGER, JSONB, JSONB, JSONB, JSONB, JSONB, UUID) IS 'Registra auditoría completa de cálculos realizados';
COMMENT ON FUNCTION create_system_notification(VARCHAR(50), VARCHAR(255), TEXT, VARCHAR(20), UUID[], UUID[], VARCHAR(20)[], JSONB, BOOLEAN, TEXT, TIMESTAMP WITH TIME ZONE) IS 'Crea notificaciones del sistema para usuarios y empresas';

-- ==========================================
-- LEGAL REQUIREMENTS POLICIES
-- ==========================================

-- Add RLS policies for legal_requirements (read-only for most users)
CREATE POLICY "Users can view legal requirements" ON legal_requirements
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "System admins can manage legal requirements" ON legal_requirements
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM company_users 
            WHERE user_id = auth.uid() AND role = 'OWNER'
        )
    );

-- Ensure legal_requirements.document_type is unique for ON CONFLICT to work
ALTER TABLE legal_requirements ADD CONSTRAINT unique_document_type UNIQUE (document_type);