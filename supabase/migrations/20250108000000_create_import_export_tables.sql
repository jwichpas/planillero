-- Create import/export related tables for comprehensive data management

-- ============================================================================
-- IMPORT TEMPLATES TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS import_templates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255) NOT NULL,
    entity_type VARCHAR(50) NOT NULL CHECK (entity_type IN (
        'EMPLOYEES', 
        'ATTENDANCE', 
        'PAYROLLS', 
        'BENEFITS', 
        'COMPANIES', 
        'LEGAL_PARAMETERS'
    )),
    version VARCHAR(20) NOT NULL DEFAULT '1.0',
    headers JSONB NOT NULL DEFAULT '[]',
    validation_rules JSONB NOT NULL DEFAULT '[]',
    sample_data JSONB NOT NULL DEFAULT '[]',
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    created_by UUID REFERENCES auth.users(id)
);

-- Add indexes for import templates
CREATE INDEX idx_import_templates_entity_type ON import_templates(entity_type);
CREATE INDEX idx_import_templates_active ON import_templates(is_active);
CREATE INDEX idx_import_templates_created_at ON import_templates(created_at);

-- ============================================================================
-- ENHANCED IMPORT LOGS TABLE (creating if not exists)
-- ============================================================================

-- Create comprehensive import_logs table (consolidated from 20250107000000)
CREATE TABLE IF NOT EXISTS import_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    
    -- Import identification
    import_type VARCHAR(50) NOT NULL CHECK (import_type IN (
        'EMPLOYEES',
        'ATTENDANCE',
        'PAYROLL_DATA',
        'BENEFITS_DATA',
        'LEGAL_PARAMETERS',
        'COMPANY_SETTINGS'
    )),
    entity_type VARCHAR(50) NOT NULL, -- Compatibility with original structure
    import_source VARCHAR(50) DEFAULT 'EXCEL' CHECK (import_source IN ('EXCEL', 'CSV', 'API', 'MANUAL')),
    
    -- File information
    file_name VARCHAR(255) NOT NULL,
    original_filename VARCHAR(255), -- More descriptive name
    file_size_bytes INTEGER,
    file_hash VARCHAR(64), -- SHA-256 hash of uploaded file
    
    -- Template and preview
    template_id UUID REFERENCES import_templates(id),
    preview_data JSONB,
    
    -- Import process
    initiated_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL, -- Compatibility
    initiated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    completed_at TIMESTAMP WITH TIME ZONE,
    duration_ms INTEGER,
    
    -- Import results
    status VARCHAR(20) DEFAULT 'PENDING' CHECK (status IN ('PENDING', 'PROCESSING', 'COMPLETED', 'FAILED', 'PARTIAL', 'CANCELLED')),
    total_rows INTEGER DEFAULT 0,
    processed_rows INTEGER DEFAULT 0,
    successful_rows INTEGER DEFAULT 0,
    failed_rows INTEGER DEFAULT 0,
    skipped_rows INTEGER DEFAULT 0,
    
    -- Error handling
    errors JSONB DEFAULT '[]', -- Compatibility with original structure
    validation_errors JSONB DEFAULT '[]', -- Array of validation errors
    processing_errors JSONB DEFAULT '[]', -- Array of processing errors
    warnings JSONB DEFAULT '[]', -- Array of warnings
    
    -- Import configuration
    metadata JSONB DEFAULT '{}', -- Compatibility
    import_settings JSONB DEFAULT '{}', -- Settings used for import
    column_mapping JSONB DEFAULT '{}', -- How columns were mapped
    
    -- Rollback information
    is_rollback_available BOOLEAN DEFAULT false,
    rollback_data JSONB, -- Data needed for rollback
    rolled_back_at TIMESTAMP WITH TIME ZONE,
    rolled_back_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Results summary
    import_summary JSONB DEFAULT '{}', -- Summary of what was imported
    affected_entities UUID[], -- IDs of entities that were created/updated
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CHECK (file_size_bytes >= 0 OR file_size_bytes IS NULL),
    CHECK (duration_ms >= 0 OR duration_ms IS NULL),
    CHECK (total_rows >= 0),
    CHECK (processed_rows >= 0),
    CHECK (successful_rows >= 0),
    CHECK (failed_rows >= 0),
    CHECK (skipped_rows >= 0)
);

-- Note: All necessary columns are included in the table definition above
-- No need for additional column additions

