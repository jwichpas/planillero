-- Create SUNAT compliance tables and data for Sistema de Planillas Peru
-- Migration: 20250108000001_create_sunat_compliance_tables.sql (renamed from 20250108000000)
-- Task: 11.8 Create SUNAT compliance tables and data
-- Requirements: 11
-- References: docs/t-registro-estructura.md, docs/sunat-tabla22-conceptos.md

-- Note: sunat_document_types table already exists in migration 20250102000000_create_employee_and_labor_regime_tables.sql
-- Skipping creation to avoid duplication

-- Create SUNAT labor regimes table (Tabla 33) - Catalog table for SUNAT compliance
-- Note: This is separate from the main labor_regimes table and used for T-Registro mapping
CREATE TABLE IF NOT EXISTS sunat_labor_regime_catalog (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    description VARCHAR(200) NOT NULL,
    abbreviated_description VARCHAR(50),
    sector VARCHAR(50), -- 'PRIVATE', 'PUBLIC', 'SPECIAL'
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create SUNAT worker types table (Tabla 1)
CREATE TABLE IF NOT EXISTS sunat_worker_types (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    description VARCHAR(100) NOT NULL,
    category VARCHAR(50), -- 'EMPLOYEE', 'CONTRACTOR', 'TRAINEE', 'PUBLIC'
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create SUNAT contract types table (Tabla 2)
CREATE TABLE IF NOT EXISTS sunat_contract_types (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    description VARCHAR(100) NOT NULL,
    duration_type VARCHAR(20), -- 'INDEFINITE', 'FIXED_TERM', 'TRAINING'
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create SUNAT pension systems table (Tabla 4)
CREATE TABLE IF NOT EXISTS sunat_pension_systems (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    description VARCHAR(100) NOT NULL,
    system_type VARCHAR(20), -- 'ONP', 'AFP', 'NONE'
    contribution_rate DECIMAL(5,2), -- Standard contribution rate
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create SUNAT health systems table (Tabla 5)
CREATE TABLE IF NOT EXISTS sunat_health_systems (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    description VARCHAR(100) NOT NULL,
    system_type VARCHAR(20), -- 'ESSALUD', 'SIS', 'EPS', 'NONE'
    contribution_rate DECIMAL(5,2), -- Standard contribution rate
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create SUNAT education levels table (Tabla 9)
CREATE TABLE IF NOT EXISTS sunat_education_levels (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    description VARCHAR(100) NOT NULL,
    level_category VARCHAR(30), -- 'PRIMARY', 'SECONDARY', 'TECHNICAL', 'UNIVERSITY', 'POSTGRADUATE'
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create SUNAT work zones table (Tabla 11)
CREATE TABLE IF NOT EXISTS sunat_work_zones (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    description VARCHAR(50) NOT NULL,
    zone_type VARCHAR(20), -- 'COAST', 'HIGHLANDS', 'JUNGLE'
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create SUNAT workday types table (Tabla 12)
CREATE TABLE IF NOT EXISTS sunat_workday_types (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    description VARCHAR(50) NOT NULL,
    hours_type VARCHAR(20), -- 'FULL_TIME', 'PART_TIME'
    standard_hours INTEGER, -- Standard weekly hours
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create SUNAT payroll periodicity table (Tabla 13)
CREATE TABLE IF NOT EXISTS sunat_payroll_periodicity (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(1) NOT NULL UNIQUE,
    description VARCHAR(50) NOT NULL,
    periods_per_year INTEGER, -- How many periods per year
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create SUNAT payment types table (Tabla 14)
CREATE TABLE IF NOT EXISTS sunat_payment_types (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(1) NOT NULL UNIQUE,
    description VARCHAR(50) NOT NULL,
    requires_bank_account BOOLEAN DEFAULT false,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create SUNAT employee status table (Tabla 15)
CREATE TABLE IF NOT EXISTS sunat_employee_status (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    description VARCHAR(50) NOT NULL,
    status_type VARCHAR(20), -- 'ACTIVE', 'TERMINATED', 'SUSPENDED'
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create SUNAT training modalities table (Tabla 16)
CREATE TABLE IF NOT EXISTS sunat_training_modalities (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    description VARCHAR(100) NOT NULL,
    modality_type VARCHAR(30), -- 'NONE', 'INTERNSHIP', 'APPRENTICESHIP', 'TRAINING'
    requires_agreement_ruc BOOLEAN DEFAULT false,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create SUNAT bank entities table (Tabla 6)
CREATE TABLE IF NOT EXISTS sunat_bank_entities (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(3) NOT NULL UNIQUE,
    description VARCHAR(100) NOT NULL,
    entity_type VARCHAR(20), -- 'BANK', 'SAVINGS_BANK', 'CREDIT_UNION', 'FINANCIAL'
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create SUNAT account types table (Tabla 7)
CREATE TABLE IF NOT EXISTS sunat_account_types (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    description VARCHAR(50) NOT NULL,
    account_category VARCHAR(20), -- 'CHECKING', 'SAVINGS', 'CTS'
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create SUNAT link types table (Tabla 8)
CREATE TABLE IF NOT EXISTS sunat_link_types (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    description VARCHAR(100) NOT NULL,
    link_category VARCHAR(30), -- 'DIRECT', 'OUTSOURCED', 'COOPERATIVE', 'FAMILY'
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create SUNAT countries table (Tabla 26)
CREATE TABLE IF NOT EXISTS sunat_countries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(3) NOT NULL UNIQUE,
    description VARCHAR(100) NOT NULL,
    iso_code VARCHAR(3), -- ISO 3166-1 alpha-3 code
    region VARCHAR(50), -- Geographic region
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create T-Registro export log table
CREATE TABLE IF NOT EXISTS t_registro_exports (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    
    -- Export details
    export_type VARCHAR(20) NOT NULL CHECK (export_type IN ('FULL', 'INCREMENTAL', 'SPECIFIC')),
    file_name VARCHAR(255) NOT NULL,
    file_path TEXT,
    file_size_bytes INTEGER,
    file_hash VARCHAR(64), -- SHA-256 hash
    
    -- Export scope
    period_year INTEGER,
    period_month INTEGER,
    export_date_from DATE,
    export_date_to DATE,
    
    -- Employee selection
    total_employees INTEGER DEFAULT 0,
    exported_employees INTEGER DEFAULT 0,
    employee_ids UUID[], -- Array of exported employee IDs
    
    -- Export status
    status VARCHAR(20) DEFAULT 'GENERATING' CHECK (status IN ('GENERATING', 'COMPLETED', 'FAILED', 'CANCELLED')),
    
    -- Generation details
    generated_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    generated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    completed_at TIMESTAMP WITH TIME ZONE,
    generation_duration_ms INTEGER,
    
    -- Validation results
    validation_errors JSONB DEFAULT '[]',
    validation_warnings JSONB DEFAULT '[]',
    
    -- Export configuration
    export_settings JSONB DEFAULT '{}',
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CHECK (file_size_bytes >= 0),
    CHECK (generation_duration_ms >= 0),
    CHECK (total_employees >= 0),
    CHECK (exported_employees >= 0),
    CHECK (exported_employees <= total_employees)
);

-- Create PLAME export log table
CREATE TABLE IF NOT EXISTS plame_exports (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    
    -- Export details
    export_type VARCHAR(20) NOT NULL CHECK (export_type IN ('PAYROLL', 'WORKING_DAYS', 'BOTH')),
    period_year INTEGER NOT NULL,
    period_month INTEGER NOT NULL,
    
    -- File information
    payroll_file_name VARCHAR(255), -- .rem file
    working_days_file_name VARCHAR(255), -- .jor file
    payroll_file_path TEXT,
    working_days_file_path TEXT,
    payroll_file_size INTEGER,
    working_days_file_size INTEGER,
    
    -- Export statistics
    total_employees INTEGER DEFAULT 0,
    exported_employees INTEGER DEFAULT 0,
    total_payroll_records INTEGER DEFAULT 0,
    total_working_day_records INTEGER DEFAULT 0,
    
    -- Export status
    status VARCHAR(20) DEFAULT 'GENERATING' CHECK (status IN ('GENERATING', 'COMPLETED', 'FAILED', 'CANCELLED')),
    
    -- Generation details
    generated_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    generated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    completed_at TIMESTAMP WITH TIME ZONE,
    generation_duration_ms INTEGER,
    
    -- Validation results
    validation_errors JSONB DEFAULT '[]',
    validation_warnings JSONB DEFAULT '[]',
    
    -- Export data
    export_summary JSONB DEFAULT '{}',
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CHECK (period_year >= 2000 AND period_year <= 2100),
    CHECK (period_month >= 1 AND period_month <= 12),
    CHECK (payroll_file_size >= 0),
    CHECK (working_days_file_size >= 0),
    CHECK (generation_duration_ms >= 0),
    CHECK (total_employees >= 0),
    CHECK (exported_employees >= 0)
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_sunat_document_types_code ON sunat_document_types(code);
CREATE INDEX IF NOT EXISTS idx_sunat_document_types_active ON sunat_document_types(is_active);

CREATE INDEX IF NOT EXISTS idx_sunat_labor_regime_catalog_code ON sunat_labor_regime_catalog(code);
CREATE INDEX IF NOT EXISTS idx_sunat_labor_regime_catalog_sector ON sunat_labor_regime_catalog(sector);
CREATE INDEX IF NOT EXISTS idx_sunat_labor_regime_catalog_active ON sunat_labor_regime_catalog(is_active);

CREATE INDEX IF NOT EXISTS idx_sunat_worker_types_code ON sunat_worker_types(code);
CREATE INDEX IF NOT EXISTS idx_sunat_worker_types_category ON sunat_worker_types(category);
CREATE INDEX IF NOT EXISTS idx_sunat_worker_types_active ON sunat_worker_types(is_active);

CREATE INDEX IF NOT EXISTS idx_sunat_contract_types_code ON sunat_contract_types(code);
CREATE INDEX IF NOT EXISTS idx_sunat_contract_types_duration ON sunat_contract_types(duration_type);
CREATE INDEX IF NOT EXISTS idx_sunat_contract_types_active ON sunat_contract_types(is_active);

CREATE INDEX IF NOT EXISTS idx_sunat_pension_systems_code ON sunat_pension_systems(code);
CREATE INDEX IF NOT EXISTS idx_sunat_pension_systems_type ON sunat_pension_systems(system_type);
CREATE INDEX IF NOT EXISTS idx_sunat_pension_systems_active ON sunat_pension_systems(is_active);

CREATE INDEX IF NOT EXISTS idx_sunat_health_systems_code ON sunat_health_systems(code);
CREATE INDEX IF NOT EXISTS idx_sunat_health_systems_type ON sunat_health_systems(system_type);
CREATE INDEX IF NOT EXISTS idx_sunat_health_systems_active ON sunat_health_systems(is_active);

CREATE INDEX IF NOT EXISTS idx_sunat_education_levels_code ON sunat_education_levels(code);
CREATE INDEX IF NOT EXISTS idx_sunat_education_levels_category ON sunat_education_levels(level_category);
CREATE INDEX IF NOT EXISTS idx_sunat_education_levels_active ON sunat_education_levels(is_active);

CREATE INDEX IF NOT EXISTS idx_sunat_countries_code ON sunat_countries(code);
CREATE INDEX IF NOT EXISTS idx_sunat_countries_iso ON sunat_countries(iso_code);
CREATE INDEX IF NOT EXISTS idx_sunat_countries_active ON sunat_countries(is_active);

CREATE INDEX IF NOT EXISTS idx_t_registro_exports_company_id ON t_registro_exports(company_id);
CREATE INDEX IF NOT EXISTS idx_t_registro_exports_status ON t_registro_exports(status);
CREATE INDEX IF NOT EXISTS idx_t_registro_exports_generated_at ON t_registro_exports(generated_at);
CREATE INDEX IF NOT EXISTS idx_t_registro_exports_period ON t_registro_exports(period_year, period_month);

CREATE INDEX IF NOT EXISTS idx_plame_exports_company_id ON plame_exports(company_id);
CREATE INDEX IF NOT EXISTS idx_plame_exports_status ON plame_exports(status);
CREATE INDEX IF NOT EXISTS idx_plame_exports_period ON plame_exports(period_year, period_month);
CREATE INDEX IF NOT EXISTS idx_plame_exports_generated_at ON plame_exports(generated_at);

-- Enable Row Level Security (RLS)
ALTER TABLE sunat_document_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_labor_regime_catalog ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_worker_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_contract_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_pension_systems ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_health_systems ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_education_levels ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_work_zones ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_workday_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_payroll_periodicity ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_payment_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_employee_status ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_training_modalities ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_bank_entities ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_account_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_link_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE sunat_countries ENABLE ROW LEVEL SECURITY;
ALTER TABLE t_registro_exports ENABLE ROW LEVEL SECURITY;
ALTER TABLE plame_exports ENABLE ROW LEVEL SECURITY;

-- RLS Policies for SUNAT catalog tables (read-only for authenticated users)
CREATE POLICY "Authenticated users can view SUNAT document types" ON sunat_document_types
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Only system admins can manage SUNAT document types" ON sunat_document_types
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM company_users 
            WHERE user_id = auth.uid() AND role = 'OWNER'
        )
    );

CREATE POLICY "Authenticated users can view SUNAT labor regimes" ON sunat_labor_regime_catalog
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Only system admins can manage SUNAT labor regimes" ON sunat_labor_regime_catalog
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM company_users 
            WHERE user_id = auth.uid() AND role = 'OWNER'
        )
    );

-- Apply similar policies to all SUNAT catalog tables
CREATE POLICY "Authenticated users can view SUNAT worker types" ON sunat_worker_types
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view SUNAT contract types" ON sunat_contract_types
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view SUNAT pension systems" ON sunat_pension_systems
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view SUNAT health systems" ON sunat_health_systems
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view SUNAT education levels" ON sunat_education_levels
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view SUNAT work zones" ON sunat_work_zones
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view SUNAT workday types" ON sunat_workday_types
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view SUNAT payroll periodicity" ON sunat_payroll_periodicity
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view SUNAT payment types" ON sunat_payment_types
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view SUNAT employee status" ON sunat_employee_status
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view SUNAT training modalities" ON sunat_training_modalities
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view SUNAT bank entities" ON sunat_bank_entities
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view SUNAT account types" ON sunat_account_types
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view SUNAT link types" ON sunat_link_types
    FOR SELECT USING (auth.uid() IS NOT NULL);

CREATE POLICY "Authenticated users can view SUNAT countries" ON sunat_countries
    FOR SELECT USING (auth.uid() IS NOT NULL);

-- RLS Policies for export tables
CREATE POLICY "Users can view T-Registro exports for their companies" ON t_registro_exports
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "HR and admins can manage T-Registro exports" ON t_registro_exports
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

CREATE POLICY "Users can view PLAME exports for their companies" ON plame_exports
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "HR and admins can manage PLAME exports" ON plame_exports
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

-- Create triggers for updated_at columns
CREATE TRIGGER update_sunat_document_types_updated_at 
    BEFORE UPDATE ON sunat_document_types 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_labor_regime_catalog_updated_at 
    BEFORE UPDATE ON sunat_labor_regime_catalog 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_worker_types_updated_at 
    BEFORE UPDATE ON sunat_worker_types 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_contract_types_updated_at 
    BEFORE UPDATE ON sunat_contract_types 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_pension_systems_updated_at 
    BEFORE UPDATE ON sunat_pension_systems 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_health_systems_updated_at 
    BEFORE UPDATE ON sunat_health_systems 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_education_levels_updated_at 
    BEFORE UPDATE ON sunat_education_levels 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_work_zones_updated_at 
    BEFORE UPDATE ON sunat_work_zones 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_workday_types_updated_at 
    BEFORE UPDATE ON sunat_workday_types 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_payroll_periodicity_updated_at 
    BEFORE UPDATE ON sunat_payroll_periodicity 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_payment_types_updated_at 
    BEFORE UPDATE ON sunat_payment_types 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_employee_status_updated_at 
    BEFORE UPDATE ON sunat_employee_status 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_training_modalities_updated_at 
    BEFORE UPDATE ON sunat_training_modalities 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_bank_entities_updated_at 
    BEFORE UPDATE ON sunat_bank_entities 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_account_types_updated_at 
    BEFORE UPDATE ON sunat_account_types 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_link_types_updated_at 
    BEFORE UPDATE ON sunat_link_types 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_sunat_countries_updated_at 
    BEFORE UPDATE ON sunat_countries 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_t_registro_exports_updated_at 
    BEFORE UPDATE ON t_registro_exports 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_plame_exports_updated_at 
    BEFORE UPDATE ON plame_exports 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Add requires_country column to sunat_document_types if it doesn't exist
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'sunat_document_types' 
                   AND column_name = 'requires_country') THEN
        ALTER TABLE sunat_document_types ADD COLUMN requires_country BOOLEAN DEFAULT false;
    END IF;
END $$;

-- Insert SUNAT document types (Tabla 3)
INSERT INTO sunat_document_types (code, description, abbreviated_description, requires_country) VALUES
('01', 'Documento Nacional de Identidad (DNI)', 'DNI', false),
('04', 'Carné de Extranjería', 'CE', false),
('07', 'Pasaporte', 'Pasaporte', true),
('09', 'Carné de Solicitante de Refugio', 'CSR', false),
('23', 'Permiso Temporal de Permanencia (PTP)', 'PTP', false),
('24', 'Documento de identidad extranjero', 'DIE', true)
ON CONFLICT (code) DO NOTHING;

-- Insert SUNAT labor regimes (Tabla 33)
INSERT INTO sunat_labor_regime_catalog (code, description, abbreviated_description, sector) VALUES
('01', 'Privado General - Decreto Legislativo N.° 728', 'D LEG N.° 728', 'PRIVATE'),
('16', 'Microempresa D. LEG. 1086', 'MICROEMPRESA', 'PRIVATE'),
('17', 'Pequeña Empresa D. LEG. 1086', 'PEQUEÑA EMPRESA', 'PRIVATE'),
('18', 'Agrario Ley 27360', 'AGRARIO', 'PRIVATE'),
('19', 'Exportación No Tradicional D. LEY 22342', 'EXPORTACION NO TRADICIONAL', 'PRIVATE'),
('20', 'Mineros', 'MINEROS', 'PRIVATE'),
('21', 'Construcción Civil', 'CONSTRUCCION CIVIL', 'PRIVATE'),
('22', 'Pesquero D. LEY 1084', 'PESQUERO', 'PRIVATE'),
('23', 'Régimen Especial de Contratación Administrativa de Servicios (CAS)', 'CAS', 'PUBLIC'),
('24', 'Régimen Laboral del Decreto Legislativo N° 276', 'D.L. 276', 'PUBLIC'),
('25', 'Régimen de la Actividad Privada del Decreto Legislativo N° 728', 'D.L. 728 PUBLICO', 'PUBLIC')
ON CONFLICT (code) DO NOTHING;

-- Insert SUNAT worker types (Tabla 1)
INSERT INTO sunat_worker_types (code, description, category) VALUES
('01', 'Trabajador del régimen privado', 'EMPLOYEE'),
('02', 'Trabajador del régimen público', 'EMPLOYEE'),
('03', 'Personal en formación', 'TRAINEE'),
('04', 'Prestador de servicios (4ta categoría)', 'CONTRACTOR'),
('05', 'Trabajador de construcción civil', 'EMPLOYEE'),
('06', 'Trabajador del hogar', 'EMPLOYEE'),
('07', 'Trabajador pesquero', 'EMPLOYEE'),
('08', 'Trabajador agrario', 'EMPLOYEE'),
('09', 'Trabajador minero', 'EMPLOYEE'),
('10', 'Trabajador portuario', 'EMPLOYEE')
ON CONFLICT (code) DO NOTHING;

-- Insert SUNAT contract types (Tabla 2)
INSERT INTO sunat_contract_types (code, description, duration_type) VALUES
('01', 'Indefinido', 'INDEFINITE'),
('02', 'Obra o servicio determinado', 'FIXED_TERM'),
('03', 'Prácticas pre o post laborales', 'TRAINING'),
('04', 'Capacitación laboral', 'TRAINING'),
('05', 'Contrato de trabajo a tiempo parcial', 'INDEFINITE'),
('06', 'Contrato de trabajo intermitente', 'INDEFINITE'),
('07', 'Contrato de trabajo de temporada', 'FIXED_TERM'),
('08', 'Contrato de trabajo por inicio o incremento de actividad', 'FIXED_TERM'),
('09', 'Contrato de trabajo por necesidades del mercado', 'FIXED_TERM'),
('10', 'Contrato de trabajo de reconversión empresarial', 'FIXED_TERM')
ON CONFLICT (code) DO NOTHING;

-- Insert SUNAT pension systems (Tabla 4)
INSERT INTO sunat_pension_systems (code, description, system_type, contribution_rate) VALUES
('01', 'ONP (Sistema Nacional de Pensiones)', 'ONP', 13.00),
('02', 'AFP (Administradora de Fondos de Pensiones)', 'AFP', 10.00),
('03', 'No afiliado', 'NONE', 0.00)
ON CONFLICT (code) DO NOTHING;

-- Insert SUNAT health systems (Tabla 5)
INSERT INTO sunat_health_systems (code, description, system_type, contribution_rate) VALUES
('01', 'ESSALUD', 'ESSALUD', 9.00),
('02', 'SIS (Seguro Integral de Salud)', 'SIS', 0.00),
('03', 'EPS Pago Directo', 'EPS', 6.75),
('04', 'EPS + ESSALUD', 'EPS', 9.00),
('05', 'No asegurado', 'NONE', 0.00)
ON CONFLICT (code) DO NOTHING;

-- Insert SUNAT education levels (Tabla 9)
INSERT INTO sunat_education_levels (code, description, level_category) VALUES
('01', 'Sin nivel', 'NONE'),
('02', 'Educación inicial', 'PRIMARY'),
('03', 'Primaria incompleta', 'PRIMARY'),
('04', 'Primaria completa', 'PRIMARY'),
('05', 'Secundaria incompleta', 'SECONDARY'),
('06', 'Secundaria completa', 'SECONDARY'),
('07', 'Superior no universitaria incompleta', 'TECHNICAL'),
('08', 'Superior no universitaria completa', 'TECHNICAL'),
('09', 'Superior universitaria incompleta', 'UNIVERSITY'),
('10', 'Superior universitaria completa', 'UNIVERSITY'),
('11', 'Grado de maestría', 'POSTGRADUATE'),
('12', 'Grado de doctor', 'POSTGRADUATE')
ON CONFLICT (code) DO NOTHING;

-- Insert SUNAT work zones (Tabla 11)
INSERT INTO sunat_work_zones (code, description, zone_type) VALUES
('01', 'Costa', 'COAST'),
('02', 'Sierra', 'HIGHLANDS'),
('03', 'Selva', 'JUNGLE')
ON CONFLICT (code) DO NOTHING;

-- Insert SUNAT workday types (Tabla 12)
INSERT INTO sunat_workday_types (code, description, hours_type, standard_hours) VALUES
('01', 'Jornada completa', 'FULL_TIME', 48),
('02', 'Jornada parcial', 'PART_TIME', 24)
ON CONFLICT (code) DO NOTHING;

-- Insert SUNAT payroll periodicity (Tabla 13)
INSERT INTO sunat_payroll_periodicity (code, description, periods_per_year) VALUES
('1', 'Mensual', 12),
('2', 'Quincenal', 24),
('3', 'Semanal', 52),
('4', 'Diaria', 365)
ON CONFLICT (code) DO NOTHING;

-- Insert SUNAT payment types (Tabla 14)
INSERT INTO sunat_payment_types (code, description, requires_bank_account) VALUES
('1', 'Efectivo', false),
('2', 'Depósito en cuenta', true)
ON CONFLICT (code) DO NOTHING;

-- Insert SUNAT employee status (Tabla 15)
INSERT INTO sunat_employee_status (code, description, status_type) VALUES
('01', 'Activo', 'ACTIVE'),
('02', 'Cesado', 'TERMINATED'),
('03', 'Suspendido', 'SUSPENDED')
ON CONFLICT (code) DO NOTHING;

-- Insert SUNAT training modalities (Tabla 16)
INSERT INTO sunat_training_modalities (code, description, modality_type, requires_agreement_ruc) VALUES
('00', 'No aplica', 'NONE', false),
('01', 'Prácticas pre profesionales', 'INTERNSHIP', true),
('02', 'Prácticas profesionales', 'INTERNSHIP', true),
('03', 'Capacitación laboral juvenil', 'TRAINING', true),
('04', 'Pasantía', 'INTERNSHIP', true),
('05', 'Reinserción laboral', 'TRAINING', true),
('06', 'Actualización para la reinserción laboral', 'TRAINING', true)
ON CONFLICT (code) DO NOTHING;

-- Insert SUNAT bank entities (Tabla 6) - Main banks in Peru
INSERT INTO sunat_bank_entities (code, description, entity_type) VALUES
('001', 'Banco Central de Reserva del Perú', 'BANK'),
('002', 'Banco de Crédito del Perú', 'BANK'),
('003', 'Banco Internacional del Perú - Interbank', 'BANK'),
('009', 'Banco Scotiabank Perú S.A.A.', 'BANK'),
('011', 'Banco de la Nación', 'BANK'),
('018', 'Banco de Comercio', 'BANK'),
('022', 'Banco Santander Perú S.A.', 'BANK'),
('025', 'Banco ICBC', 'BANK'),
('035', 'Banco Falabella Perú S.A.', 'BANK'),
('038', 'Banco Ripley Perú S.A.', 'BANK'),
('043', 'Banco GNB Perú S.A.', 'BANK'),
('049', 'Banco Pichincha', 'BANK'),
('055', 'Banco Azteca Perú S.A.', 'BANK'),
('056', 'Banco Cencosud S.A.', 'BANK'),
('059', 'Banco Alfin S.A.', 'BANK'),
('801', 'Caja Municipal de Ahorro y Crédito de Sullana', 'SAVINGS_BANK'),
('802', 'Caja Municipal de Ahorro y Crédito de Piura S.A.C.', 'SAVINGS_BANK'),
('803', 'Caja Municipal de Ahorro y Crédito de Maynas S.A.', 'SAVINGS_BANK'),
('804', 'Caja Municipal de Ahorro y Crédito de Cusco S.A.', 'SAVINGS_BANK'),
('805', 'Caja Municipal de Ahorro y Crédito de Trujillo S.A.', 'SAVINGS_BANK'),
('806', 'Caja Municipal de Ahorro y Crédito de Huancayo S.A.', 'SAVINGS_BANK'),
('807', 'Caja Municipal de Ahorro y Crédito del Santa S.A.', 'SAVINGS_BANK'),
('808', 'Caja Municipal de Ahorro y Crédito de Arequipa S.A.', 'SAVINGS_BANK'),
('809', 'Caja Municipal de Ahorro y Crédito de Ica S.A.', 'SAVINGS_BANK'),
('810', 'Caja Municipal de Ahorro y Crédito de Tacna S.A.', 'SAVINGS_BANK')
ON CONFLICT (code) DO NOTHING;

-- Insert SUNAT account types (Tabla 7)
INSERT INTO sunat_account_types (code, description, account_category) VALUES
('01', 'Cuenta corriente', 'CHECKING'),
('02', 'Cuenta de ahorros', 'SAVINGS'),
('03', 'Cuenta CTS', 'CTS')
ON CONFLICT (code) DO NOTHING;

-- Insert SUNAT link types (Tabla 8)
INSERT INTO sunat_link_types (code, description, link_category) VALUES
('01', 'Vínculo directo', 'DIRECT'),
('02', 'Tercerización', 'OUTSOURCED'),
('03', 'Cooperativa de trabajadores', 'COOPERATIVE'),
('04', 'Empresa de servicios especiales', 'OUTSOURCED'),
('05', 'Entidad empleadora de trabajadores de construcción civil', 'DIRECT'),
('06', 'Asociación', 'COOPERATIVE'),
('07', 'Consorcio', 'COOPERATIVE'),
('08', 'Convenio de prácticas', 'DIRECT'),
('09', 'Otros', 'DIRECT')
ON CONFLICT (code) DO NOTHING;

-- Insert SUNAT countries (Tabla 26) - Main countries
INSERT INTO sunat_countries (code, description, iso_code, region) VALUES
('001', 'Afganistán', 'AFG', 'Asia'),
('002', 'Albania', 'ALB', 'Europa'),
('003', 'Alemania', 'DEU', 'Europa'),
('004', 'Andorra', 'AND', 'Europa'),
('005', 'Angola', 'AGO', 'África'),
('032', 'Argentina', 'ARG', 'América del Sur'),
('036', 'Australia', 'AUS', 'Oceanía'),
('040', 'Austria', 'AUT', 'Europa'),
('044', 'Bahamas', 'BHS', 'América del Norte'),
('048', 'Bahrein', 'BHR', 'Asia'),
('050', 'Bangladesh', 'BGD', 'Asia'),
('052', 'Barbados', 'BRB', 'América del Norte'),
('056', 'Bélgica', 'BEL', 'Europa'),
('068', 'Bolivia', 'BOL', 'América del Sur'),
('076', 'Brasil', 'BRA', 'América del Sur'),
('124', 'Canadá', 'CAN', 'América del Norte'),
('152', 'Chile', 'CHL', 'América del Sur'),
('156', 'China', 'CHN', 'Asia'),
('170', 'Colombia', 'COL', 'América del Sur'),
('188', 'Costa Rica', 'CRI', 'América del Norte'),
('191', 'Croacia', 'HRV', 'Europa'),
('192', 'Cuba', 'CUB', 'América del Norte'),
('208', 'Dinamarca', 'DNK', 'Europa'),
('218', 'Ecuador', 'ECU', 'América del Sur'),
('222', 'El Salvador', 'SLV', 'América del Norte'),
('724', 'España', 'ESP', 'Europa'),
('840', 'Estados Unidos', 'USA', 'América del Norte'),
('246', 'Finlandia', 'FIN', 'Europa'),
('250', 'Francia', 'FRA', 'Europa'),
('276', 'Alemania', 'DEU', 'Europa'),
('300', 'Grecia', 'GRC', 'Europa'),
('320', 'Guatemala', 'GTM', 'América del Norte'),
('340', 'Honduras', 'HND', 'América del Norte'),
('356', 'India', 'IND', 'Asia'),
('360', 'Indonesia', 'IDN', 'Asia'),
('372', 'Irlanda', 'IRL', 'Europa'),
('380', 'Italia', 'ITA', 'Europa'),
('392', 'Japón', 'JPN', 'Asia'),
('484', 'México', 'MEX', 'América del Norte'),
('528', 'Países Bajos', 'NLD', 'Europa'),
('578', 'Noruega', 'NOR', 'Europa'),
('591', 'Panamá', 'PAN', 'América del Norte'),
('600', 'Paraguay', 'PRY', 'América del Sur'),
('604', 'Perú', 'PER', 'América del Sur'),
('616', 'Polonia', 'POL', 'Europa'),
('620', 'Portugal', 'PRT', 'Europa'),
('826', 'Reino Unido', 'GBR', 'Europa'),
('643', 'Rusia', 'RUS', 'Europa'),
('752', 'Suecia', 'SWE', 'Europa'),
('756', 'Suiza', 'CHE', 'Europa'),
('858', 'Uruguay', 'URY', 'América del Sur'),
('862', 'Venezuela', 'VEN', 'América del Sur')
ON CONFLICT (code) DO NOTHING;

-- Create function to validate T-Registro data
CREATE OR REPLACE FUNCTION validate_t_registro_employee(
    p_employee_id UUID,
    p_company_id UUID
)
RETURNS TABLE (
    is_valid BOOLEAN,
    validation_errors TEXT[],
    validation_warnings TEXT[]
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    emp_record RECORD;
    errors TEXT[] := '{}';
    warnings TEXT[] := '{}';
    is_valid_result BOOLEAN := true;
BEGIN
    -- Get employee data
    SELECT 
        e.*,
        dt.code as document_type_code,
        dt.requires_country,
        lr.code as labor_regime_code,
        wt.code as worker_type_code,
        ct.code as contract_type_code,
        ps.code as pension_system_code,
        hs.code as health_system_code,
        c.code as country_code
    INTO emp_record
    FROM employees e
    LEFT JOIN sunat_document_types dt ON e.document_type_id = dt.id
    LEFT JOIN labor_regimes lr ON e.labor_regime_id = lr.id
    LEFT JOIN sunat_worker_types wt ON e.worker_type = wt.code
    LEFT JOIN sunat_contract_types ct ON e.contract_type = ct.code
    LEFT JOIN sunat_pension_systems ps ON e.pension_system_id = ps.id
    LEFT JOIN sunat_health_systems hs ON e.health_system_id = hs.id
    LEFT JOIN countries c ON e.country_id = c.id
    WHERE e.id = p_employee_id AND e.company_id = p_company_id;
    
    IF NOT FOUND THEN
        errors := array_append(errors, 'Employee not found');
        is_valid_result := false;
    ELSE
        -- Validate required fields
        IF emp_record.document_number IS NULL OR emp_record.document_number = '' THEN
            errors := array_append(errors, 'Document number is required');
            is_valid_result := false;
        END IF;
        
        IF emp_record.document_type_code IS NULL THEN
            errors := array_append(errors, 'Document type is required');
            is_valid_result := false;
        END IF;
        
        -- Validate country code for passports and foreign documents
        IF emp_record.requires_country AND (emp_record.country_code IS NULL OR emp_record.country_code = '') THEN
            errors := array_append(errors, 'Country code is required for this document type');
            is_valid_result := false;
        END IF;
        
        -- Validate labor regime
        IF emp_record.labor_regime_code IS NULL THEN
            errors := array_append(errors, 'Labor regime is required');
            is_valid_result := false;
        END IF;
        
        -- Validate basic salary
        IF emp_record.basic_salary IS NULL OR emp_record.basic_salary <= 0 THEN
            errors := array_append(errors, 'Basic salary must be greater than 0');
            is_valid_result := false;
        END IF;
        
        -- Validate hire date
        IF emp_record.hire_date IS NULL THEN
            errors := array_append(errors, 'Hire date is required');
            is_valid_result := false;
        END IF;
        
        -- Validate weekly hours
        IF emp_record.weekly_hours IS NOT NULL AND emp_record.weekly_hours > 48 THEN
            errors := array_append(errors, 'Weekly hours cannot exceed 48');
            is_valid_result := false;
        END IF;
        
        -- Validate bank account if payment type is deposit
        IF emp_record.payment_type = '2' AND (emp_record.bank_account_cci IS NULL OR emp_record.bank_account_cci = '') THEN
            errors := array_append(errors, 'Bank account CCI is required for deposit payment type');
            is_valid_result := false;
        END IF;
        
        -- Add warnings for incomplete data
        IF emp_record.education_level IS NULL THEN
            warnings := array_append(warnings, 'Education level not specified');
        END IF;
        
        IF emp_record.work_zone IS NULL THEN
            warnings := array_append(warnings, 'Work zone not specified');
        END IF;
    END IF;
    
    RETURN QUERY SELECT is_valid_result, errors, warnings;
END;
$$;

-- Create function to generate T-Registro export
CREATE OR REPLACE FUNCTION create_t_registro_export(
    p_company_id UUID,
    p_export_type VARCHAR(20) DEFAULT 'FULL',
    p_employee_ids UUID[] DEFAULT NULL,
    p_period_year INTEGER DEFAULT NULL,
    p_period_month INTEGER DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    export_id UUID;
    company_ruc VARCHAR(11);
    file_name VARCHAR(255);
    total_employees INTEGER := 0;
    exported_employees INTEGER := 0;
BEGIN
    -- Get company RUC
    SELECT ruc INTO company_ruc FROM companies WHERE id = p_company_id;
    
    IF company_ruc IS NULL THEN
        RAISE EXCEPTION 'Company RUC not found';
    END IF;
    
    -- Generate file name
    file_name := 'RP_' || company_ruc || '.tra';
    
    -- Count employees to export
    IF p_employee_ids IS NOT NULL THEN
        total_employees := array_length(p_employee_ids, 1);
    ELSE
        SELECT COUNT(*) INTO total_employees 
        FROM employees 
        WHERE company_id = p_company_id AND is_active = true;
    END IF;
    
    -- Create export record
    INSERT INTO t_registro_exports (
        company_id,
        export_type,
        file_name,
        period_year,
        period_month,
        total_employees,
        employee_ids,
        generated_by,
        export_settings
    ) VALUES (
        p_company_id,
        p_export_type,
        file_name,
        p_period_year,
        p_period_month,
        total_employees,
        COALESCE(p_employee_ids, '{}'),
        auth.uid(),
        jsonb_build_object(
            'export_date', NOW(),
            'include_terminated', false,
            'validate_data', true
        )
    ) RETURNING id INTO export_id;
    
    RETURN export_id;
END;
$$;

-- Create function to generate PLAME export
CREATE OR REPLACE FUNCTION create_plame_export(
    p_company_id UUID,
    p_period_year INTEGER,
    p_period_month INTEGER,
    p_export_type VARCHAR(20) DEFAULT 'BOTH'
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    export_id UUID;
    company_ruc VARCHAR(11);
    payroll_file_name VARCHAR(255);
    working_days_file_name VARCHAR(255);
    total_employees INTEGER := 0;
BEGIN
    -- Get company RUC
    SELECT ruc INTO company_ruc FROM companies WHERE id = p_company_id;
    
    IF company_ruc IS NULL THEN
        RAISE EXCEPTION 'Company RUC not found';
    END IF;
    
    -- Generate file names
    payroll_file_name := company_ruc || lpad(p_period_year::text, 4, '0') || lpad(p_period_month::text, 2, '0') || '000000000.rem';
    working_days_file_name := company_ruc || lpad(p_period_year::text, 4, '0') || lpad(p_period_month::text, 2, '0') || '000000000.jor';
    
    -- Count active employees
    SELECT COUNT(*) INTO total_employees 
    FROM employees 
    WHERE company_id = p_company_id AND is_active = true;
    
    -- Create export record
    INSERT INTO plame_exports (
        company_id,
        export_type,
        period_year,
        period_month,
        payroll_file_name,
        working_days_file_name,
        total_employees,
        generated_by
    ) VALUES (
        p_company_id,
        p_export_type,
        p_period_year,
        p_period_month,
        CASE WHEN p_export_type IN ('PAYROLL', 'BOTH') THEN payroll_file_name END,
        CASE WHEN p_export_type IN ('WORKING_DAYS', 'BOTH') THEN working_days_file_name END,
        total_employees,
        auth.uid()
    ) RETURNING id INTO export_id;
    
    RETURN export_id;
END;
$$;

-- Create function to get SUNAT code by table and description
CREATE OR REPLACE FUNCTION get_sunat_code(
    p_table_name VARCHAR(50),
    p_description TEXT
)
RETURNS VARCHAR(3)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    result_code VARCHAR(3);
BEGIN
    CASE p_table_name
        WHEN 'document_types' THEN
            SELECT code INTO result_code FROM sunat_document_types 
            WHERE LOWER(description) LIKE LOWER('%' || p_description || '%') AND is_active = true
            LIMIT 1;
        WHEN 'labor_regimes' THEN
            SELECT code INTO result_code FROM sunat_labor_regime_catalog 
            WHERE LOWER(description) LIKE LOWER('%' || p_description || '%') AND is_active = true
            LIMIT 1;
        WHEN 'worker_types' THEN
            SELECT code INTO result_code FROM sunat_worker_types 
            WHERE LOWER(description) LIKE LOWER('%' || p_description || '%') AND is_active = true
            LIMIT 1;
        WHEN 'contract_types' THEN
            SELECT code INTO result_code FROM sunat_contract_types 
            WHERE LOWER(description) LIKE LOWER('%' || p_description || '%') AND is_active = true
            LIMIT 1;
        WHEN 'pension_systems' THEN
            SELECT code INTO result_code FROM sunat_pension_systems 
            WHERE LOWER(description) LIKE LOWER('%' || p_description || '%') AND is_active = true
            LIMIT 1;
        WHEN 'health_systems' THEN
            SELECT code INTO result_code FROM sunat_health_systems 
            WHERE LOWER(description) LIKE LOWER('%' || p_description || '%') AND is_active = true
            LIMIT 1;
        ELSE
            result_code := NULL;
    END CASE;
    
    RETURN result_code;
END;
$$;

-- Create function to validate SUNAT export data
CREATE OR REPLACE FUNCTION validate_sunat_export_data(
    p_company_id UUID,
    p_export_type VARCHAR(20)
)
RETURNS TABLE (
    total_employees INTEGER,
    valid_employees INTEGER,
    invalid_employees INTEGER,
    validation_summary JSONB
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    total_count INTEGER := 0;
    valid_count INTEGER := 0;
    invalid_count INTEGER := 0;
    validation_details JSONB := '{}';
    emp_record RECORD;
    validation_result RECORD;
BEGIN
    -- Count total employees
    SELECT COUNT(*) INTO total_count 
    FROM employees 
    WHERE company_id = p_company_id AND is_active = true;
    
    -- Validate each employee
    FOR emp_record IN 
        SELECT id FROM employees 
        WHERE company_id = p_company_id AND is_active = true
    LOOP
        SELECT * INTO validation_result 
        FROM validate_t_registro_employee(emp_record.id, p_company_id);
        
        IF validation_result.is_valid THEN
            valid_count := valid_count + 1;
        ELSE
            invalid_count := invalid_count + 1;
        END IF;
    END LOOP;
    
    -- Build validation summary
    validation_details := jsonb_build_object(
        'validation_date', NOW(),
        'export_type', p_export_type,
        'company_id', p_company_id,
        'total_employees', total_count,
        'valid_employees', valid_count,
        'invalid_employees', invalid_count,
        'validation_percentage', CASE WHEN total_count > 0 THEN (valid_count::DECIMAL / total_count * 100) ELSE 0 END
    );
    
    RETURN QUERY SELECT total_count, valid_count, invalid_count, validation_details;
END;
$$;

-- Grant necessary permissions
GRANT SELECT ON sunat_document_types TO authenticated;
GRANT SELECT ON sunat_labor_regime_catalog TO authenticated;
GRANT SELECT ON sunat_worker_types TO authenticated;
GRANT SELECT ON sunat_contract_types TO authenticated;
GRANT SELECT ON sunat_pension_systems TO authenticated;
GRANT SELECT ON sunat_health_systems TO authenticated;
GRANT SELECT ON sunat_education_levels TO authenticated;
GRANT SELECT ON sunat_work_zones TO authenticated;
GRANT SELECT ON sunat_workday_types TO authenticated;
GRANT SELECT ON sunat_payroll_periodicity TO authenticated;
GRANT SELECT ON sunat_payment_types TO authenticated;
GRANT SELECT ON sunat_employee_status TO authenticated;
GRANT SELECT ON sunat_training_modalities TO authenticated;
GRANT SELECT ON sunat_bank_entities TO authenticated;
GRANT SELECT ON sunat_account_types TO authenticated;
GRANT SELECT ON sunat_link_types TO authenticated;
GRANT SELECT ON sunat_countries TO authenticated;
GRANT SELECT, INSERT, UPDATE ON t_registro_exports TO authenticated;
GRANT SELECT, INSERT, UPDATE ON plame_exports TO authenticated;

-- Grant execute permissions on functions
GRANT EXECUTE ON FUNCTION validate_t_registro_employee(UUID, UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION create_t_registro_export(UUID, VARCHAR(20), UUID[], INTEGER, INTEGER) TO authenticated;
GRANT EXECUTE ON FUNCTION create_plame_export(UUID, INTEGER, INTEGER, VARCHAR(20)) TO authenticated;
GRANT EXECUTE ON FUNCTION get_sunat_code(VARCHAR(50), TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION validate_sunat_export_data(UUID, VARCHAR(20)) TO authenticated;

-- Add comments for documentation
COMMENT ON TABLE sunat_document_types IS 'SUNAT Tabla 3: Tipos de documento de identidad para T-Registro';
COMMENT ON TABLE sunat_labor_regime_catalog IS 'SUNAT Tabla 33: Regímenes laborales para clasificación de trabajadores';
COMMENT ON TABLE sunat_worker_types IS 'SUNAT Tabla 1: Tipos de trabajador según clasificación SUNAT';
COMMENT ON TABLE sunat_contract_types IS 'SUNAT Tabla 2: Tipos de contrato laboral';
COMMENT ON TABLE sunat_pension_systems IS 'SUNAT Tabla 4: Sistemas de pensiones (ONP, AFP)';
COMMENT ON TABLE sunat_health_systems IS 'SUNAT Tabla 5: Sistemas de salud (ESSALUD, SIS, EPS)';
COMMENT ON TABLE sunat_education_levels IS 'SUNAT Tabla 9: Niveles educativos para clasificación de trabajadores';
COMMENT ON TABLE sunat_work_zones IS 'SUNAT Tabla 11: Zonas de trabajo (Costa, Sierra, Selva)';
COMMENT ON TABLE sunat_workday_types IS 'SUNAT Tabla 12: Tipos de jornada laboral (completa, parcial)';
COMMENT ON TABLE sunat_payroll_periodicity IS 'SUNAT Tabla 13: Periodicidad de remuneraciones';
COMMENT ON TABLE sunat_payment_types IS 'SUNAT Tabla 14: Tipos de pago de remuneraciones';
COMMENT ON TABLE sunat_employee_status IS 'SUNAT Tabla 15: Estados del trabajador (activo, cesado, suspendido)';
COMMENT ON TABLE sunat_training_modalities IS 'SUNAT Tabla 16: Modalidades formativas laborales';
COMMENT ON TABLE sunat_bank_entities IS 'SUNAT Tabla 6: Entidades bancarias y financieras';
COMMENT ON TABLE sunat_account_types IS 'SUNAT Tabla 7: Tipos de cuenta bancaria';
COMMENT ON TABLE sunat_link_types IS 'SUNAT Tabla 8: Tipos de vinculación laboral';
COMMENT ON TABLE sunat_countries IS 'SUNAT Tabla 26: Países para documentos de identidad extranjeros';
COMMENT ON TABLE t_registro_exports IS 'Registro de exportaciones T-Registro para MTPE con validaciones y auditoría';
COMMENT ON TABLE plame_exports IS 'Registro de exportaciones PLAME para SUNAT con archivos .rem y .jor';

COMMENT ON FUNCTION validate_t_registro_employee(UUID, UUID) IS 'Valida datos de empleado para exportación T-Registro según normativa MTPE';
COMMENT ON FUNCTION create_t_registro_export(UUID, VARCHAR(20), UUID[], INTEGER, INTEGER) IS 'Crea exportación T-Registro con validaciones y configuración';
COMMENT ON FUNCTION create_plame_export(UUID, INTEGER, INTEGER, VARCHAR(20)) IS 'Crea exportación PLAME para período específico';
COMMENT ON FUNCTION get_sunat_code(VARCHAR(50), TEXT) IS 'Obtiene código SUNAT por tabla y descripción';
COMMENT ON FUNCTION validate_sunat_export_data(UUID, VARCHAR(20)) IS 'Valida datos de empresa para exportaciones SUNAT';

-- Create view for T-Registro employee data
CREATE OR REPLACE VIEW v_t_registro_employees AS
SELECT 
    e.id,
    e.company_id,
    c.ruc as company_ruc,
    c.business_name as company_name,
    
    -- Employee identification
    dt.code as document_type,
    e.document_number,
    COALESCE(co.code, '604') as country_code, -- Default to Peru
    
    -- Labor classification
    lr.code as labor_regime,
    el.code as education_level,
    wt.code as worker_type,
    ct.code as contract_type,
    ps.code as pension_regime,
    hs.code as health_regime,
    
    -- Contract dates
    e.hire_date as contract_start_date,
    e.termination_date as contract_end_date,
    
    -- Salary information
    e.basic_salary as basic_monthly_salary,
    e.basic_salary as initial_basic_salary,
    
    -- Work conditions
    CASE WHEN e.is_night_shift THEN '1' ELSE '0' END as night_shift,
    CASE WHEN e.is_unionized THEN '1' ELSE '0' END as unionized,
    pp.code as payroll_periodicity,
    
    -- Employee status
    es.code as employee_status,
    CASE WHEN e.is_fifth_category_exempt THEN '1' ELSE '0' END as fifth_category_exempt,
    
    -- Payment information
    pt.code as payment_type,
    e.bank_account_cci as bank_cci,
    be.code as bank_entity,
    at.code as account_type,
    
    -- Additional information
    lt.code as link_type,
    wdt.code as workday_type,
    e.weekly_hours,
    wz.code as work_zone,
    CASE WHEN e.has_transport_subsidy THEN '1' ELSE '0' END as transport_subsidy,
    tm.code as training_modality,
    e.agreement_employer_ruc,
    
    -- Validation status
    e.is_active,
    e.created_at,
    e.updated_at
    
FROM employees e
JOIN companies c ON e.company_id = c.id
LEFT JOIN sunat_document_types dt ON e.document_type_id = dt.id
LEFT JOIN sunat_countries co ON e.country_id = co.id
LEFT JOIN labor_regimes lr_internal ON e.labor_regime_id = lr_internal.id
LEFT JOIN sunat_labor_regime_catalog lr ON lr_internal.code = lr.code
LEFT JOIN sunat_education_levels el ON e.education_level = el.code
LEFT JOIN sunat_worker_types wt ON e.worker_type = wt.code
LEFT JOIN sunat_contract_types ct ON e.contract_type = ct.code
LEFT JOIN sunat_pension_systems ps ON e.pension_system_id = ps.id
LEFT JOIN sunat_health_systems hs ON e.health_system_id = hs.id
LEFT JOIN sunat_payroll_periodicity pp ON e.payroll_periodicity = pp.code
LEFT JOIN sunat_employee_status es ON e.status = es.code
LEFT JOIN sunat_payment_types pt ON e.payment_type = pt.code
LEFT JOIN sunat_bank_entities be ON e.financial_entity_id = be.id
LEFT JOIN sunat_account_types at ON e.account_type_id = at.id
LEFT JOIN sunat_link_types lt ON e.link_type = lt.code
LEFT JOIN sunat_workday_types wdt ON e.workday_type = wdt.code
LEFT JOIN sunat_work_zones wz ON e.work_zone = wz.code
LEFT JOIN sunat_training_modalities tm ON e.training_modality = tm.code;

-- Create view for PLAME payroll data
CREATE OR REPLACE VIEW v_plame_payroll_data AS
SELECT 
    pc.id,
    e.company_id,
    pc.employee_id,
    pp.year as period_year,
    pp.month as period_month,
    
    -- Employee identification
    dt.code as document_type,
    e.document_number,
    
    -- Payroll concepts and amounts
    pi.concept_code,
    spc.description as concept_description,
    pi.calculated_amount as accrued_amount,
    pi.paid_amount,
    
    -- Additional data
    pc.calculated_at as calculation_date,
    p.status as payroll_status
    
FROM payroll_calculations pc
JOIN employees e ON pc.employee_id = e.id
JOIN payrolls p ON pc.payroll_id = p.id
JOIN payroll_periods pp ON p.payroll_period_id = pp.id
JOIN payroll_items pi ON pc.id = pi.payroll_calculation_id
JOIN sunat_payroll_concepts spc ON pi.concept_code = spc.code
LEFT JOIN sunat_document_types dt ON e.document_type_id = dt.id
WHERE p.status = 'APPROVED';

-- Create view for PLAME working days data
CREATE OR REPLACE VIEW v_plame_working_days AS
SELECT 
    ar.id,
    ar.company_id,
    ar.employee_id,
    EXTRACT(YEAR FROM ar.attendance_date) as period_year,
    EXTRACT(MONTH FROM ar.attendance_date) as period_month,
    
    -- Employee identification
    dt.code as document_type,
    e.document_number,
    
    -- Working day data
    ar.attendance_date as work_date,
    ar.ordinary_hours,
    ar.overtime_hours,
    ar.ordinary_minutes,
    ar.overtime_minutes,
    
    -- Suspension information
    st.code as suspension_type,
    
    -- Status
    ar.status as attendance_status
    
FROM attendance_records ar
JOIN employees e ON ar.employee_id = e.id
LEFT JOIN sunat_document_types dt ON e.document_type_id = dt.id
LEFT JOIN suspension_types st ON ar.suspension_type_id = st.id
WHERE ar.status IN ('PRESENT', 'LATE', 'SUSPENSION');

-- Grant permissions on views
GRANT SELECT ON v_t_registro_employees TO authenticated;
GRANT SELECT ON v_plame_payroll_data TO authenticated;
GRANT SELECT ON v_plame_working_days TO authenticated;

-- Add RLS to views
ALTER VIEW v_t_registro_employees SET (security_barrier = true);
ALTER VIEW v_plame_payroll_data SET (security_barrier = true);
ALTER VIEW v_plame_working_days SET (security_barrier = true);

-- Create function to get export statistics
CREATE OR REPLACE FUNCTION get_export_statistics(
    p_company_id UUID,
    p_export_type VARCHAR(20) DEFAULT 'ALL'
)
RETURNS TABLE (
    export_type VARCHAR(20),
    total_exports INTEGER,
    successful_exports INTEGER,
    failed_exports INTEGER,
    last_export_date TIMESTAMP WITH TIME ZONE,
    avg_generation_time_ms DECIMAL
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    IF p_export_type = 'T_REGISTRO' OR p_export_type = 'ALL' THEN
        RETURN QUERY
        SELECT 
            'T_REGISTRO'::VARCHAR(20),
            COUNT(*)::INTEGER as total_exports,
            COUNT(CASE WHEN status = 'COMPLETED' THEN 1 END)::INTEGER as successful_exports,
            COUNT(CASE WHEN status = 'FAILED' THEN 1 END)::INTEGER as failed_exports,
            MAX(completed_at) as last_export_date,
            AVG(generation_duration_ms) as avg_generation_time_ms
        FROM t_registro_exports
        WHERE company_id = p_company_id;
    END IF;
    
    IF p_export_type = 'PLAME' OR p_export_type = 'ALL' THEN
        RETURN QUERY
        SELECT 
            'PLAME'::VARCHAR(20),
            COUNT(*)::INTEGER as total_exports,
            COUNT(CASE WHEN status = 'COMPLETED' THEN 1 END)::INTEGER as successful_exports,
            COUNT(CASE WHEN status = 'FAILED' THEN 1 END)::INTEGER as failed_exports,
            MAX(completed_at) as last_export_date,
            AVG(generation_duration_ms) as avg_generation_time_ms
        FROM plame_exports
        WHERE company_id = p_company_id;
    END IF;
END;
$$;

GRANT EXECUTE ON FUNCTION get_export_statistics(UUID, VARCHAR(20)) TO authenticated;

COMMENT ON FUNCTION get_export_statistics(UUID, VARCHAR(20)) IS 'Obtiene estadísticas de exportaciones SUNAT por empresa';

-- Create sample data validation trigger
CREATE OR REPLACE FUNCTION validate_employee_sunat_data()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    validation_result RECORD;
BEGIN
    -- Validate T-Registro data when employee is updated
    IF TG_OP = 'UPDATE' OR TG_OP = 'INSERT' THEN
        SELECT * INTO validation_result 
        FROM validate_t_registro_employee(NEW.id, NEW.company_id);
        
        -- Log validation warnings if any
        IF array_length(validation_result.validation_warnings, 1) > 0 THEN
            PERFORM log_audit_event(
                NEW.company_id,
                'VALIDATION',
                'employees',
                NEW.id,
                'Employee T-Registro validation warnings',
                NULL,
                jsonb_build_object('warnings', validation_result.validation_warnings),
                NULL,
                jsonb_build_object('validation_type', 't_registro')
            );
        END IF;
        
        -- Log validation errors if any
        IF NOT validation_result.is_valid THEN
            PERFORM log_audit_event(
                NEW.company_id,
                'VALIDATION',
                'employees',
                NEW.id,
                'Employee T-Registro validation errors',
                NULL,
                jsonb_build_object('errors', validation_result.validation_errors),
                NULL,
                jsonb_build_object('validation_type', 't_registro', 'severity', 'error')
            );
        END IF;
        
        RETURN NEW;
    END IF;
    
    RETURN NULL;
END;
$$;

-- Apply validation trigger to employees table
DROP TRIGGER IF EXISTS trigger_validate_employee_sunat_data ON employees;
CREATE TRIGGER trigger_validate_employee_sunat_data
    AFTER INSERT OR UPDATE ON employees
    FOR EACH ROW EXECUTE FUNCTION validate_employee_sunat_data();

COMMENT ON FUNCTION validate_employee_sunat_data() IS 'Trigger para validar automáticamente datos SUNAT de empleados';
