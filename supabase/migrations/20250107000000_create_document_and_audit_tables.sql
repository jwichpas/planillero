-- Create document and audit tables for Sistema de Planillas Peru
-- Migration: 20250107000000_create_document_and_audit_tables.sql
-- Task: 11.7 Create document and audit tables
-- Requirements: 7, 9, 11

-- Note: generated_documents table already exists in migration 20240101000000_create_document_tables.sql
-- Extending the existing table with additional functionality instead of recreating

-- Add additional columns to existing generated_documents table if they don't exist
DO $$ 
BEGIN
    -- Add document_subtype column if it doesn't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'document_subtype') THEN
        ALTER TABLE generated_documents ADD COLUMN document_subtype VARCHAR(50);
    END IF;

    -- Add document_title column if it doesn't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'document_title') THEN
        ALTER TABLE generated_documents ADD COLUMN document_title VARCHAR(255);
    END IF;

    -- Add document_description column if it doesn't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'document_description') THEN
        ALTER TABLE generated_documents ADD COLUMN document_description TEXT;
    END IF;

    -- Add file_path column if it doesn't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'file_path') THEN
        ALTER TABLE generated_documents ADD COLUMN file_path TEXT;
    END IF;

    -- Add file_size_bytes column if it doesn't exist (rename from file_size)
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'file_size_bytes') THEN
        -- Rename existing file_size to file_size_bytes if it exists
        IF EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'file_size') THEN
            ALTER TABLE generated_documents RENAME COLUMN file_size TO file_size_bytes;
        ELSE
            ALTER TABLE generated_documents ADD COLUMN file_size_bytes INTEGER;
        END IF;
    END IF;

    -- Add period fields if they don't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'period_year') THEN
        ALTER TABLE generated_documents ADD COLUMN period_year INTEGER;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'period_month') THEN
        ALTER TABLE generated_documents ADD COLUMN period_month INTEGER;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'period_start_date') THEN
        ALTER TABLE generated_documents ADD COLUMN period_start_date DATE;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'period_end_date') THEN
        ALTER TABLE generated_documents ADD COLUMN period_end_date DATE;
    END IF;

    -- Add generation context fields if they don't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'generated_by') THEN
        ALTER TABLE generated_documents ADD COLUMN generated_by UUID REFERENCES auth.users(id) ON DELETE SET NULL;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'generated_at') THEN
        ALTER TABLE generated_documents ADD COLUMN generated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW();
    END IF;

    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'generation_duration_ms') THEN
        ALTER TABLE generated_documents ADD COLUMN generation_duration_ms INTEGER;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'template_used') THEN
        ALTER TABLE generated_documents ADD COLUMN template_used VARCHAR(100);
    END IF;

    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'template_version') THEN
        ALTER TABLE generated_documents ADD COLUMN template_version VARCHAR(20);
    END IF;

    -- Add source_data column if it doesn't exist (extend existing metadata)
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'source_data') THEN
        ALTER TABLE generated_documents ADD COLUMN source_data JSONB DEFAULT '{}';
    END IF;

    -- Add calculation_references column if it doesn't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'calculation_references') THEN
        ALTER TABLE generated_documents ADD COLUMN calculation_references UUID[];
    END IF;

END $$;

-- Add additional constraints to generated_documents table if they don't already exist
DO $$
BEGIN
    -- Add document_hash column if it doesn't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'document_hash') THEN
        ALTER TABLE generated_documents ADD COLUMN document_hash VARCHAR(64);
    END IF;

    -- Add access_level column if it doesn't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'access_level') THEN
        ALTER TABLE generated_documents ADD COLUMN access_level VARCHAR(20) DEFAULT 'EMPLOYEE' CHECK (access_level IN ('EMPLOYEE', 'MANAGER', 'HR', 'ADMIN', 'PUBLIC'));
    END IF;

    -- Add status column if it doesn't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'status') THEN
        ALTER TABLE generated_documents ADD COLUMN status VARCHAR(20) DEFAULT 'GENERATED' CHECK (status IN ('GENERATING', 'GENERATED', 'DELIVERED', 'ARCHIVED', 'EXPIRED', 'ERROR'));
    END IF;

    -- Add delivery fields if they don't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'delivery_method') THEN
        ALTER TABLE generated_documents ADD COLUMN delivery_method VARCHAR(20) CHECK (delivery_method IN ('DOWNLOAD', 'EMAIL', 'PRINT', 'PORTAL'));
    END IF;

    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'delivered_at') THEN
        ALTER TABLE generated_documents ADD COLUMN delivered_at TIMESTAMP WITH TIME ZONE;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'delivered_to') THEN
        ALTER TABLE generated_documents ADD COLUMN delivered_to UUID REFERENCES auth.users(id) ON DELETE SET NULL;
    END IF;

    -- Add expiration fields if they don't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'expires_at') THEN
        ALTER TABLE generated_documents ADD COLUMN expires_at TIMESTAMP WITH TIME ZONE;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'retention_period_days') THEN
        ALTER TABLE generated_documents ADD COLUMN retention_period_days INTEGER DEFAULT 2555;
    END IF;

    -- Add is_confidential if it doesn't exist
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'generated_documents' AND column_name = 'is_confidential') THEN
        ALTER TABLE generated_documents ADD COLUMN is_confidential BOOLEAN DEFAULT true;
    END IF;

END $$;

-- Create audit logs table for all system operations tracking
CREATE TABLE IF NOT EXISTS audit_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID REFERENCES companies(id) ON DELETE SET NULL,
    
    -- Operation identification
    operation_type VARCHAR(50) NOT NULL CHECK (operation_type IN (
        'CREATE', 'READ', 'UPDATE', 'DELETE',
        'LOGIN', 'LOGOUT', 'PASSWORD_CHANGE',
        'CALCULATION', 'DOCUMENT_GENERATION', 'REPORT_EXPORT',
        'IMPORT', 'BULK_OPERATION',
        'SETTINGS_CHANGE', 'PERMISSION_CHANGE',
        'BACKUP', 'RESTORE'
    )),
    entity_type VARCHAR(50) NOT NULL, -- Table or entity affected
    entity_id UUID, -- ID of the affected record
    
    -- User context
    user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    user_email VARCHAR(255),
    user_role VARCHAR(50),
    
    -- Operation details
    operation_description TEXT NOT NULL,
    operation_result VARCHAR(20) DEFAULT 'SUCCESS' CHECK (operation_result IN ('SUCCESS', 'FAILURE', 'PARTIAL', 'WARNING')),
    
    -- Data changes
    old_values JSONB, -- Previous values (for updates/deletes)
    new_values JSONB, -- New values (for creates/updates)
    affected_fields TEXT[], -- List of fields that changed
    
    -- Context information
    ip_address INET,
    user_agent TEXT,
    session_id VARCHAR(255),
    request_id VARCHAR(255), -- For tracing requests across services
    
    -- Additional metadata
    metadata JSONB DEFAULT '{}',
    error_message TEXT, -- If operation failed
    duration_ms INTEGER, -- How long the operation took
    
    -- Timestamp
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CHECK (duration_ms >= 0)
);