-- ============================================================================
-- EXPORT LOGS TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS export_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    entity_type VARCHAR(50) NOT NULL CHECK (entity_type IN (
        'EMPLOYEES', 
        'ATTENDANCE', 
        'PAYROLLS', 
        'BENEFITS', 
        'COMPANIES', 
        'LEGAL_PARAMETERS'
    )),
    file_name VARCHAR(255) NOT NULL,
    file_size BIGINT DEFAULT 0,
    total_records INTEGER DEFAULT 0,
    status VARCHAR(20) DEFAULT 'PENDING' CHECK (status IN (
        'PENDING',
        'PROCESSING', 
        'COMPLETED',
        'FAILED'
    )),
    
    -- Export configuration
    export_config JSONB NOT NULL DEFAULT '{}',
    filters JSONB DEFAULT '{}',
    selected_columns JSONB DEFAULT '[]',
    
    -- File information
    download_url TEXT,
    expires_at TIMESTAMP WITH TIME ZONE,
    
    -- Metadata
    exported_by UUID NOT NULL REFERENCES auth.users(id),
    exported_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP WITH TIME ZONE,
    
    -- Error handling
    error_message TEXT,
    error_details JSONB,
    
    -- Audit fields
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Add indexes for export logs
CREATE INDEX idx_export_logs_company_id ON export_logs(company_id);
CREATE INDEX idx_export_logs_entity_type ON export_logs(entity_type);
CREATE INDEX idx_export_logs_status ON export_logs(status);
CREATE INDEX idx_export_logs_exported_at ON export_logs(exported_at);
CREATE INDEX idx_export_logs_expires_at ON export_logs(expires_at);

