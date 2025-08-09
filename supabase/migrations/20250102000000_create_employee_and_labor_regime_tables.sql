-- Create employee and labor regime tables for Sistema de Planillas Peru
-- Migration: 20250102000000_create_employee_and_labor_regime_tables.sql
-- Task: 11.2 Create employee and labor regime tables
-- References: docs/regimenes-laborales-peru.md, docs/t-registro-estructura.md

-- Create SUNAT document types table (Tabla 3)
CREATE TABLE IF NOT EXISTS sunat_document_types (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    description VARCHAR(100) NOT NULL,
    abbreviated_description VARCHAR(50),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Check constraint for valid codes
    CONSTRAINT sunat_document_types_code_check CHECK (code ~ '^[0-9]{2}$')
);

-- Create countries table (Tabla 26)
CREATE TABLE IF NOT EXISTS countries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(3) NOT NULL UNIQUE, -- ISO 3166-1 alpha-3
    name VARCHAR(100) NOT NULL,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create labor regimes table (Tabla 33)
CREATE TABLE IF NOT EXISTS labor_regimes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    name VARCHAR(200) NOT NULL,
    abbreviated_name VARCHAR(50) NOT NULL,
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    
    -- Regime-specific parameters
    vacation_days INTEGER DEFAULT 30,
    gratification_months DECIMAL(3,1) DEFAULT 1.0, -- 1.0 for full, 0.5 for half
    cts_months DECIMAL(3,1) DEFAULT 1.0, -- 1.0 for full, reduced for REMYPE
    minimum_wage_multiplier DECIMAL(4,2) DEFAULT 1.0, -- 1.25 for mining
    
    -- Contribution rates
    essalud_rate DECIMAL(5,2) DEFAULT 9.00,
    senati_rate DECIMAL(5,2) DEFAULT 0.75,
    sencico_rate DECIMAL(5,2) DEFAULT 0.20,
    
    -- REMYPE specific fields
    is_remype BOOLEAN DEFAULT false,
    remype_max_uit INTEGER, -- 150 for micro, 1700 for small
    remype_grace_years INTEGER, -- 1 for micro->small, 3 for small->general
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create pension systems table (Tabla 4)
CREATE TABLE IF NOT EXISTS pension_systems (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    type VARCHAR(20) NOT NULL CHECK (type IN ('ONP', 'AFP', 'NONE')),
    contribution_rate DECIMAL(5,2), -- Percentage rate
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create health systems table (Tabla 5)
CREATE TABLE IF NOT EXISTS health_systems (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    type VARCHAR(20) NOT NULL CHECK (type IN ('ESSALUD', 'SIS', 'EPS', 'NONE')),
    contribution_rate DECIMAL(5,2), -- Percentage rate
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create financial entities table (Tabla 6)
CREATE TABLE IF NOT EXISTS financial_entities (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(3) NOT NULL UNIQUE,
    name VARCHAR(200) NOT NULL,
    type VARCHAR(20) NOT NULL CHECK (type IN ('BANK', 'SAVINGS_BANK', 'CREDIT_UNION', 'FINANCIAL_COMPANY')),
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create account types table (Tabla 7)
CREATE TABLE IF NOT EXISTS account_types (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    name VARCHAR(100) NOT NULL,
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create employees table following T-Registro structure
CREATE TABLE IF NOT EXISTS employees (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    
    -- Personal Information (T-Registro fields 1-3)
    document_type_id UUID NOT NULL REFERENCES sunat_document_types(id),
    document_number VARCHAR(15) NOT NULL,
    country_id UUID REFERENCES countries(id), -- Required for passports and foreign documents
    
    -- Basic Information
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    full_name VARCHAR(255) GENERATED ALWAYS AS (first_name || ' ' || last_name) STORED,
    email VARCHAR(255),
    phone VARCHAR(20),
    address TEXT,
    
    -- Employment Information (T-Registro fields 4-7)
    labor_regime_id UUID NOT NULL REFERENCES labor_regimes(id),
    education_level VARCHAR(2), -- Tabla 9
    worker_type VARCHAR(2) NOT NULL DEFAULT '01', -- Tabla 1: 01=Private worker
    contract_type VARCHAR(2) NOT NULL DEFAULT '01', -- Tabla 2: 01=Indefinite
    
    -- Pension and Health (T-Registro fields 8-9)
    pension_system_id UUID NOT NULL REFERENCES pension_systems(id),
    health_system_id UUID NOT NULL REFERENCES health_systems(id),
    
    -- Employment Dates (T-Registro fields 10-11)
    hire_date DATE NOT NULL,
    termination_date DATE,
    
    -- Salary Information (T-Registro fields 12, 15-16)
    basic_salary DECIMAL(10,2) NOT NULL CHECK (basic_salary > 0),
    payroll_periodicity VARCHAR(1) DEFAULT '1' CHECK (payroll_periodicity IN ('1', '2', '3', '4', '5')), -- 1=Monthly
    initial_basic_salary DECIMAL(10,2), -- For D.L. 728 workers
    
    -- Work Conditions (T-Registro fields 13-14, 24-27)
    is_night_shift BOOLEAN DEFAULT false,
    is_unionized BOOLEAN DEFAULT false,
    workday_type VARCHAR(2) DEFAULT '01' CHECK (workday_type IN ('01', '02', '03', '04', '05', '06')), -- 01=Full time
    weekly_hours INTEGER DEFAULT 48 CHECK (weekly_hours <= 48),
    work_zone VARCHAR(2) DEFAULT '01' CHECK (work_zone IN ('01', '02', '03', '04', '05', '06')), -- 01=Coast
    has_transport_subsidy BOOLEAN DEFAULT false,
    
    -- Payment Information (T-Registro fields 19-22)
    payment_type VARCHAR(1) DEFAULT '2' CHECK (payment_type IN ('1', '2')), -- 1=Cash, 2=Bank
    bank_account_cci VARCHAR(20),
    financial_entity_id UUID REFERENCES financial_entities(id),
    account_type_id UUID REFERENCES account_types(id),
    
    -- Legal Information (T-Registro fields 17-18)
    status VARCHAR(2) DEFAULT '01' CHECK (status IN ('01', '02', '03', '04', '05', '06', '07', '08', '09')), -- 01=Active
    is_fifth_category_exempt BOOLEAN DEFAULT false,
    
    -- Additional Information (T-Registro fields 23, 28-29)
    link_type VARCHAR(2) DEFAULT '01' CHECK (link_type IN ('01', '02', '03', '04')), -- 01=Direct
    training_modality VARCHAR(2) DEFAULT '00', -- 00=Not applicable
    agreement_employer_ruc VARCHAR(11),
    
    -- Benefits Information
    has_family_allowance BOOLEAN DEFAULT false,
    family_allowance_children INTEGER DEFAULT 0 CHECK (family_allowance_children >= 0),
    
    -- System fields
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Constraints
    UNIQUE(company_id, document_number), -- Unique document per company
    
    -- Check constraints
    CONSTRAINT employees_termination_after_hire CHECK (termination_date IS NULL OR termination_date >= hire_date),
    CONSTRAINT employees_bank_account_required CHECK (
        payment_type = '1' OR 
        (payment_type = '2' AND bank_account_cci IS NOT NULL AND financial_entity_id IS NOT NULL AND account_type_id IS NOT NULL)
    ),
    CONSTRAINT employees_email_valid CHECK (email IS NULL OR email ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    CONSTRAINT employees_phone_valid CHECK (phone IS NULL OR phone ~ '^(\+51|51|)[0-9]{8,9}$'), -- Peruvian phone format
    CONSTRAINT employees_family_allowance_logic CHECK (
        (has_family_allowance = false AND family_allowance_children = 0) OR
        (has_family_allowance = true AND family_allowance_children > 0)
    )
    -- Note: Country validation will be handled by application logic or trigger
    -- Cannot use subquery in CHECK constraint
);

-- Create employee labor history table for regime changes tracking
CREATE TABLE IF NOT EXISTS employee_labor_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    labor_regime_id UUID NOT NULL REFERENCES labor_regimes(id),
    effective_date DATE NOT NULL,
    end_date DATE,
    reason VARCHAR(255),
    preserve_benefits BOOLEAN DEFAULT false, -- For workers transitioning from general to REMYPE
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Constraints
    CONSTRAINT employee_labor_history_dates CHECK (end_date IS NULL OR end_date >= effective_date)
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_sunat_document_types_code ON sunat_document_types(code);
CREATE INDEX IF NOT EXISTS idx_sunat_document_types_active ON sunat_document_types(is_active);

CREATE INDEX IF NOT EXISTS idx_countries_code ON countries(code);
CREATE INDEX IF NOT EXISTS idx_countries_active ON countries(is_active);

CREATE INDEX IF NOT EXISTS idx_labor_regimes_code ON labor_regimes(code);
CREATE INDEX IF NOT EXISTS idx_labor_regimes_active ON labor_regimes(is_active);
CREATE INDEX IF NOT EXISTS idx_labor_regimes_remype ON labor_regimes(is_remype);

CREATE INDEX IF NOT EXISTS idx_pension_systems_code ON pension_systems(code);
CREATE INDEX IF NOT EXISTS idx_pension_systems_type ON pension_systems(type);
CREATE INDEX IF NOT EXISTS idx_pension_systems_active ON pension_systems(is_active);

CREATE INDEX IF NOT EXISTS idx_health_systems_code ON health_systems(code);
CREATE INDEX IF NOT EXISTS idx_health_systems_type ON health_systems(type);
CREATE INDEX IF NOT EXISTS idx_health_systems_active ON health_systems(is_active);

CREATE INDEX IF NOT EXISTS idx_financial_entities_code ON financial_entities(code);
CREATE INDEX IF NOT EXISTS idx_financial_entities_type ON financial_entities(type);
CREATE INDEX IF NOT EXISTS idx_financial_entities_active ON financial_entities(is_active);

CREATE INDEX IF NOT EXISTS idx_account_types_code ON account_types(code);
CREATE INDEX IF NOT EXISTS idx_account_types_active ON account_types(is_active);

CREATE INDEX IF NOT EXISTS idx_employees_company_id ON employees(company_id);
CREATE INDEX IF NOT EXISTS idx_employees_document ON employees(document_type_id, document_number);
CREATE INDEX IF NOT EXISTS idx_employees_labor_regime ON employees(labor_regime_id);
CREATE INDEX IF NOT EXISTS idx_employees_pension_system ON employees(pension_system_id);
CREATE INDEX IF NOT EXISTS idx_employees_health_system ON employees(health_system_id);
CREATE INDEX IF NOT EXISTS idx_employees_hire_date ON employees(hire_date);
CREATE INDEX IF NOT EXISTS idx_employees_status ON employees(status);
CREATE INDEX IF NOT EXISTS idx_employees_is_active ON employees(is_active);
CREATE INDEX IF NOT EXISTS idx_employees_full_name ON employees(full_name);
CREATE INDEX IF NOT EXISTS idx_employees_email ON employees(email);
CREATE INDEX IF NOT EXISTS idx_employees_company_active ON employees(company_id, is_active);
CREATE INDEX IF NOT EXISTS idx_employees_company_status ON employees(company_id, status) WHERE status IN ('01', '02');
CREATE INDEX IF NOT EXISTS idx_employees_termination_date ON employees(termination_date) WHERE termination_date IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_employee_labor_history_employee_id ON employee_labor_history(employee_id);
CREATE INDEX IF NOT EXISTS idx_employee_labor_history_regime ON employee_labor_history(labor_regime_id);
CREATE INDEX IF NOT EXISTS idx_employee_labor_history_dates ON employee_labor_history(effective_date, end_date);

-- Enable Row Level Security (RLS)
ALTER TABLE sunat_document_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE countries ENABLE ROW LEVEL SECURITY;
ALTER TABLE labor_regimes ENABLE ROW LEVEL SECURITY;
ALTER TABLE pension_systems ENABLE ROW LEVEL SECURITY;
ALTER TABLE health_systems ENABLE ROW LEVEL SECURITY;
ALTER TABLE financial_entities ENABLE ROW LEVEL SECURITY;
ALTER TABLE account_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE employees ENABLE ROW LEVEL SECURITY;
ALTER TABLE employee_labor_history ENABLE ROW LEVEL SECURITY;

-- RLS Policies for catalog tables (read-only for authenticated users)
CREATE POLICY "Authenticated users can view document types" ON sunat_document_types
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view countries" ON countries
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view labor regimes" ON labor_regimes
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view pension systems" ON pension_systems
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view health systems" ON health_systems
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view financial entities" ON financial_entities
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view account types" ON account_types
    FOR SELECT USING (auth.uid() IS NOT NULL);

-- RLS Policies for employees (company isolation) - Updated version
CREATE POLICY "Users can view employees for their companies" ON employees
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "Users can create employees for their companies" ON employees
    FOR INSERT WITH CHECK (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

CREATE POLICY "Users can update employees for their companies" ON employees
    FOR UPDATE USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER', 'HR_ASSISTANT')
        )
    );

CREATE POLICY "Users can delete employees for their companies" ON employees
    FOR DELETE USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

-- RLS Policies for employee labor history
CREATE POLICY "Users can view labor history for their company employees" ON employee_labor_history
    FOR SELECT USING (
        employee_id IN (
            SELECT id FROM employees
            WHERE company_id IN (
                SELECT company_id FROM company_users 
                WHERE user_id = auth.uid() AND is_active = true
            )
        )
    );

CREATE POLICY "Users can manage labor history for their company employees" ON employee_labor_history
    FOR ALL USING (
        employee_id IN (
            SELECT id FROM employees
            WHERE company_id IN (
                SELECT company_id FROM company_users 
                WHERE user_id = auth.uid() AND is_active = true
                AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
            )
        )
    );

-- Create triggers for updated_at columns
CREATE TRIGGER update_labor_regimes_updated_at 
    BEFORE UPDATE ON labor_regimes 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_employees_updated_at 
    BEFORE UPDATE ON employees 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Insert SUNAT document types (Tabla 3)
INSERT INTO sunat_document_types (code, description, abbreviated_description) VALUES
('01', 'DNI', 'DNI'),
('04', 'Carné de Extranjería', 'CE'),
('07', 'Pasaporte', 'Pasaporte'),
('09', 'Carné de Solicitante de Refugio', 'CSR'),
('22', 'Carné de Identidad de Representante de Estado Extranjero', 'CI-REE'),
('23', 'Permiso Temporal de Permanencia (PTP)', 'PTP'),
('24', 'Documento de identidad extranjero', 'Doc. Extranjero'),
('26', 'Carné del CPP (Cuerpo de Paz del Perú)', 'CPP')
ON CONFLICT (code) DO NOTHING;

-- Insert main countries (Tabla 26)
INSERT INTO countries (code, name) VALUES
('PER', 'Perú'),
('ARG', 'Argentina'),
('BOL', 'Bolivia'),
('BRA', 'Brasil'),
('CHL', 'Chile'),
('COL', 'Colombia'),
('ECU', 'Ecuador'),
('GUY', 'Guyana'),
('PRY', 'Paraguay'),
('SUR', 'Suriname'),
('URY', 'Uruguay'),
('VEN', 'Venezuela'),
('USA', 'Estados Unidos'),
('CAN', 'Canadá'),
('MEX', 'México'),
('ESP', 'España'),
('FRA', 'Francia'),
('ITA', 'Italia'),
('DEU', 'Alemania'),
('GBR', 'Reino Unido'),
('CHN', 'China'),
('JPN', 'Japón'),
('KOR', 'Corea del Sur'),
('IND', 'India'),
('AUS', 'Australia')
ON CONFLICT (code) DO NOTHING;

-- Insert labor regimes (Tabla 33) with Peruvian specifics
INSERT INTO labor_regimes (code, name, abbreviated_name, description, vacation_days, gratification_months, cts_months, minimum_wage_multiplier, essalud_rate, senati_rate, sencico_rate, is_remype, remype_max_uit, remype_grace_years) VALUES
(
    '01', 
    'PRIVADO GENERAL - DECRETO LEGISLATIVO N.° 728', 
    'D LEG N.° 728',
    'Régimen laboral general del sector privado con beneficios completos al 100%',
    30, 1.0, 1.0, 1.0, 9.00, 0.75, 0.00, false, NULL, NULL
),
(
    '16', 
    'MICROEMPRESA D. LEG. 1086', 
    'MICROEMPRESA',
    'Régimen laboral especial para microempresas inscritas en REMYPE (hasta 150 UIT)',
    15, 0.0, 0.0, 1.0, 9.00, 0.75, 0.00, true, 150, 1
),
(
    '17', 
    'PEQUEÑA EMPRESA D. LEG. 1086', 
    'PEQUEÑA EMPRESA',
    'Régimen laboral especial para pequeñas empresas inscritas en REMYPE (hasta 1,700 UIT)',
    15, 0.5, 0.5, 1.0, 9.00, 0.75, 0.00, true, 1700, 3
),
(
    '18', 
    'AGRARIO LEY 27360', 
    'AGRARIO',
    'Régimen laboral agrario con beneficios especiales',
    30, 1.0, 1.0, 1.0, 9.00, 0.75, 0.00, false, NULL, NULL
),
(
    '19', 
    'EXPORTACION NO TRADICIONAL D. LEY 22342', 
    'EXPORTACION NO TRADICIONAL',
    'Régimen especial para empresas de exportación no tradicional',
    30, 1.0, 1.0, 1.0, 9.00, 0.75, 0.00, false, NULL, NULL
),
(
    '20', 
    'MINEROS', 
    'MINEROS',
    'Régimen laboral minero con remuneración mínima incrementada en 25%',
    30, 1.0, 1.0, 1.25, 9.00, 0.75, 0.00, false, NULL, NULL
),
(
    '21', 
    'CONSTRUCCION CIVIL', 
    'CONSTRUCCION CIVIL',
    'Régimen especial de construcción civil con jornales diarios y bonificaciones específicas',
    30, 1.0, 0.15, 1.0, 9.00, 0.75, 0.20, false, NULL, NULL -- CTS is 15% of basic salary
)
ON CONFLICT (code) DO NOTHING;

-- Insert pension systems (Tabla 4)
INSERT INTO pension_systems (code, name, type, contribution_rate) VALUES
('01', 'ONP - Sistema Nacional de Pensiones', 'ONP', 13.00),
('02', 'AFP - Administradora de Fondos de Pensiones', 'AFP', 10.00), -- Variable by AFP
('03', 'No afiliado', 'NONE', 0.00),
('04', 'Sistema Privado de Pensiones (SPP)', 'AFP', 10.00)
ON CONFLICT (code) DO NOTHING;

-- Insert health systems (Tabla 5)
INSERT INTO health_systems (code, name, type, contribution_rate) VALUES
('01', 'ESSALUD', 'ESSALUD', 9.00),
('02', 'SIS - Seguro Integral de Salud', 'SIS', 0.00),
('03', 'EPS Pago Directo', 'EPS', 9.00),
('04', 'EsSalud Migrante', 'ESSALUD', 9.00),
('05', 'No asegurado', 'NONE', 0.00),
('06', 'Seguro privado de salud', 'EPS', 0.00)
ON CONFLICT (code) DO NOTHING;

-- Insert main financial entities (Tabla 6) - Sample of most common ones
INSERT INTO financial_entities (code, name, type) VALUES
('001', 'Banco de la Nación', 'BANK'),
('002', 'Banco Central de Reserva del Perú', 'BANK'),
('003', 'Banco del Fondo Nacional de Vivienda', 'BANK'),
('004', 'Banco de Crédito del Perú', 'BANK'),
('007', 'Banco Interamericano de Finanzas (BanBif)', 'BANK'),
('019', 'Caja Municipal de Lima', 'SAVINGS_BANK'),
('021', 'Scotiabank Perú', 'BANK'),
('034', 'Banco Pichincha', 'BANK'),
('081', 'Caja Cusco', 'SAVINGS_BANK'),
('151', 'Mibanco', 'BANK'),
('009', 'Banco Interbank', 'BANK'),
('011', 'BBVA', 'BANK')
ON CONFLICT (code) DO NOTHING;

-- Insert account types (Tabla 7)
INSERT INTO account_types (code, name, description) VALUES
('01', 'Cuenta Corriente', 'Cuenta corriente bancaria'),
('02', 'Cuenta de Ahorros', 'Cuenta de ahorros'),
('03', 'Cuenta Simple', 'Cuenta simple'),
('04', 'Cuenta MiPyME', 'Cuenta especial para micro y pequeñas empresas')
ON CONFLICT (code) DO NOTHING;

-- Update companies table to link with labor_regimes
ALTER TABLE companies 
ADD CONSTRAINT companies_labor_regime_fk 
FOREIGN KEY (labor_regime_id) REFERENCES labor_regimes(id);

-- Add comment for the constraint
COMMENT ON CONSTRAINT companies_labor_regime_fk ON companies IS 'Links companies to their applicable labor regime';

-- Create helper functions

-- Function to get employee with full details (removed SECURITY DEFINER for security)
CREATE OR REPLACE FUNCTION get_employee_details(employee_uuid UUID)
RETURNS TABLE (
    employee_id UUID,
    full_name VARCHAR(255),
    document_type VARCHAR(100),
    document_number VARCHAR(15),
    labor_regime VARCHAR(200),
    basic_salary DECIMAL(10,2),
    hire_date DATE,
    is_active BOOLEAN,
    company_name VARCHAR(255)
) AS $$
BEGIN
    -- Validate user has permission to view this employee
    IF NOT EXISTS (
        SELECT 1 FROM employees e
        INNER JOIN company_users cu ON cu.company_id = e.company_id
        WHERE e.id = employee_uuid 
        AND cu.user_id = auth.uid() 
        AND cu.is_active = true
    ) THEN
        RAISE EXCEPTION 'Access denied to employee data';
    END IF;
    
    RETURN QUERY
    SELECT 
        e.id as employee_id,
        e.full_name,
        dt.description as document_type,
        e.document_number,
        lr.name as labor_regime,
        e.basic_salary,
        e.hire_date,
        e.is_active,
        c.business_name as company_name
    FROM employees e
    INNER JOIN sunat_document_types dt ON dt.id = e.document_type_id
    INNER JOIN labor_regimes lr ON lr.id = e.labor_regime_id
    INNER JOIN companies c ON c.id = e.company_id
    WHERE e.id = employee_uuid;
END;
$$ LANGUAGE plpgsql;

-- Function to check if employee can change labor regime
CREATE OR REPLACE FUNCTION can_change_labor_regime(
    employee_uuid UUID,
    new_regime_code VARCHAR(2)
)
RETURNS BOOLEAN AS $$
DECLARE
    current_regime_code VARCHAR(2);
    current_regime_remype BOOLEAN;
    new_regime_remype BOOLEAN;
    hire_date_check DATE;
BEGIN
    -- Get current regime info
    SELECT lr.code, lr.is_remype, e.hire_date
    INTO current_regime_code, current_regime_remype, hire_date_check
    FROM employees e
    INNER JOIN labor_regimes lr ON lr.id = e.labor_regime_id
    WHERE e.id = employee_uuid;
    
    -- Get new regime info
    SELECT is_remype INTO new_regime_remype
    FROM labor_regimes
    WHERE code = new_regime_code;
    
    -- Rule: Cannot change from general (01) to REMYPE if hired before company REMYPE registration
    -- This would need additional company REMYPE registration date logic
    
    -- Rule: Cannot change from REMYPE back to general without 1-year gap
    -- This would need termination and rehire logic
    
    -- For now, allow all changes (business rules can be added later)
    RETURN true;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to calculate family allowance eligibility (with security validation)
CREATE OR REPLACE FUNCTION calculate_family_allowance(employee_uuid UUID)
RETURNS DECIMAL(10,2) AS $$
DECLARE
    children_count INTEGER;
    current_rmv DECIMAL(10,2) := 1130.00; -- Current RMV 2025
    allowance_rate DECIMAL(4,2) := 0.10; -- 10% of RMV
BEGIN
    -- Validate user has permission to access this employee
    IF NOT EXISTS (
        SELECT 1 FROM employees e
        INNER JOIN company_users cu ON cu.company_id = e.company_id
        WHERE e.id = employee_uuid 
        AND cu.user_id = auth.uid() 
        AND cu.is_active = true
    ) THEN
        RAISE EXCEPTION 'Access denied to employee data';
    END IF;
    
    SELECT family_allowance_children INTO children_count
    FROM employees
    WHERE id = employee_uuid AND has_family_allowance = true;
    
    IF children_count > 0 THEN
        RETURN current_rmv * allowance_rate;
    ELSE
        RETURN 0.00;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Function to get T-Registro export data for an employee
CREATE OR REPLACE FUNCTION get_employee_t_registro_data(employee_uuid UUID)
RETURNS TABLE (
    document_type_code VARCHAR(2),
    document_number VARCHAR(15),
    country_code VARCHAR(3),
    labor_regime_code VARCHAR(2),
    education_level VARCHAR(2),
    worker_type VARCHAR(2),
    contract_type VARCHAR(2),
    pension_system_code VARCHAR(2),
    health_system_code VARCHAR(2),
    hire_date_formatted VARCHAR(10),
    termination_date_formatted VARCHAR(10),
    basic_salary_formatted VARCHAR(10),
    is_night_shift_flag VARCHAR(1),
    is_unionized_flag VARCHAR(1),
    payroll_periodicity VARCHAR(1),
    initial_basic_salary_formatted VARCHAR(10),
    status VARCHAR(2),
    is_fifth_category_exempt_flag VARCHAR(1),
    payment_type VARCHAR(1),
    bank_account_cci VARCHAR(20),
    financial_entity_code VARCHAR(3),
    account_type_code VARCHAR(2),
    link_type VARCHAR(2),
    workday_type VARCHAR(2),
    weekly_hours_str VARCHAR(2),
    work_zone VARCHAR(2),
    has_transport_subsidy_flag VARCHAR(1),
    training_modality VARCHAR(2),
    agreement_employer_ruc VARCHAR(11)
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        dt.code as document_type_code,
        e.document_number,
        COALESCE(c.code, '') as country_code,
        lr.code as labor_regime_code,
        COALESCE(e.education_level, '') as education_level,
        e.worker_type,
        e.contract_type,
        ps.code as pension_system_code,
        hs.code as health_system_code,
        TO_CHAR(e.hire_date, 'DD/MM/YYYY') as hire_date_formatted,
        COALESCE(TO_CHAR(e.termination_date, 'DD/MM/YYYY'), '') as termination_date_formatted,
        e.basic_salary::VARCHAR(10) as basic_salary_formatted,
        CASE WHEN e.is_night_shift THEN '1' ELSE '0' END as is_night_shift_flag,
        CASE WHEN e.is_unionized THEN '1' ELSE '0' END as is_unionized_flag,
        e.payroll_periodicity,
        COALESCE(e.initial_basic_salary::VARCHAR(10), '') as initial_basic_salary_formatted,
        e.status,
        CASE WHEN e.is_fifth_category_exempt THEN '1' ELSE '0' END as is_fifth_category_exempt_flag,
        e.payment_type,
        COALESCE(e.bank_account_cci, '') as bank_account_cci,
        COALESCE(fe.code, '') as financial_entity_code,
        COALESCE(at.code, '') as account_type_code,
        e.link_type,
        e.workday_type,
        COALESCE(e.weekly_hours::VARCHAR(2), '') as weekly_hours_str,
        e.work_zone,
        CASE WHEN e.has_transport_subsidy THEN '1' ELSE '0' END as has_transport_subsidy_flag,
        e.training_modality,
        COALESCE(e.agreement_employer_ruc, '') as agreement_employer_ruc
    FROM employees e
    INNER JOIN sunat_document_types dt ON dt.id = e.document_type_id
    LEFT JOIN countries c ON c.id = e.country_id
    INNER JOIN labor_regimes lr ON lr.id = e.labor_regime_id
    INNER JOIN pension_systems ps ON ps.id = e.pension_system_id
    INNER JOIN health_systems hs ON hs.id = e.health_system_id
    LEFT JOIN financial_entities fe ON fe.id = e.financial_entity_id
    LEFT JOIN account_types at ON at.id = e.account_type_id
    WHERE e.id = employee_uuid;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create function to track labor regime changes
CREATE OR REPLACE FUNCTION track_labor_regime_change()
RETURNS TRIGGER AS $$
BEGIN
    -- If labor regime changed, insert into history
    IF OLD.labor_regime_id != NEW.labor_regime_id THEN
        -- Close previous regime period
        UPDATE employee_labor_history 
        SET end_date = CURRENT_DATE
        WHERE employee_id = NEW.id AND end_date IS NULL;
        
        -- Insert new regime period
        INSERT INTO employee_labor_history (
            employee_id, 
            labor_regime_id, 
            effective_date, 
            reason,
            created_by
        ) VALUES (
            NEW.id, 
            NEW.labor_regime_id, 
            CURRENT_DATE,
            'Automatic regime change',
            auth.uid()
        );
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for labor regime changes
CREATE TRIGGER employee_labor_regime_change_trigger
    AFTER UPDATE OF labor_regime_id ON employees
    FOR EACH ROW EXECUTE FUNCTION track_labor_regime_change();

-- Create function to validate country requirement for passports and foreign documents
CREATE OR REPLACE FUNCTION validate_employee_country_requirement()
RETURNS TRIGGER AS $$
DECLARE
    doc_type_code VARCHAR(2);
BEGIN
    -- Get document type code
    SELECT code INTO doc_type_code
    FROM sunat_document_types
    WHERE id = NEW.document_type_id;
    
    -- Check if country is required for this document type
    IF doc_type_code IN ('07', '24') AND NEW.country_id IS NULL THEN
        RAISE EXCEPTION 'Country is required for document type % (%)', 
            doc_type_code, 
            CASE 
                WHEN doc_type_code = '07' THEN 'Passport'
                WHEN doc_type_code = '24' THEN 'Foreign Document'
            END;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for country validation
CREATE TRIGGER employee_country_validation_trigger
    BEFORE INSERT OR UPDATE ON employees
    FOR EACH ROW EXECUTE FUNCTION validate_employee_country_requirement();

-- Create function to automatically set created_by
CREATE OR REPLACE FUNCTION set_employee_created_by()
RETURNS TRIGGER AS $$
BEGIN
    -- Set created_by to current user if not already set
    IF NEW.created_by IS NULL THEN
        NEW.created_by = auth.uid();
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger to automatically set created_by
CREATE TRIGGER employee_set_created_by_trigger
    BEFORE INSERT ON employees
    FOR EACH ROW EXECUTE FUNCTION set_employee_created_by();

-- Create function to validate RUC format
CREATE OR REPLACE FUNCTION validate_peruvian_ruc(ruc_value VARCHAR(11))
RETURNS BOOLEAN AS $$
BEGIN
    -- Basic format check
    IF LENGTH(ruc_value) != 11 OR ruc_value !~ '^[0-9]+$' THEN
        RETURN false;
    END IF;
    
    -- Check valid RUC start digits (10, 11, 15, 16, 17, 20)
    IF NOT (ruc_value ~ '^(10|11|15|16|17|20)[0-9]{9}$') THEN
        RETURN false;
    END IF;
    
    -- TODO: Add RUC verification digit validation
    -- For now, just return true for valid format
    RETURN true;
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Create function to validate Peruvian phone numbers
CREATE OR REPLACE FUNCTION validate_peruvian_phone(phone_value VARCHAR(20))
RETURNS BOOLEAN AS $$
BEGIN
    -- Allow null/empty values
    IF phone_value IS NULL OR LENGTH(TRIM(phone_value)) = 0 THEN
        RETURN true;
    END IF;
    
    -- Valid formats:
    -- +51xxxxxxxxx (international format)
    -- 51xxxxxxxxx (country code without +)
    -- xxxxxxxxx (national format, 9 digits for mobile, 8 for landline)
    RETURN phone_value ~ '^(\+51|51|)[0-9]{8,9}$';
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Create trigger to validate phone numbers on employees
CREATE OR REPLACE FUNCTION validate_entity_phone()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.phone IS NOT NULL AND NOT validate_peruvian_phone(NEW.phone) THEN
        RAISE EXCEPTION 'Invalid Peruvian phone format: %', NEW.phone;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER employee_phone_validation_trigger
    BEFORE INSERT OR UPDATE OF phone ON employees
    FOR EACH ROW EXECUTE FUNCTION validate_entity_phone();

-- Add comprehensive constraints validation
CREATE OR REPLACE FUNCTION validate_business_rules()
RETURNS TRIGGER AS $$
BEGIN
    -- Validate that CCI account format is correct (20 digits)
    IF TG_TABLE_NAME = 'employees' AND NEW.bank_account_cci IS NOT NULL THEN
        IF LENGTH(NEW.bank_account_cci) != 20 OR NEW.bank_account_cci !~ '^[0-9]+$' THEN
            RAISE EXCEPTION 'CCI account must be exactly 20 digits';
        END IF;
    END IF;
    
    -- Validate that family allowance logic is consistent
    IF TG_TABLE_NAME = 'employees' THEN
        IF NEW.has_family_allowance = true AND NEW.family_allowance_children = 0 THEN
            RAISE EXCEPTION 'Employees with family allowance must have at least 1 child';
        END IF;
        
        IF NEW.has_family_allowance = false AND NEW.family_allowance_children > 0 THEN
            RAISE EXCEPTION 'Employees without family allowance cannot have children count > 0';
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER employee_business_rules_trigger
    BEFORE INSERT OR UPDATE ON employees
    FOR EACH ROW EXECUTE FUNCTION validate_business_rules();

-- Add comments for documentation
COMMENT ON COLUMN labor_regimes.essalud_rate IS 'EsSalud contribution rate (typically 9%)';
COMMENT ON COLUMN labor_regimes.senati_rate IS 'SENATI contribution rate (0.75% for applicable regimes)';
COMMENT ON COLUMN labor_regimes.sencico_rate IS 'SENCICO contribution rate (0.20% for construction)';
COMMENT ON TRIGGER employee_set_created_by_trigger ON employees IS 'Automatically sets created_by field to current user on insert';
COMMENT ON FUNCTION validate_peruvian_ruc IS 'Validates Peruvian RUC format and structure';
COMMENT ON FUNCTION validate_peruvian_phone IS 'Validates Peruvian phone number formats';

-- Add comments for documentation
COMMENT ON TABLE employees IS 'Employee records following T-Registro structure for SUNAT compliance';
COMMENT ON TABLE labor_regimes IS 'Peruvian labor regimes with specific benefit calculations';
COMMENT ON TABLE employee_labor_history IS 'Historical tracking of employee labor regime changes';
COMMENT ON TABLE sunat_document_types IS 'SUNAT Tabla 3: Document types for employee identification';
COMMENT ON TABLE pension_systems IS 'SUNAT Tabla 4: Pension system types (ONP, AFP)';
COMMENT ON TABLE health_systems IS 'SUNAT Tabla 5: Health system types (ESSALUD, SIS, EPS)';

COMMENT ON COLUMN employees.document_number IS 'Employee identification document number';
COMMENT ON COLUMN employees.labor_regime_id IS 'Current labor regime (General, REMYPE, Mining, etc.)';
COMMENT ON COLUMN employees.basic_salary IS 'Monthly basic salary in soles';
COMMENT ON COLUMN employees.has_family_allowance IS 'Eligible for family allowance (10% RMV)';
COMMENT ON COLUMN employees.family_allowance_children IS 'Number of children for family allowance calculation';
COMMENT ON COLUMN labor_regimes.minimum_wage_multiplier IS 'Multiplier for minimum wage (1.25 for mining)';
COMMENT ON COLUMN labor_regimes.is_remype IS 'Whether this regime is part of REMYPE system';
COMMENT ON COLUMN labor_regimes.remype_max_uit IS 'Maximum UIT for this REMYPE category';

-- ==========================================
-- EMPLOYEE VALIDATION FUNCTIONS
-- ==========================================

-- Add comprehensive constraints validation
CREATE OR REPLACE FUNCTION validate_business_rules()
RETURNS TRIGGER AS $$
BEGIN
    -- Validate that CCI account format is correct (20 digits)
    IF TG_TABLE_NAME = 'employees' AND NEW.bank_account_cci IS NOT NULL THEN
        IF LENGTH(NEW.bank_account_cci) != 20 OR NEW.bank_account_cci !~ '^[0-9]+$' THEN
            RAISE EXCEPTION 'CCI account must be exactly 20 digits';
        END IF;
    END IF;
    
    -- Validate that family allowance logic is consistent
    IF TG_TABLE_NAME = 'employees' THEN
        IF NEW.has_family_allowance = true AND NEW.family_allowance_children = 0 THEN
            RAISE EXCEPTION 'Employees with family allowance must have at least 1 child';
        END IF;
        
        IF NEW.has_family_allowance = false AND NEW.family_allowance_children > 0 THEN
            RAISE EXCEPTION 'Employees without family allowance cannot have children count > 0';
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