-- Note: import_logs table is created in 20250108000000_create_import_export_tables.sql
-- This ensures proper separation of concerns and avoids duplication

-- Create user activity logs table for user action tracking
CREATE TABLE IF NOT EXISTS user_activity_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID REFERENCES companies(id) ON DELETE SET NULL,
    
    -- User identification
    user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    user_email VARCHAR(255),
    user_name VARCHAR(255),
    user_role VARCHAR(50),
    
    -- Activity details
    activity_type VARCHAR(50) NOT NULL CHECK (activity_type IN (
        'PAGE_VIEW',
        'FEATURE_ACCESS',
        'SEARCH',
        'FILTER_APPLY',
        'EXPORT',
        'PRINT',
        'CALCULATION_REQUEST',
        'REPORT_GENERATION',
        'SETTINGS_VIEW',
        'HELP_ACCESS',
        'ERROR_ENCOUNTERED'
    )),
    activity_description TEXT NOT NULL,
    
    -- Context information
    page_url TEXT,
    page_title VARCHAR(255),
    referrer_url TEXT,
    
    -- Technical details
    ip_address INET,
    user_agent TEXT,
    browser_name VARCHAR(100),
    browser_version VARCHAR(50),
    os_name VARCHAR(100),
    os_version VARCHAR(50),
    device_type VARCHAR(50), -- 'desktop', 'mobile', 'tablet'
    screen_resolution VARCHAR(20),
    
    -- Session information
    session_id VARCHAR(255),
    session_duration_ms INTEGER, -- How long the session lasted
    
    -- Performance metrics
    page_load_time_ms INTEGER,
    response_time_ms INTEGER,
    
    -- Additional data
    activity_data JSONB DEFAULT '{}', -- Additional activity-specific data
    
    -- Timestamp
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CHECK (session_duration_ms >= 0),
    CHECK (page_load_time_ms >= 0),
    CHECK (response_time_ms >= 0)
);

-- Create document access logs table for tracking document access
CREATE TABLE IF NOT EXISTS document_access_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    document_id UUID NOT NULL REFERENCES generated_documents(id) ON DELETE CASCADE,
    
    -- Access details
    accessed_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    access_type VARCHAR(20) NOT NULL CHECK (access_type IN ('VIEW', 'DOWNLOAD', 'PRINT', 'SHARE', 'DELETE')),
    access_method VARCHAR(20) CHECK (access_method IN ('WEB', 'API', 'EMAIL_LINK', 'DIRECT_LINK')),
    
    -- Context information
    ip_address INET,
    user_agent TEXT,
    referrer_url TEXT,
    
    -- Access result
    access_granted BOOLEAN DEFAULT true,
    denial_reason TEXT, -- If access was denied
    
    -- Additional metadata
    access_duration_ms INTEGER, -- How long the document was accessed
    bytes_transferred INTEGER, -- For downloads
    
    -- Timestamp
    accessed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CHECK (access_duration_ms >= 0),
    CHECK (bytes_transferred >= 0)
);

-- Create system performance logs table for monitoring
CREATE TABLE IF NOT EXISTS system_performance_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Performance metrics
    metric_type VARCHAR(50) NOT NULL CHECK (metric_type IN (
        'DATABASE_QUERY',
        'API_REQUEST',
        'CALCULATION_PERFORMANCE',
        'DOCUMENT_GENERATION',
        'IMPORT_PERFORMANCE',
        'EXPORT_PERFORMANCE',
        'SYSTEM_RESOURCE'
    )),
    metric_name VARCHAR(100) NOT NULL,
    metric_value DECIMAL(12,4) NOT NULL,
    metric_unit VARCHAR(20), -- 'ms', 'seconds', 'mb', 'percent', etc.
    
    -- Context
    operation_id VARCHAR(255), -- Reference to specific operation
    user_id UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    company_id UUID REFERENCES companies(id) ON DELETE SET NULL,
    
    -- Additional details
    details JSONB DEFAULT '{}',
    
    -- Timestamp
    recorded_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Constraints
    CHECK (metric_value >= 0)
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_generated_documents_company_id ON generated_documents(company_id);
CREATE INDEX IF NOT EXISTS idx_generated_documents_employee_id ON generated_documents(employee_id);
CREATE INDEX IF NOT EXISTS idx_generated_documents_type ON generated_documents(document_type);
CREATE INDEX IF NOT EXISTS idx_generated_documents_status ON generated_documents(status);
CREATE INDEX IF NOT EXISTS idx_generated_documents_generated_at ON generated_documents(generated_at);
CREATE INDEX IF NOT EXISTS idx_generated_documents_period ON generated_documents(period_year, period_month);
CREATE INDEX IF NOT EXISTS idx_generated_documents_expires_at ON generated_documents(expires_at);