-- ============================================================================
-- IMPORT/EXPORT QUEUE TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS import_export_queue (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    operation_type VARCHAR(20) NOT NULL CHECK (operation_type IN ('IMPORT', 'EXPORT')),
    entity_type VARCHAR(50) NOT NULL CHECK (entity_type IN (
        'EMPLOYEES', 
        'ATTENDANCE', 
        'PAYROLLS', 
        'BENEFITS', 
        'COMPANIES', 
        'LEGAL_PARAMETERS'
    )),
    
    -- Queue status
    status VARCHAR(20) DEFAULT 'QUEUED' CHECK (status IN (
        'QUEUED',
        'PROCESSING',
        'COMPLETED',
        'FAILED',
        'CANCELLED'
    )),
    priority INTEGER DEFAULT 0,
    
    -- Operation data
    operation_data JSONB NOT NULL DEFAULT '{}',
    result_data JSONB,
    
    -- References
    import_log_id UUID REFERENCES import_logs(id),
    export_log_id UUID REFERENCES export_logs(id),
    
    -- Processing info
    started_at TIMESTAMP WITH TIME ZONE,
    completed_at TIMESTAMP WITH TIME ZONE,
    worker_id VARCHAR(255),
    
    -- Error handling
    error_message TEXT,
    retry_count INTEGER DEFAULT 0,
    max_retries INTEGER DEFAULT 3,
    
    -- Metadata
    created_by UUID NOT NULL REFERENCES auth.users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Add indexes for queue
CREATE INDEX idx_import_export_queue_company_id ON import_export_queue(company_id);
CREATE INDEX idx_import_export_queue_status ON import_export_queue(status);
CREATE INDEX idx_import_export_queue_operation_type ON import_export_queue(operation_type);
CREATE INDEX idx_import_export_queue_priority ON import_export_queue(priority DESC);
CREATE INDEX idx_import_export_queue_created_at ON import_export_queue(created_at);

-- ============================================================================
-- DATA VALIDATION RULES TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS data_validation_rules (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID REFERENCES companies(id) ON DELETE CASCADE,
    entity_type VARCHAR(50) NOT NULL CHECK (entity_type IN (
        'EMPLOYEES', 
        'ATTENDANCE', 
        'PAYROLLS', 
        'BENEFITS', 
        'COMPANIES', 
        'LEGAL_PARAMETERS'
    )),
    field_name VARCHAR(255) NOT NULL,
    rule_type VARCHAR(50) NOT NULL CHECK (rule_type IN (
        'REQUIRED',
        'FORMAT',
        'UNIQUE',
        'REFERENCE',
        'RANGE',
        'CUSTOM'
    )),
    rule_config JSONB NOT NULL DEFAULT '{}',
    error_message TEXT NOT NULL,
    warning_message TEXT,
    severity VARCHAR(20) DEFAULT 'ERROR' CHECK (severity IN ('ERROR', 'WARNING')),
    is_active BOOLEAN DEFAULT true,
    
    -- Metadata
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    created_by UUID REFERENCES auth.users(id)
);

-- Add indexes for validation rules
CREATE INDEX idx_data_validation_rules_company_id ON data_validation_rules(company_id);
CREATE INDEX idx_data_validation_rules_entity_type ON data_validation_rules(entity_type);
CREATE INDEX idx_data_validation_rules_field_name ON data_validation_rules(field_name);
CREATE INDEX idx_data_validation_rules_active ON data_validation_rules(is_active);

-- ============================================================================
-- IMPORT/EXPORT STATISTICS TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS import_export_statistics (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    entity_type VARCHAR(50) NOT NULL CHECK (entity_type IN (
        'EMPLOYEES', 
        'ATTENDANCE', 
        'PAYROLLS', 
        'BENEFITS', 
        'COMPANIES', 
        'LEGAL_PARAMETERS'
    )),
    operation_type VARCHAR(20) NOT NULL CHECK (operation_type IN ('IMPORT', 'EXPORT')),
    
    -- Date period
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    
    -- Statistics
    total_operations INTEGER DEFAULT 0,
    successful_operations INTEGER DEFAULT 0,
    failed_operations INTEGER DEFAULT 0,
    total_records_processed INTEGER DEFAULT 0,
    total_file_size BIGINT DEFAULT 0,
    
    -- Performance metrics
    avg_processing_time_seconds DECIMAL(10,2),
    max_processing_time_seconds DECIMAL(10,2),
    min_processing_time_seconds DECIMAL(10,2),
    
    -- Error statistics
    common_errors JSONB DEFAULT '[]',
    error_rate DECIMAL(5,2) DEFAULT 0.00,
    
    -- Metadata
    calculated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Add indexes for statistics
CREATE INDEX idx_import_export_statistics_company_id ON import_export_statistics(company_id);
CREATE INDEX idx_import_export_statistics_entity_type ON import_export_statistics(entity_type);
CREATE INDEX idx_import_export_statistics_operation_type ON import_export_statistics(operation_type);
CREATE INDEX idx_import_export_statistics_period ON import_export_statistics(period_start, period_end);

-- ============================================================================
-- ROW LEVEL SECURITY POLICIES
-- ============================================================================

-- Enable RLS on all tables
ALTER TABLE import_templates ENABLE ROW LEVEL SECURITY;
ALTER TABLE export_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE import_export_queue ENABLE ROW LEVEL SECURITY;
ALTER TABLE data_validation_rules ENABLE ROW LEVEL SECURITY;
ALTER TABLE import_export_statistics ENABLE ROW LEVEL SECURITY;

-- Import Templates Policies (Global templates visible to all)
CREATE POLICY "Import templates are viewable by authenticated users" ON import_templates
    FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "Import templates are manageable by service role" ON import_templates
    FOR ALL USING (auth.role() = 'service_role');

-- Export Logs Policies
CREATE POLICY "Company isolation for export logs" ON export_logs
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

-- Import/Export Queue Policies
CREATE POLICY "Company isolation for import export queue" ON import_export_queue
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

-- Data Validation Rules Policies
CREATE POLICY "Company isolation for validation rules" ON data_validation_rules
    FOR ALL USING (
        company_id IS NULL OR company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

-- Import/Export Statistics Policies
CREATE POLICY "Company isolation for import export statistics" ON import_export_statistics
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

-- ============================================================================
-- FUNCTIONS AND TRIGGERS
-- ============================================================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Add updated_at triggers
CREATE TRIGGER update_import_templates_updated_at 
    BEFORE UPDATE ON import_templates 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_export_logs_updated_at 
    BEFORE UPDATE ON export_logs 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_import_export_queue_updated_at 
    BEFORE UPDATE ON import_export_queue 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_data_validation_rules_updated_at 
    BEFORE UPDATE ON data_validation_rules 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_import_export_statistics_updated_at 
    BEFORE UPDATE ON import_export_statistics 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================================
-- INITIAL DATA - DEFAULT IMPORT TEMPLATES
-- ============================================================================

-- Employee Import Template
INSERT INTO import_templates (
    name,
    entity_type,
    version,
    headers,
    validation_rules,
    sample_data,
    description
) VALUES (
    'Plantilla de Empleados Estándar',
    'EMPLOYEES',
    '1.0',
    '[
        {
            "key": "documentTypeId",
            "label": "Tipo de Documento",
            "type": "SELECT",
            "required": true,
            "options": ["DNI", "CE", "Pasaporte"],
            "description": "Tipo de documento de identidad"
        },
        {
            "key": "documentNumber",
            "label": "Número de Documento",
            "type": "TEXT",
            "required": true,
            "validation": "^[0-9A-Z]{8,12}$",
            "description": "Número del documento de identidad"
        },
        {
            "key": "firstName",
            "label": "Nombres",
            "type": "TEXT",
            "required": true,
            "description": "Nombres completos del empleado"
        },
        {
            "key": "lastName",
            "label": "Apellidos",
            "type": "TEXT",
            "required": true,
            "description": "Apellidos completos del empleado"
        },
        {
            "key": "email",
            "label": "Email",
            "type": "TEXT",
            "required": true,
            "validation": "^[^@]+@[^@]+\\.[^@]+$",
            "description": "Correo electrónico del empleado"
        },
        {
            "key": "phone",
            "label": "Teléfono",
            "type": "TEXT",
            "required": false,
            "description": "Número de teléfono"
        },
        {
            "key": "hireDate",
            "label": "Fecha de Ingreso",
            "type": "DATE",
            "required": true,
            "description": "Fecha de ingreso a la empresa"
        },
        {
            "key": "position",
            "label": "Cargo",
            "type": "TEXT",
            "required": true,
            "description": "Cargo o posición del empleado"
        },
        {
            "key": "department",
            "label": "Departamento",
            "type": "TEXT",
            "required": true,
            "description": "Departamento al que pertenece"
        },
        {
            "key": "basicSalary",
            "label": "Salario Básico",
            "type": "NUMBER",
            "required": true,
            "description": "Salario básico mensual"
        }
    ]',
    '[
        {
            "field": "documentNumber",
            "type": "UNIQUE",
            "message": "El número de documento debe ser único",
            "severity": "ERROR"
        },
        {
            "field": "email",
            "type": "UNIQUE",
            "message": "El email debe ser único",
            "severity": "ERROR"
        },
        {
            "field": "basicSalary",
            "type": "RANGE",
            "value": {"min": 1025, "max": 50000},
            "message": "El salario debe estar entre S/ 1,025 y S/ 50,000",
            "severity": "WARNING"
        }
    ]',
    '[
        {
            "documentTypeId": "DNI",
            "documentNumber": "12345678",
            "firstName": "Juan Carlos",
            "lastName": "Pérez García",
            "email": "juan.perez@empresa.com",
            "phone": "987654321",
            "hireDate": "2024-01-15",
            "position": "Analista",
            "department": "Sistemas",
            "basicSalary": "3500"
        }
    ]',
    'Plantilla estándar para importación masiva de empleados con validaciones básicas'
) ON CONFLICT DO NOTHING;

