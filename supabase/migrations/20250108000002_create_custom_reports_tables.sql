-- Create custom reports and scheduled exports tables

-- ============================================================================
-- CUSTOM REPORTS TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS custom_reports (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    entity_type VARCHAR(50) NOT NULL CHECK (entity_type IN (
        'EMPLOYEES', 
        'ATTENDANCE', 
        'PAYROLLS', 
        'BENEFITS', 
        'COMPANIES', 
        'LEGAL_PARAMETERS'
    )),
    
    -- Report configuration
    columns JSONB NOT NULL DEFAULT '[]',
    filters JSONB NOT NULL DEFAULT '[]',
    group_by JSONB DEFAULT '[]',
    sort_by JSONB DEFAULT '[]',
    aggregations JSONB DEFAULT '[]',
    
    -- Output configuration
    format VARCHAR(10) DEFAULT 'XLSX' CHECK (format IN ('XLSX', 'CSV', 'PDF')),
    template VARCHAR(255), -- For PDF templates
    
    -- Access control
    is_public BOOLEAN DEFAULT false,
    
    -- Metadata
    created_by UUID NOT NULL REFERENCES auth.users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Add indexes for custom reports
CREATE INDEX idx_custom_reports_company_id ON custom_reports(company_id);
CREATE INDEX idx_custom_reports_entity_type ON custom_reports(entity_type);
CREATE INDEX idx_custom_reports_created_by ON custom_reports(created_by);
CREATE INDEX idx_custom_reports_public ON custom_reports(is_public);

-- ============================================================================
-- SCHEDULED EXPORTS TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS scheduled_exports (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    report_id UUID NOT NULL REFERENCES custom_reports(id) ON DELETE CASCADE,
    
    -- Schedule information
    name VARCHAR(255) NOT NULL,
    description TEXT,
    
    -- Schedule configuration
    schedule JSONB NOT NULL DEFAULT '{}', -- Contains frequency, time, day settings
    email_recipients JSONB NOT NULL DEFAULT '[]',
    
    -- Status
    is_active BOOLEAN DEFAULT true,
    last_run TIMESTAMP WITH TIME ZONE,
    next_run TIMESTAMP WITH TIME ZONE,
    
    -- Error tracking
    last_error TEXT,
    error_count INTEGER DEFAULT 0,
    
    -- Metadata
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    created_by UUID NOT NULL REFERENCES auth.users(id)
);

-- Add indexes for scheduled exports
CREATE INDEX idx_scheduled_exports_company_id ON scheduled_exports(company_id);
CREATE INDEX idx_scheduled_exports_report_id ON scheduled_exports(report_id);
CREATE INDEX idx_scheduled_exports_active ON scheduled_exports(is_active);
CREATE INDEX idx_scheduled_exports_next_run ON scheduled_exports(next_run);

-- ============================================================================
-- EXPORT EXECUTION LOGS TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS export_execution_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    scheduled_export_id UUID REFERENCES scheduled_exports(id) ON DELETE CASCADE,
    report_id UUID REFERENCES custom_reports(id) ON DELETE CASCADE,
    
    -- Execution details
    execution_type VARCHAR(20) DEFAULT 'MANUAL' CHECK (execution_type IN ('MANUAL', 'SCHEDULED')),
    status VARCHAR(20) DEFAULT 'PENDING' CHECK (status IN (
        'PENDING',
        'PROCESSING',
        'COMPLETED',
        'FAILED'
    )),
    
    -- Results
    file_name VARCHAR(255),
    file_size BIGINT DEFAULT 0,
    download_url TEXT,
    expires_at TIMESTAMP WITH TIME ZONE,
    total_records INTEGER DEFAULT 0,
    
    -- Timing
    started_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP WITH TIME ZONE,
    duration_seconds INTEGER,
    
    -- Error handling
    error_message TEXT,
    error_details JSONB,
    
    -- Email notifications
    email_sent BOOLEAN DEFAULT false,
    email_sent_at TIMESTAMP WITH TIME ZONE,
    
    -- Metadata
    executed_by UUID REFERENCES auth.users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Add indexes for execution logs
CREATE INDEX idx_export_execution_logs_company_id ON export_execution_logs(company_id);
CREATE INDEX idx_export_execution_logs_scheduled_export_id ON export_execution_logs(scheduled_export_id);
CREATE INDEX idx_export_execution_logs_status ON export_execution_logs(status);
CREATE INDEX idx_export_execution_logs_started_at ON export_execution_logs(started_at);
CREATE INDEX idx_export_execution_logs_expires_at ON export_execution_logs(expires_at);

-- ============================================================================
-- REPORT TEMPLATES TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS report_templates (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(255) NOT NULL,
    description TEXT,
    entity_type VARCHAR(50) NOT NULL CHECK (entity_type IN (
        'EMPLOYEES', 
        'ATTENDANCE', 
        'PAYROLLS', 
        'BENEFITS', 
        'COMPANIES', 
        'LEGAL_PARAMETERS'
    )),
    
    -- Template configuration
    template_type VARCHAR(20) DEFAULT 'STANDARD' CHECK (template_type IN ('STANDARD', 'CUSTOM', 'LEGAL')),
    columns JSONB NOT NULL DEFAULT '[]',
    default_filters JSONB DEFAULT '[]',
    default_sort JSONB DEFAULT '[]',
    
    -- Template content (for PDF templates)
    html_template TEXT,
    css_styles TEXT,
    
    -- Access control
    is_system BOOLEAN DEFAULT false, -- System templates cannot be deleted
    is_public BOOLEAN DEFAULT true,
    
    -- Metadata
    created_by UUID REFERENCES auth.users(id),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Add indexes for report templates
CREATE INDEX idx_report_templates_entity_type ON report_templates(entity_type);
CREATE INDEX idx_report_templates_template_type ON report_templates(template_type);
CREATE INDEX idx_report_templates_system ON report_templates(is_system);
CREATE INDEX idx_report_templates_public ON report_templates(is_public);

-- ============================================================================
-- ROW LEVEL SECURITY POLICIES
-- ============================================================================

-- Enable RLS on all tables
ALTER TABLE custom_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE scheduled_exports ENABLE ROW LEVEL SECURITY;
ALTER TABLE export_execution_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE report_templates ENABLE ROW LEVEL SECURITY;

-- Custom Reports Policies
CREATE POLICY "Company isolation for custom reports" ON custom_reports
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

-- Scheduled Exports Policies
CREATE POLICY "Company isolation for scheduled exports" ON scheduled_exports
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

-- Export Execution Logs Policies
CREATE POLICY "Company isolation for export execution logs" ON export_execution_logs
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

-- Report Templates Policies (Public templates visible to all, private templates only to creator)
CREATE POLICY "Report templates visibility" ON report_templates
    FOR SELECT USING (
        is_public = true OR 
        created_by = auth.uid() OR
        auth.role() = 'service_role'
    );

CREATE POLICY "Report templates management" ON report_templates
    FOR ALL USING (
        created_by = auth.uid() OR 
        auth.role() = 'service_role'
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
CREATE TRIGGER update_custom_reports_updated_at 
    BEFORE UPDATE ON custom_reports 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_scheduled_exports_updated_at 
    BEFORE UPDATE ON scheduled_exports 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_report_templates_updated_at 
    BEFORE UPDATE ON report_templates 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Function to calculate next run time for scheduled exports
CREATE OR REPLACE FUNCTION calculate_next_run(schedule_config JSONB)
RETURNS TIMESTAMP WITH TIME ZONE AS $$
DECLARE
    frequency TEXT;
    time_str TEXT;
    day_of_week INTEGER;
    day_of_month INTEGER;
    next_run TIMESTAMP WITH TIME ZONE;
    current_time TIMESTAMP WITH TIME ZONE := CURRENT_TIMESTAMP;
BEGIN
    frequency := schedule_config->>'frequency';
    time_str := schedule_config->>'time';
    day_of_week := (schedule_config->>'dayOfWeek')::INTEGER;
    day_of_month := (schedule_config->>'dayOfMonth')::INTEGER;
    
    -- Parse time
    next_run := CURRENT_DATE + time_str::TIME;
    
    CASE frequency
        WHEN 'DAILY' THEN
            IF next_run <= current_time THEN
                next_run := next_run + INTERVAL '1 day';
            END IF;
        WHEN 'WEEKLY' THEN
            -- Calculate days until target day of week
            next_run := next_run + (COALESCE(day_of_week, 1) - EXTRACT(DOW FROM next_run))::INTEGER * INTERVAL '1 day';
            IF next_run <= current_time THEN
                next_run := next_run + INTERVAL '1 week';
            END IF;
        WHEN 'MONTHLY' THEN
            -- Set to target day of month
            next_run := DATE_TRUNC('month', next_run) + (COALESCE(day_of_month, 1) - 1) * INTERVAL '1 day' + time_str::TIME;
            IF next_run <= current_time THEN
                next_run := next_run + INTERVAL '1 month';
            END IF;
        WHEN 'QUARTERLY' THEN
            -- Set to first day of next quarter
            next_run := DATE_TRUNC('quarter', next_run) + INTERVAL '3 months' + time_str::TIME;
            IF next_run <= current_time THEN
                next_run := next_run + INTERVAL '3 months';
            END IF;
    END CASE;
    
    RETURN next_run;
END;
$$ LANGUAGE plpgsql;

-- Function to get pending scheduled exports
CREATE OR REPLACE FUNCTION get_pending_scheduled_exports()
RETURNS TABLE (
    id UUID,
    company_id UUID,
    report_id UUID,
    name VARCHAR,
    schedule JSONB,
    email_recipients JSONB,
    next_run TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        se.id,
        se.company_id,
        se.report_id,
        se.name,
        se.schedule,
        se.email_recipients,
        se.next_run
    FROM scheduled_exports se
    WHERE se.is_active = true
        AND se.next_run <= CURRENT_TIMESTAMP
        AND (se.last_error IS NULL OR se.error_count < 3)
    ORDER BY se.next_run;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to update scheduled export after execution
CREATE OR REPLACE FUNCTION update_scheduled_export_after_execution(
    export_id UUID,
    success BOOLEAN,
    error_msg TEXT DEFAULT NULL
)
RETURNS VOID AS $$
DECLARE
    current_schedule JSONB;
BEGIN
    SELECT schedule INTO current_schedule
    FROM scheduled_exports
    WHERE id = export_id;
    
    IF success THEN
        UPDATE scheduled_exports
        SET 
            last_run = CURRENT_TIMESTAMP,
            next_run = calculate_next_run(current_schedule),
            last_error = NULL,
            error_count = 0,
            updated_at = CURRENT_TIMESTAMP
        WHERE id = export_id;
    ELSE
        UPDATE scheduled_exports
        SET 
            last_error = error_msg,
            error_count = COALESCE(error_count, 0) + 1,
            updated_at = CURRENT_TIMESTAMP,
            -- Only update next_run if error_count < 3
            next_run = CASE 
                WHEN COALESCE(error_count, 0) + 1 < 3 THEN calculate_next_run(current_schedule)
                ELSE next_run
            END
        WHERE id = export_id;
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================================
-- INITIAL DATA - DEFAULT REPORT TEMPLATES
-- ============================================================================

-- Employee Report Template
INSERT INTO report_templates (
    name,
    description,
    entity_type,
    template_type,
    columns,
    default_filters,
    default_sort,
    is_system,
    is_public
) VALUES (
    'Reporte de Empleados Estándar',
    'Plantilla estándar para reportes de empleados con información básica',
    'EMPLOYEES',
    'STANDARD',
    '[
        {"key": "document_number", "label": "Documento", "type": "TEXT", "visible": true, "sortable": true, "filterable": true},
        {"key": "first_name", "label": "Nombres", "type": "TEXT", "visible": true, "sortable": true, "filterable": true},
        {"key": "last_name", "label": "Apellidos", "type": "TEXT", "visible": true, "sortable": true, "filterable": true},
        {"key": "email", "label": "Email", "type": "TEXT", "visible": true, "sortable": true, "filterable": true},
        {"key": "position", "label": "Cargo", "type": "TEXT", "visible": true, "sortable": true, "filterable": true},
        {"key": "department", "label": "Departamento", "type": "TEXT", "visible": true, "sortable": true, "filterable": true},
        {"key": "hire_date", "label": "Fecha Ingreso", "type": "DATE", "visible": true, "sortable": true, "filterable": true},
        {"key": "basic_salary", "label": "Salario Básico", "type": "CURRENCY", "visible": true, "sortable": true, "filterable": false},
        {"key": "is_active", "label": "Estado", "type": "BOOLEAN", "visible": true, "sortable": true, "filterable": true}
    ]',
    '[
        {"field": "is_active", "operator": "EQUALS", "value": true}
    ]',
    '[
        {"field": "last_name", "direction": "ASC"},
        {"field": "first_name", "direction": "ASC"}
    ]',
    true,
    true
) ON CONFLICT DO NOTHING;

-- Attendance Report Template
INSERT INTO report_templates (
    name,
    description,
    entity_type,
    template_type,
    columns,
    default_filters,
    default_sort,
    is_system,
    is_public
) VALUES (
    'Reporte de Asistencias Mensual',
    'Plantilla para reportes mensuales de asistencia',
    'ATTENDANCE',
    'STANDARD',
    '[
        {"key": "employee_name", "label": "Empleado", "type": "TEXT", "visible": true, "sortable": true, "filterable": true},
        {"key": "date", "label": "Fecha", "type": "DATE", "visible": true, "sortable": true, "filterable": true},
        {"key": "status", "label": "Estado", "type": "TEXT", "visible": true, "sortable": true, "filterable": true},
        {"key": "check_in_time", "label": "Entrada", "type": "TEXT", "visible": true, "sortable": false, "filterable": false},
        {"key": "check_out_time", "label": "Salida", "type": "TEXT", "visible": true, "sortable": false, "filterable": false},
        {"key": "worked_hours", "label": "Horas Trabajadas", "type": "NUMBER", "visible": true, "sortable": true, "filterable": false},
        {"key": "overtime_hours", "label": "Horas Extras", "type": "NUMBER", "visible": true, "sortable": true, "filterable": false}
    ]',
    '[]',
    '[
        {"field": "date", "direction": "DESC"},
        {"field": "employee_name", "direction": "ASC"}
    ]',
    true,
    true
) ON CONFLICT DO NOTHING;