CREATE INDEX IF NOT EXISTS idx_audit_logs_company_id ON audit_logs(company_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_user_id ON audit_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_operation_type ON audit_logs(operation_type);
CREATE INDEX IF NOT EXISTS idx_audit_logs_entity_type ON audit_logs(entity_type);
CREATE INDEX IF NOT EXISTS idx_audit_logs_entity_id ON audit_logs(entity_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_created_at ON audit_logs(created_at);
CREATE INDEX IF NOT EXISTS idx_audit_logs_operation_result ON audit_logs(operation_result);

-- Note: import_logs indexes are created in 20250108000000_create_import_export_tables.sql

CREATE INDEX IF NOT EXISTS idx_user_activity_logs_company_id ON user_activity_logs(company_id);
CREATE INDEX IF NOT EXISTS idx_user_activity_logs_user_id ON user_activity_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_user_activity_logs_activity_type ON user_activity_logs(activity_type);
CREATE INDEX IF NOT EXISTS idx_user_activity_logs_created_at ON user_activity_logs(created_at);
CREATE INDEX IF NOT EXISTS idx_user_activity_logs_session_id ON user_activity_logs(session_id);

CREATE INDEX IF NOT EXISTS idx_document_access_logs_company_id ON document_access_logs(company_id);
CREATE INDEX IF NOT EXISTS idx_document_access_logs_document_id ON document_access_logs(document_id);
CREATE INDEX IF NOT EXISTS idx_document_access_logs_accessed_by ON document_access_logs(accessed_by);
CREATE INDEX IF NOT EXISTS idx_document_access_logs_access_type ON document_access_logs(access_type);
CREATE INDEX IF NOT EXISTS idx_document_access_logs_accessed_at ON document_access_logs(accessed_at);

CREATE INDEX IF NOT EXISTS idx_system_performance_logs_metric_type ON system_performance_logs(metric_type);
CREATE INDEX IF NOT EXISTS idx_system_performance_logs_metric_name ON system_performance_logs(metric_name);
CREATE INDEX IF NOT EXISTS idx_system_performance_logs_recorded_at ON system_performance_logs(recorded_at);
CREATE INDEX IF NOT EXISTS idx_system_performance_logs_company_id ON system_performance_logs(company_id);
CREATE INDEX IF NOT EXISTS idx_system_performance_logs_user_id ON system_performance_logs(user_id);

-- Enable Row Level Security (RLS)
ALTER TABLE generated_documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_logs ENABLE ROW LEVEL SECURITY;
-- Note: import_logs RLS is enabled in 20250108000000_create_import_export_tables.sql
ALTER TABLE user_activity_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE document_access_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE system_performance_logs ENABLE ROW LEVEL SECURITY;

-- RLS Policies for generated documents
-- Note: "Users can view documents for their companies" policy is created in 20250102000001_add_missing_constraints_and_policies.sql

CREATE POLICY "Users can view their own employee documents" ON generated_documents
    FOR SELECT USING (
        employee_id IN (
            SELECT id FROM employees 
            WHERE company_id IN (
                SELECT company_id FROM company_users 
                WHERE user_id = auth.uid() AND is_active = true
            )
        )
    );

CREATE POLICY "HR and admins can manage all company documents" ON generated_documents
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

CREATE POLICY "System can insert documents" ON generated_documents
    FOR INSERT WITH CHECK (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

-- RLS Policies for audit logs
CREATE POLICY "Company users can view audit logs for their companies" ON audit_logs
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN')
        )
    );

CREATE POLICY "System can insert audit logs" ON audit_logs
    FOR INSERT WITH CHECK (true); -- System needs to log everything

-- Note: import_logs RLS policies are created in 20250108000000_create_import_export_tables.sql

-- RLS Policies for user activity logs
CREATE POLICY "Admins can view user activity logs" ON user_activity_logs
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN')
        )
    );

CREATE POLICY "Users can view their own activity logs" ON user_activity_logs
    FOR SELECT USING (user_id = auth.uid());

CREATE POLICY "System can insert user activity logs" ON user_activity_logs
    FOR INSERT WITH CHECK (true); -- System needs to log all activity

-- RLS Policies for document access logs
CREATE POLICY "Users can view document access logs for their companies" ON document_access_logs
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