-- Attendance Import Template
INSERT INTO import_templates (
    name,
    entity_type,
    version,
    headers,
    validation_rules,
    sample_data,
    description
) VALUES (
    'Plantilla de Asistencias',
    'ATTENDANCE',
    '1.0',
    '[
        {
            "key": "employeeDocument",
            "label": "Documento Empleado",
            "type": "TEXT",
            "required": true,
            "description": "Número de documento del empleado"
        },
        {
            "key": "date",
            "label": "Fecha",
            "type": "DATE",
            "required": true,
            "description": "Fecha de asistencia"
        },
        {
            "key": "status",
            "label": "Estado",
            "type": "SELECT",
            "required": true,
            "options": ["PRESENT", "ABSENT", "LATE", "PERMISSION", "VACATION", "SICK_LEAVE"],
            "description": "Estado de asistencia"
        },
        {
            "key": "checkInTime",
            "label": "Hora Entrada",
            "type": "TEXT",
            "required": false,
            "description": "Hora de entrada (HH:MM)"
        },
        {
            "key": "checkOutTime",
            "label": "Hora Salida",
            "type": "TEXT",
            "required": false,
            "description": "Hora de salida (HH:MM)"
        },
        {
            "key": "notes",
            "label": "Observaciones",
            "type": "TEXT",
            "required": false,
            "description": "Observaciones adicionales"
        }
    ]',
    '[
        {
            "field": "employeeDocument",
            "type": "REFERENCE",
            "value": {"table": "employees", "field": "document_number"},
            "message": "El empleado debe existir en el sistema",
            "severity": "ERROR"
        }
    ]',
    '[
        {
            "employeeDocument": "12345678",
            "date": "2024-01-15",
            "status": "PRESENT",
            "checkInTime": "08:00",
            "checkOutTime": "17:00",
            "notes": ""
        }
    ]',
    'Plantilla para importación de registros de asistencia diaria'
) ON CONFLICT DO NOTHING;