-- Payroll Report Template
INSERT INTO report_templates (
    name,
    description,
    entity_type,
    template_type,
    columns,
    default_filters,
    default_sort,
    is_system,
    is_public
) VALUES (
    'Reporte de Planilla Detallado',
    'Plantilla para reportes detallados de planilla con todos los conceptos',
    'PAYROLLS',
    'STANDARD',
    '[
        {"key": "employee_name", "label": "Empleado", "type": "TEXT", "visible": true, "sortable": true, "filterable": true},
        {"key": "period", "label": "Período", "type": "TEXT", "visible": true, "sortable": true, "filterable": true},
        {"key": "basic_salary", "label": "Salario Básico", "type": "CURRENCY", "visible": true, "sortable": true, "filterable": false},
        {"key": "overtime_amount", "label": "Horas Extras", "type": "CURRENCY", "visible": true, "sortable": true, "filterable": false},
        {"key": "bonuses", "label": "Bonificaciones", "type": "CURRENCY", "visible": true, "sortable": true, "filterable": false},
        {"key": "gross_salary", "label": "Salario Bruto", "type": "CURRENCY", "visible": true, "sortable": true, "filterable": false},
        {"key": "total_deductions", "label": "Total Descuentos", "type": "CURRENCY", "visible": true, "sortable": true, "filterable": false},
        {"key": "net_salary", "label": "Salario Neto", "type": "CURRENCY", "visible": true, "sortable": true, "filterable": false}
    ]',
    '[]',
    '[
        {"field": "period", "direction": "DESC"},
        {"field": "employee_name", "direction": "ASC"}
    ]',
    true,
    true
) ON CONFLICT DO NOTHING;

COMMENT ON TABLE custom_reports IS 'Custom report configurations created by users';
COMMENT ON TABLE scheduled_exports IS 'Scheduled export jobs with timing and email configuration';
COMMENT ON TABLE export_execution_logs IS 'Log of all export executions with results and timing';
COMMENT ON TABLE report_templates IS 'Predefined report templates for common use cases';