CREATE POLICY "System can insert document access logs" ON document_access_logs
    FOR INSERT WITH CHECK (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

-- RLS Policies for system performance logs
CREATE POLICY "Only system admins can view performance logs" ON system_performance_logs
    FOR SELECT USING (
        EXISTS (
            SELECT 1 FROM company_users 
            WHERE user_id = auth.uid() AND role = 'OWNER'
        )
    );

CREATE POLICY "System can insert performance logs" ON system_performance_logs
    FOR INSERT WITH CHECK (true); -- System needs to log performance metrics

-- Create triggers for updated_at columns
CREATE TRIGGER update_generated_documents_updated_at 
    BEFORE UPDATE ON generated_documents 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Note: import_logs trigger is created in 20250108000000_create_import_export_tables.sql

-- Create function to log audit events
CREATE OR REPLACE FUNCTION log_audit_event(
    p_company_id UUID,
    p_operation_type VARCHAR(50),
    p_entity_type VARCHAR(50),
    p_entity_id UUID,
    p_operation_description TEXT,
    p_old_values JSONB DEFAULT NULL,
    p_new_values JSONB DEFAULT NULL,
    p_affected_fields TEXT[] DEFAULT NULL,
    p_metadata JSONB DEFAULT '{}'
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    audit_id UUID;
    current_user_email TEXT;
    current_user_role TEXT;
BEGIN
    -- Get current user information
    SELECT email INTO current_user_email FROM auth.users WHERE id = auth.uid();
    
    SELECT role INTO current_user_role 
    FROM company_users 
    WHERE user_id = auth.uid() AND company_id = p_company_id AND is_active = true
    LIMIT 1;
    
    -- Insert audit log
    INSERT INTO audit_logs (
        company_id,
        operation_type,
        entity_type,
        entity_id,
        user_id,
        user_email,
        user_role,
        operation_description,
        old_values,
        new_values,
        affected_fields,
        metadata
    ) VALUES (
        p_company_id,
        p_operation_type,
        p_entity_type,
        p_entity_id,
        auth.uid(),
        current_user_email,
        current_user_role,
        p_operation_description,
        p_old_values,
        p_new_values,
        p_affected_fields,
        p_metadata
    ) RETURNING id INTO audit_id;
    
    RETURN audit_id;
END;
$$;

-- Create function to log user activity
CREATE OR REPLACE FUNCTION log_user_activity(
    p_company_id UUID,
    p_activity_type VARCHAR(50),
    p_activity_description TEXT,
    p_page_url TEXT DEFAULT NULL,
    p_page_title VARCHAR(255) DEFAULT NULL,
    p_activity_data JSONB DEFAULT '{}'
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    activity_id UUID;
    current_user_email TEXT;
    current_user_name TEXT;
    current_user_role TEXT;
BEGIN
    -- Get current user information
    SELECT email INTO current_user_email FROM auth.users WHERE id = auth.uid();
    
    SELECT role INTO current_user_role 
    FROM company_users 
    WHERE user_id = auth.uid() AND company_id = p_company_id AND is_active = true
    LIMIT 1;
    
    -- Get user name from employees table if available
    SELECT CONCAT(first_name, ' ', last_name) INTO current_user_name
    FROM employees 
    WHERE user_id = auth.uid() AND company_id = p_company_id
    LIMIT 1;
    
    -- Insert activity log
    INSERT INTO user_activity_logs (
        company_id,
        user_id,
        user_email,
        user_name,
        user_role,
        activity_type,
        activity_description,
        page_url,
        page_title,
        activity_data
    ) VALUES (
        p_company_id,
        auth.uid(),
        current_user_email,
        current_user_name,
        current_user_role,
        p_activity_type,
        p_activity_description,
        p_page_url,
        p_page_title,
        p_activity_data
    ) RETURNING id INTO activity_id;
    
    RETURN activity_id;
END;
$$;

-- Create function to log document access
CREATE OR REPLACE FUNCTION log_document_access(
    p_document_id UUID,
    p_access_type VARCHAR(20),
    p_access_method VARCHAR(20) DEFAULT 'WEB',
    p_access_duration_ms INTEGER DEFAULT NULL,
    p_bytes_transferred INTEGER DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    access_log_id UUID;
    doc_company_id UUID;
BEGIN
    -- Get company_id from document
    SELECT company_id INTO doc_company_id 
    FROM generated_documents 
    WHERE id = p_document_id;
    
    -- Insert document access log
    INSERT INTO document_access_logs (
        company_id,
        document_id,
        accessed_by,
        access_type,
        access_method,
        access_duration_ms,
        bytes_transferred
    ) VALUES (
        doc_company_id,
        p_document_id,
        auth.uid(),
        p_access_type,
        p_access_method,
        p_access_duration_ms,
        p_bytes_transferred
    ) RETURNING id INTO access_log_id;
    
    RETURN access_log_id;
END;
$$;

-- Note: create_import_log and update_import_log_results functions are created in 20250108000000_create_import_export_tables.sql

-- Create function to generate document
CREATE OR REPLACE FUNCTION create_generated_document(
    p_company_id UUID,
    p_employee_id UUID,
    p_document_type VARCHAR(50),
    p_document_title VARCHAR(255),
    p_file_name VARCHAR(255),
    p_file_path TEXT,
    p_file_size_bytes INTEGER,
    p_period_year INTEGER DEFAULT NULL,
    p_period_month INTEGER DEFAULT NULL,
    p_source_data JSONB DEFAULT '{}',
    p_template_used VARCHAR(100) DEFAULT NULL,
    p_document_hash VARCHAR(64) DEFAULT NULL
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    document_id UUID;
BEGIN
    INSERT INTO generated_documents (
        company_id,
        employee_id,
        document_type,
        document_title,
        file_name,
        file_path,
        file_size_bytes,
        period_year,
        period_month,
        source_data,
        generated_by,
        template_used,
        document_hash,
        expires_at
    ) VALUES (
        p_company_id,
        p_employee_id,
        p_document_type,
        p_document_title,
        p_file_name,
        p_file_path,
        p_file_size_bytes,
        p_period_year,
        p_period_month,
        p_source_data,
        auth.uid(),
        p_template_used,
        p_document_hash,
        NOW() + INTERVAL '7 years' -- Default 7 year retention
    ) RETURNING id INTO document_id;
    
    RETURN document_id;
END;
$$;

-- Create function to log performance metrics
CREATE OR REPLACE FUNCTION log_performance_metric(
    p_metric_type VARCHAR(50),
    p_metric_name VARCHAR(100),
    p_metric_value DECIMAL(12,4),
    p_metric_unit VARCHAR(20),
    p_operation_id VARCHAR(255) DEFAULT NULL,
    p_company_id UUID DEFAULT NULL,
    p_details JSONB DEFAULT '{}'
)
RETURNS UUID
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    log_id UUID;
BEGIN
    INSERT INTO system_performance_logs (
        metric_type,
        metric_name,
        metric_value,
        metric_unit,
        operation_id,
        user_id,
        company_id,
        details
    ) VALUES (
        p_metric_type,
        p_metric_name,
        p_metric_value,
        p_metric_unit,
        p_operation_id,
        auth.uid(),
        p_company_id,
        p_details
    ) RETURNING id INTO log_id;
    
    RETURN log_id;
END;
$$;

-- Create function to clean up expired documents
CREATE OR REPLACE FUNCTION cleanup_expired_documents()
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    deleted_count INTEGER;
BEGIN
    -- Update status of expired documents
    UPDATE generated_documents 
    SET status = 'EXPIRED', updated_at = NOW()
    WHERE expires_at < NOW() AND status != 'EXPIRED';
    
    GET DIAGNOSTICS deleted_count = ROW_COUNT;
    
    -- Log the cleanup operation
    INSERT INTO audit_logs (
        operation_type,
        entity_type,
        operation_description,
        operation_result,
        metadata
    ) VALUES (
        'DELETE',
        'generated_documents',
        'Automated cleanup of expired documents',
        'SUCCESS',
        jsonb_build_object('expired_documents_count', deleted_count)
    );
    
    RETURN deleted_count;
END;
$$;

-- Create function to get audit trail for entity
CREATE OR REPLACE FUNCTION get_entity_audit_trail(
    p_entity_type VARCHAR(50),
    p_entity_id UUID,
    p_company_id UUID
)
RETURNS TABLE (
    operation_type VARCHAR(50),
    operation_description TEXT,
    user_email VARCHAR(255),
    user_role VARCHAR(50),
    old_values JSONB,
    new_values JSONB,
    created_at TIMESTAMP WITH TIME ZONE
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    RETURN QUERY
    SELECT 
        al.operation_type,
        al.operation_description,
        al.user_email,
        al.user_role,
        al.old_values,
        al.new_values,
        al.created_at
    FROM audit_logs al
    WHERE al.entity_type = p_entity_type
    AND al.entity_id = p_entity_id
    AND al.company_id = p_company_id
    ORDER BY al.created_at DESC;
END;
$$;

-- Grant necessary permissions
GRANT SELECT, INSERT, UPDATE ON generated_documents TO authenticated;
GRANT SELECT ON audit_logs TO authenticated;
-- Note: import_logs permissions are granted in 20250108000000_create_import_export_tables.sql
GRANT SELECT ON user_activity_logs TO authenticated;
GRANT SELECT, INSERT ON document_access_logs TO authenticated;
GRANT SELECT ON system_performance_logs TO authenticated;

-- Grant execute permissions on functions
GRANT EXECUTE ON FUNCTION log_audit_event(UUID, VARCHAR(50), VARCHAR(50), UUID, TEXT, JSONB, JSONB, TEXT[], JSONB) TO authenticated;
GRANT EXECUTE ON FUNCTION log_user_activity(UUID, VARCHAR(50), TEXT, TEXT, VARCHAR(255), JSONB) TO authenticated;
GRANT EXECUTE ON FUNCTION log_document_access(UUID, VARCHAR(20), VARCHAR(20), INTEGER, INTEGER) TO authenticated;
-- Note: import_logs function permissions are granted in 20250108000000_create_import_export_tables.sql
GRANT EXECUTE ON FUNCTION create_generated_document(UUID, UUID, VARCHAR(50), VARCHAR(255), VARCHAR(255), TEXT, INTEGER, INTEGER, INTEGER, JSONB, VARCHAR(100), VARCHAR(64)) TO authenticated;
GRANT EXECUTE ON FUNCTION log_performance_metric(VARCHAR(50), VARCHAR(100), DECIMAL(12,4), VARCHAR(20), VARCHAR(255), UUID, JSONB) TO authenticated;
GRANT EXECUTE ON FUNCTION cleanup_expired_documents() TO authenticated;
GRANT EXECUTE ON FUNCTION get_entity_audit_trail(VARCHAR(50), UUID, UUID) TO authenticated;

-- Add comments for documentation
COMMENT ON TABLE generated_documents IS 'Almacena todos los documentos PDF generados (boletas, certificados, reportes) con control de acceso y auditoría';
COMMENT ON TABLE audit_logs IS 'Registro completo de auditoría para todas las operaciones del sistema';
-- Note: import_logs table comments are in 20250108000000_create_import_export_tables.sql
COMMENT ON TABLE user_activity_logs IS 'Registro de actividad de usuarios para análisis de uso y seguridad';
COMMENT ON TABLE document_access_logs IS 'Registro de acceso a documentos para cumplimiento y seguridad';
COMMENT ON TABLE system_performance_logs IS 'Métricas de rendimiento del sistema para monitoreo y optimización';

COMMENT ON FUNCTION log_audit_event(UUID, VARCHAR(50), VARCHAR(50), UUID, TEXT, JSONB, JSONB, TEXT[], JSONB) IS 'Registra eventos de auditoría con contexto completo del usuario y operación';
COMMENT ON FUNCTION log_user_activity(UUID, VARCHAR(50), TEXT, TEXT, VARCHAR(255), JSONB) IS 'Registra actividad de usuarios para análisis de comportamiento';
COMMENT ON FUNCTION log_document_access(UUID, VARCHAR(20), VARCHAR(20), INTEGER, INTEGER) IS 'Registra acceso a documentos para auditoría de seguridad';
-- Note: import_logs function comments are in 20250108000000_create_import_export_tables.sql
COMMENT ON FUNCTION create_generated_document(UUID, UUID, VARCHAR(50), VARCHAR(255), VARCHAR(255), TEXT, INTEGER, INTEGER, INTEGER, JSONB, VARCHAR(100), VARCHAR(64)) IS 'Crea registro de documento generado con metadatos completos';
COMMENT ON FUNCTION log_performance_metric(VARCHAR(50), VARCHAR(100), DECIMAL(12,4), VARCHAR(20), VARCHAR(255), UUID, JSONB) IS 'Registra métricas de rendimiento para monitoreo del sistema';
COMMENT ON FUNCTION cleanup_expired_documents() IS 'Limpia documentos expirados según políticas de retención';
COMMENT ON FUNCTION get_entity_audit_trail(VARCHAR(50), UUID, UUID) IS 'Obtiene historial completo de auditoría para una entidad específica';

-- Create sample audit trigger for employees table (example)
CREATE OR REPLACE FUNCTION audit_employees_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        PERFORM log_audit_event(
            NEW.company_id,
            'CREATE',
            'employees',
            NEW.id,
            'Employee created: ' || NEW.first_name || ' ' || NEW.last_name,
            NULL,
            to_jsonb(NEW),
            NULL,
            jsonb_build_object('trigger', 'audit_employees_changes')
        );
        RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
        PERFORM log_audit_event(
            NEW.company_id,
            'UPDATE',
            'employees',
            NEW.id,
            'Employee updated: ' || NEW.first_name || ' ' || NEW.last_name,
            to_jsonb(OLD),
            to_jsonb(NEW),
            ARRAY(
                SELECT key FROM jsonb_each(to_jsonb(NEW)) 
                WHERE to_jsonb(NEW) ->> key IS DISTINCT FROM to_jsonb(OLD) ->> key
            ),
            jsonb_build_object('trigger', 'audit_employees_changes')
        );
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        PERFORM log_audit_event(
            OLD.company_id,
            'DELETE',
            'employees',
            OLD.id,
            'Employee deleted: ' || OLD.first_name || ' ' || OLD.last_name,
            to_jsonb(OLD),
            NULL,
            NULL,
            jsonb_build_object('trigger', 'audit_employees_changes')
        );
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$;

-- Apply audit trigger to employees table
DROP TRIGGER IF EXISTS trigger_audit_employees ON employees;
CREATE TRIGGER trigger_audit_employees
    AFTER INSERT OR UPDATE OR DELETE ON employees
    FOR EACH ROW EXECUTE FUNCTION audit_employees_changes();

-- Create sample performance logging for payroll calculations
CREATE OR REPLACE FUNCTION log_payroll_calculation_performance()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    calculation_duration DECIMAL(12,4);
BEGIN
    IF TG_OP = 'INSERT' THEN
        -- Log payroll calculation performance
        PERFORM log_performance_metric(
            'CALCULATION_PERFORMANCE',
            'payroll_calculation_created',
            1,
            'count',
            NEW.id::text,
            NEW.company_id,
            jsonb_build_object(
                'employee_id', NEW.employee_id,
                'period_year', NEW.period_year,
                'period_month', NEW.period_month,
                'gross_salary', NEW.gross_salary,
                'net_salary', NEW.net_salary
            )
        );
    END IF;
    RETURN COALESCE(NEW, OLD);
END;
$$;

-- Apply performance logging to payroll_calculations table
DROP TRIGGER IF EXISTS trigger_log_payroll_performance ON payroll_calculations;
CREATE TRIGGER trigger_log_payroll_performance
    AFTER INSERT ON payroll_calculations
    FOR EACH ROW EXECUTE FUNCTION log_payroll_calculation_performance();

-- Create view for document statistics
CREATE OR REPLACE VIEW document_statistics AS
SELECT 
    company_id,
    document_type,
    COUNT(*) as total_documents,
    COUNT(CASE WHEN status = 'GENERATED' THEN 1 END) as generated_count,
    COUNT(CASE WHEN status = 'DELIVERED' THEN 1 END) as delivered_count,
    COUNT(CASE WHEN status = 'EXPIRED' THEN 1 END) as expired_count,
    AVG(file_size_bytes) as avg_file_size,
    SUM(file_size_bytes) as total_file_size,
    MIN(generated_at) as first_generated,
    MAX(generated_at) as last_generated
FROM generated_documents
GROUP BY company_id, document_type;

-- Note: import_statistics view is created in 20250108000000_create_import_export_tables.sql

-- Create view for user activity summary
CREATE OR REPLACE VIEW user_activity_summary AS
SELECT 
    company_id,
    user_id,
    user_email,
    activity_type,
    COUNT(*) as activity_count,
    MIN(created_at) as first_activity,
    MAX(created_at) as last_activity,
    COUNT(DISTINCT DATE(created_at)) as active_days
FROM user_activity_logs
WHERE created_at >= NOW() - INTERVAL '30 days'
GROUP BY company_id, user_id, user_email, activity_type;

-- Grant permissions on views
GRANT SELECT ON document_statistics TO authenticated;
GRANT SELECT ON user_activity_summary TO authenticated;

-- Add RLS to views
ALTER VIEW document_statistics SET (security_barrier = true);
ALTER VIEW user_activity_summary SET (security_barrier = true);

-- Create scheduled job function for cleanup (to be called by cron)
CREATE OR REPLACE FUNCTION scheduled_cleanup_job()
RETURNS TEXT
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
    expired_docs INTEGER;
    old_logs INTEGER;
    result_text TEXT;
BEGIN
    -- Clean up expired documents
    SELECT cleanup_expired_documents() INTO expired_docs;
    
    -- Clean up old audit logs (keep 2 years)
    DELETE FROM audit_logs 
    WHERE created_at < NOW() - INTERVAL '2 years';
    GET DIAGNOSTICS old_logs = ROW_COUNT;
    
    -- Clean up old user activity logs (keep 1 year)
    DELETE FROM user_activity_logs 
    WHERE created_at < NOW() - INTERVAL '1 year';
    
    -- Clean up old performance logs (keep 6 months)
    DELETE FROM system_performance_logs 
    WHERE recorded_at < NOW() - INTERVAL '6 months';
    
    result_text := format(
        'Cleanup completed: %s expired documents, %s old audit logs removed',
        expired_docs, old_logs
    );
    
    -- Log the cleanup operation
    PERFORM log_audit_event(
        NULL,
        'SYSTEM_MAINTENANCE',
        'system_cleanup',
        NULL,
        result_text,
        NULL,
        NULL,
        NULL,
        jsonb_build_object(
            'expired_documents', expired_docs,
            'old_audit_logs', old_logs,
            'cleanup_date', NOW()
        )
    );
    
    RETURN result_text;
END;
$$;

COMMENT ON FUNCTION scheduled_cleanup_job() IS 'Trabajo programado para limpieza automática de datos antiguos y expirados';

-- ==========================================
-- BRANDING AND TEMPLATE ENHANCEMENTS
-- ==========================================

-- Create company branding table
CREATE TABLE IF NOT EXISTS company_branding (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    logo TEXT,
    primary_color VARCHAR(7) DEFAULT '#2563eb',
    secondary_color VARCHAR(7) DEFAULT '#1e40af',
    accent_color VARCHAR(7) DEFAULT '#f3f4f6',
    font_family VARCHAR(255) DEFAULT '''Arial'', ''Helvetica'', sans-serif',
    watermark VARCHAR(255),
    header_style VARCHAR(20) DEFAULT 'standard' CHECK (header_style IN ('minimal', 'standard', 'detailed')),
    footer_text TEXT,
    custom_css TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(company_id)
);

-- Add indexes for company branding
CREATE INDEX IF NOT EXISTS idx_company_branding_company_id ON company_branding(company_id);

-- Enable RLS for company branding
ALTER TABLE company_branding ENABLE ROW LEVEL SECURITY;

-- RLS Policies for company_branding
CREATE POLICY "Users can view branding for their companies" ON company_branding
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "Users can manage branding for their companies" ON company_branding
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN')
        )
    );

-- Add updated_at trigger for company_branding
CREATE TRIGGER update_company_branding_updated_at 
    BEFORE UPDATE ON company_branding 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Extend document_history table with additional metadata
DO $$ 
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                   WHERE table_name = 'document_history' AND column_name = 'metadata') THEN
        ALTER TABLE document_history ADD COLUMN metadata JSONB DEFAULT '{}';
    END IF;
END $$;

-- Add more indexes for better performance on document_history
CREATE INDEX IF NOT EXISTS idx_document_history_metadata ON document_history USING GIN (metadata);
CREATE INDEX IF NOT EXISTS idx_document_history_company_document ON document_history(document_id, performed_at);

-- Create document templates with default templates
INSERT INTO document_templates (name, type, template, styles, is_active, company_id) VALUES
(
    'Boleta de Pago Estándar',
    'PAYSLIP',
    '<!-- Default Payslip Template -->
    <!DOCTYPE html>
    <html lang="es">
    <head>
        <meta charset="UTF-8">
        <title>Boleta de Pago</title>
        <style>
            /* Default payslip styles */
            body { font-family: Arial, sans-serif; font-size: 12px; }
            .header { border-bottom: 2px solid #2563eb; margin-bottom: 20px; }
            .company-name { color: #2563eb; font-size: 18px; font-weight: bold; }
            .document-title { color: #2563eb; font-size: 20px; font-weight: bold; }
        </style>
    </head>
    <body>
        <div class="header">
            <h1 class="company-name">{{company_business_name}}</h1>
            <h2 class="document-title">BOLETA DE PAGO</h2>
        </div>
        <div class="employee-info">
            <p><strong>Empleado:</strong> {{employee_name}}</p>
            <p><strong>Documento:</strong> {{employee_document_number}}</p>
            <p><strong>Período:</strong> {{period_month_name}} {{period_year}}</p>
        </div>
        <div class="payroll-details">
            <h3>INGRESOS</h3>
            <p>Sueldo Básico: {{basic_salary}}</p>
            <p><strong>Total Ingresos: {{total_earnings}}</strong></p>
            
            <h3>DESCUENTOS</h3>
            <p><strong>Total Descuentos: {{total_deductions}}</strong></p>
            
            <h3>NETO A PAGAR: {{net_salary}}</h3>
        </div>
    </body>
    </html>',
    'body { margin: 20px; }',
    true,
    NULL -- Global template
),
(
    'Cálculo CTS Estándar',
    'CTS_CALCULATION',
    '<!-- Default CTS Template -->
    <!DOCTYPE html>
    <html lang="es">
    <head>
        <meta charset="UTF-8">
        <title>Cálculo CTS</title>
        <style>
            body { font-family: Arial, sans-serif; font-size: 12px; }
            .header { border-bottom: 2px solid #059669; margin-bottom: 20px; }
            .company-name { color: #059669; font-size: 18px; font-weight: bold; }
            .document-title { color: #059669; font-size: 20px; font-weight: bold; }
        </style>
    </head>
    <body>
        <div class="header">
            <h1 class="company-name">{{company_business_name}}</h1>
            <h2 class="document-title">CÁLCULO DE CTS</h2>
        </div>
        <div class="employee-info">
            <p><strong>Empleado:</strong> {{employee_name}}</p>
            <p><strong>Período:</strong> {{semester_text}} {{period_year}}</p>
        </div>
        <div class="calculation-details">
            <h3>CÁLCULO</h3>
            <p>Sueldo Básico: {{basic_salary}}</p>
            <p>Asignación Familiar: {{assignacion_familiar}}</p>
            <p>1/6 Gratificación: {{gratification_sixth}}</p>
            <p><strong>Remuneración Computable: {{computed_salary}}</strong></p>
            <p><strong>Meses Trabajados: {{months_worked}}</strong></p>
            <p><strong>IMPORTE CTS: {{cts_amount}}</strong></p>
        </div>
    </body>
    </html>',
    'body { margin: 20px; }',
    true,
    NULL -- Global template
),
(
    'Gratificación Estándar',
    'GRATIFICATION_CALCULATION',
    '<!-- Default Gratification Template -->
    <!DOCTYPE html>
    <html lang="es">
    <head>
        <meta charset="UTF-8">
        <title>Gratificación</title>
        <style>
            body { font-family: Arial, sans-serif; font-size: 12px; }
            .header { border-bottom: 2px solid #dc2626; margin-bottom: 20px; }
            .company-name { color: #dc2626; font-size: 18px; font-weight: bold; }
            .document-title { color: #dc2626; font-size: 20px; font-weight: bold; }
        </style>
    </head>
    <body>
        <div class="header">
            <h1 class="company-name">{{company_business_name}}</h1>
            <h2 class="document-title">GRATIFICACIÓN</h2>
        </div>
        <div class="employee-info">
            <p><strong>Empleado:</strong> {{employee_name}}</p>
            <p><strong>Período:</strong> {{period_type}} {{period_year}}</p>
        </div>
        <div class="calculation-details">
            <h3>CÁLCULO</h3>
            <p>Remuneración Computable: {{computed_salary}}</p>
            <p>Meses Trabajados: {{months_worked}}</p>
            <p><strong>GRATIFICACIÓN BRUTA: {{gratification_amount}}</strong></p>
            <p>Descuentos: {{total_deductions}}</p>
            <p><strong>GRATIFICACIÓN NETA: {{net_amount}}</strong></p>
        </div>
    </body>
    </html>',
    'body { margin: 20px; }',
    true,
    NULL -- Global template
),
(
    'Liquidación Estándar',
    'LIQUIDATION',
    '<!-- Default Liquidation Template -->
    <!DOCTYPE html>
    <html lang="es">
    <head>
        <meta charset="UTF-8">
        <title>Liquidación de Beneficios</title>
        <style>
            body { font-family: Arial, sans-serif; font-size: 12px; }
            .header { border-bottom: 2px solid #7c3aed; margin-bottom: 20px; }
            .company-name { color: #7c3aed; font-size: 18px; font-weight: bold; }
            .document-title { color: #7c3aed; font-size: 20px; font-weight: bold; }
        </style>
    </head>
    <body>
        <div class="header">
            <h1 class="company-name">{{company_business_name}}</h1>
            <h2 class="document-title">LIQUIDACIÓN DE BENEFICIOS SOCIALES</h2>
        </div>
        <div class="employee-info">
            <p><strong>Empleado:</strong> {{employee_name}}</p>
            <p><strong>Fecha de Cese:</strong> {{termination_date}}</p>
            <p><strong>Motivo:</strong> {{termination_reason}}</p>
        </div>
        <div class="calculation-details">
            <h3>BENEFICIOS</h3>
            <p>Vacaciones: {{vacation_pay}}</p>
            <p>Gratificación Trunca: {{truncated_gratification}}</p>
            <p>CTS: {{cts_amount}}</p>
            <p><strong>Total Beneficios: {{total_benefits}}</strong></p>
            <p>Descuentos: {{deductions}}</p>
            <p><strong>NETO A PAGAR: {{net_amount}}</strong></p>
        </div>
    </body>
    </html>',
    'body { margin: 20px; }',
    true,
    NULL -- Global template
);

-- Create function to get company documents with branding
CREATE OR REPLACE FUNCTION get_company_documents_with_branding(company_uuid UUID)
RETURNS TABLE (
    document_id UUID,
    document_type VARCHAR(50),
    file_name VARCHAR(255),
    file_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE,
    branding_primary_color VARCHAR(7),
    branding_logo TEXT
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        gd.id as document_id,
        gd.document_type,
        gd.file_name,
        gd.file_url,
        gd.created_at,
        COALESCE(cb.primary_color, '#2563eb') as branding_primary_color,
        cb.logo as branding_logo
    FROM generated_documents gd
    LEFT JOIN company_branding cb ON cb.company_id = gd.company_id
    WHERE gd.company_id = company_uuid
    ORDER BY gd.created_at DESC;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create function to get document statistics
CREATE OR REPLACE FUNCTION get_document_statistics(company_uuid UUID, days_back INTEGER DEFAULT 30)
RETURNS TABLE (
    total_documents BIGINT,
    documents_this_period BIGINT,
    total_views BIGINT,
    total_downloads BIGINT,
    most_viewed_document VARCHAR(255),
    most_downloaded_document VARCHAR(255)
) AS $$
BEGIN
    RETURN QUERY
    WITH period_start AS (
        SELECT NOW() - INTERVAL '1 day' * days_back as start_date
    ),
    doc_stats AS (
        SELECT 
            gd.id,
            gd.file_name,
            COUNT(CASE WHEN dh.action = 'VIEWED' THEN 1 END) as view_count,
            COUNT(CASE WHEN dh.action = 'DOWNLOADED' THEN 1 END) as download_count
        FROM generated_documents gd
        LEFT JOIN document_history dh ON dh.document_id = gd.id
        WHERE gd.company_id = company_uuid
        GROUP BY gd.id, gd.file_name
    )
    SELECT 
        (SELECT COUNT(*) FROM generated_documents WHERE company_id = company_uuid) as total_documents,
        (SELECT COUNT(*) FROM generated_documents WHERE company_id = company_uuid AND created_at >= (SELECT start_date FROM period_start)) as documents_this_period,
        (SELECT COALESCE(SUM(view_count), 0) FROM doc_stats) as total_views,
        (SELECT COALESCE(SUM(download_count), 0) FROM doc_stats) as total_downloads,
        (SELECT file_name FROM doc_stats ORDER BY view_count DESC LIMIT 1) as most_viewed_document,
        (SELECT file_name FROM doc_stats ORDER BY download_count DESC LIMIT 1) as most_downloaded_document;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ==========================================
-- DOCUMENT CONSTRAINTS AND POLICIES
-- ==========================================

-- Add foreign key constraints to document tables
ALTER TABLE document_templates 
ADD CONSTRAINT document_templates_company_fk 
FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE;

ALTER TABLE generated_documents 
ADD CONSTRAINT generated_documents_company_fk 
FOREIGN KEY (company_id) REFERENCES companies(id) ON DELETE CASCADE;

ALTER TABLE generated_documents 
ADD CONSTRAINT generated_documents_employee_fk 
FOREIGN KEY (employee_id) REFERENCES employees(id) ON DELETE SET NULL;

ALTER TABLE document_history 
ADD CONSTRAINT document_history_document_fk 
FOREIGN KEY (document_id) REFERENCES generated_documents(id) ON DELETE CASCADE;

-- Add missing indexes for JSONB fields (if not already created in branding section)
CREATE INDEX IF NOT EXISTS idx_generated_documents_metadata_alt ON generated_documents USING GIN (metadata);
CREATE INDEX IF NOT EXISTS idx_generated_documents_signature_data ON generated_documents USING GIN (signature_data) WHERE signature_data IS NOT NULL;

-- Add indexes for document templates
CREATE INDEX IF NOT EXISTS idx_document_templates_company_type ON document_templates(company_id, type) WHERE company_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_document_templates_global ON document_templates(type, is_active) WHERE company_id IS NULL;

-- Add indexes for generated documents with better performance
CREATE INDEX IF NOT EXISTS idx_generated_documents_company_type_date ON generated_documents(company_id, document_type, created_at);
CREATE INDEX IF NOT EXISTS idx_generated_documents_employee_type ON generated_documents(employee_id, document_type) WHERE employee_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_generated_documents_created_by_date ON generated_documents(created_by, created_at);

-- Add RLS policies for document_templates
CREATE POLICY "Users can view templates for their companies" ON document_templates
    FOR SELECT USING (
        company_id IS NULL OR -- Global templates
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "Admins can manage templates for their companies" ON document_templates
    FOR ALL USING (
        company_id IS NULL AND EXISTS (
            SELECT 1 FROM company_users 
            WHERE user_id = auth.uid() AND role = 'OWNER'
        ) OR
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN')
        )
    );

-- Add RLS policies for generated_documents
CREATE POLICY "Users can view documents for their companies" ON generated_documents
    FOR SELECT USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

CREATE POLICY "Users can create documents for their companies" ON generated_documents
    FOR INSERT WITH CHECK (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER', 'HR_ASSISTANT')
        )
        AND created_by = auth.uid()
    );

CREATE POLICY "Users can update documents for their companies" ON generated_documents
    FOR UPDATE USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN', 'HR_MANAGER')
        )
    );

CREATE POLICY "Admins can delete documents for their companies" ON generated_documents
    FOR DELETE USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
            AND role IN ('OWNER', 'ADMIN')
        )
    );

-- Add RLS policies for document_history
CREATE POLICY "Users can view document history for their companies" ON document_history
    FOR SELECT USING (
        document_id IN (
            SELECT id FROM generated_documents
            WHERE company_id IN (
                SELECT company_id FROM company_users 
                WHERE user_id = auth.uid() AND is_active = true
            )
        )
    );

CREATE POLICY "System can insert document history" ON document_history
    FOR INSERT WITH CHECK (
        document_id IN (
            SELECT id FROM generated_documents
            WHERE company_id IN (
                SELECT company_id FROM company_users 
                WHERE user_id = auth.uid() AND is_active = true
            )
        )
    );

-- Add comments for the new constraints
COMMENT ON CONSTRAINT document_templates_company_fk ON document_templates IS 'Links document templates to companies for multi-tenancy';
COMMENT ON CONSTRAINT generated_documents_company_fk ON generated_documents IS 'Ensures documents belong to valid companies';
COMMENT ON CONSTRAINT generated_documents_employee_fk ON generated_documents IS 'Links documents to employees, allows NULL for company-wide documents';
COMMENT ON CONSTRAINT document_history_document_fk ON document_history IS 'Links audit trail to generated documents';