-- ============================================================================
-- UTILITY FUNCTIONS
-- ============================================================================

-- Function to get import/export statistics
CREATE OR REPLACE FUNCTION get_import_export_stats(
    p_company_id UUID,
    p_entity_type VARCHAR DEFAULT NULL,
    p_start_date DATE DEFAULT NULL,
    p_end_date DATE DEFAULT NULL
)
RETURNS TABLE (
    entity_type VARCHAR,
    total_imports BIGINT,
    successful_imports BIGINT,
    failed_imports BIGINT,
    total_exports BIGINT,
    successful_exports BIGINT,
    failed_exports BIGINT,
    total_records_imported BIGINT,
    total_records_exported BIGINT
) AS $$
BEGIN
    RETURN QUERY
    WITH import_stats AS (
        SELECT 
            il.entity_type,
            COUNT(*) as total_imports,
            COUNT(*) FILTER (WHERE il.status = 'COMPLETED') as successful_imports,
            COUNT(*) FILTER (WHERE il.status = 'FAILED') as failed_imports,
            COALESCE(SUM(il.successful_records), 0) as total_records_imported
        FROM import_logs il
        WHERE il.company_id = p_company_id
            AND (p_entity_type IS NULL OR il.entity_type = p_entity_type)
            AND (p_start_date IS NULL OR il.imported_at::date >= p_start_date)
            AND (p_end_date IS NULL OR il.imported_at::date <= p_end_date)
        GROUP BY il.entity_type
    ),
    export_stats AS (
        SELECT 
            el.entity_type,
            COUNT(*) as total_exports,
            COUNT(*) FILTER (WHERE el.status = 'COMPLETED') as successful_exports,
            COUNT(*) FILTER (WHERE el.status = 'FAILED') as failed_exports,
            COALESCE(SUM(el.total_records), 0) as total_records_exported
        FROM export_logs el
        WHERE el.company_id = p_company_id
            AND (p_entity_type IS NULL OR el.entity_type = p_entity_type)
            AND (p_start_date IS NULL OR el.exported_at::date >= p_start_date)
            AND (p_end_date IS NULL OR el.exported_at::date <= p_end_date)
        GROUP BY el.entity_type
    )
    SELECT 
        COALESCE(i.entity_type, e.entity_type)::VARCHAR,
        COALESCE(i.total_imports, 0),
        COALESCE(i.successful_imports, 0),
        COALESCE(i.failed_imports, 0),
        COALESCE(e.total_exports, 0),
        COALESCE(e.successful_exports, 0),
        COALESCE(e.failed_exports, 0),
        COALESCE(i.total_records_imported, 0),
        COALESCE(e.total_records_exported, 0)
    FROM import_stats i
    FULL OUTER JOIN export_stats e ON i.entity_type = e.entity_type
    ORDER BY COALESCE(i.entity_type, e.entity_type);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to clean up expired exports
CREATE OR REPLACE FUNCTION cleanup_expired_exports()
RETURNS INTEGER AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    -- Delete expired export files and update records
    UPDATE export_logs 
    SET 
        download_url = NULL,
        status = 'FAILED',
        error_message = 'Export file expired and was cleaned up',
        updated_at = CURRENT_TIMESTAMP
    WHERE expires_at < CURRENT_TIMESTAMP 
        AND download_url IS NOT NULL
        AND status = 'COMPLETED';
    
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    
    RETURN deleted_count;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create a scheduled job to clean up expired exports (if pg_cron is available)
-- SELECT cron.schedule('cleanup-expired-exports', '0 2 * * *', 'SELECT cleanup_expired_exports();');

COMMENT ON TABLE import_templates IS 'Templates for data import with validation rules and sample data';
COMMENT ON TABLE export_logs IS 'Log of all export operations with file information and download links';
COMMENT ON TABLE import_export_queue IS 'Queue for processing import/export operations asynchronously';
COMMENT ON TABLE data_validation_rules IS 'Custom validation rules for data import/export operations';
COMMENT ON TABLE import_export_statistics IS 'Aggregated statistics for import/export operations by company and entity type';