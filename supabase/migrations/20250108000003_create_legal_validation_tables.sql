-- Create legal validation and compliance tables
-- Migration: 20250108000002_create_legal_validation_tables.sql
-- Task: 13.1 Create comprehensive legal validation system

-- ============================================================================
-- COMPLIANCE REPORTS TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS compliance_reports (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    
    -- Report metadata
    report_type VARCHAR(20) NOT NULL CHECK (report_type IN ('PAYROLL', 'BENEFITS', 'ATTENDANCE', 'GENERAL')),
    period_start DATE NOT NULL,
    period_end DATE NOT NULL,
    
    -- Validation metrics
    total_validations INTEGER NOT NULL DEFAULT 0,
    passed_validations INTEGER NOT NULL DEFAULT 0,
    failed_validations INTEGER NOT NULL DEFAULT 0,
    warnings_count INTEGER NOT NULL DEFAULT 0,
    
    -- Validation results
    violations JSONB NOT NULL DEFAULT '[]',
    warnings JSONB NOT NULL DEFAULT '[]',
    audit_trail JSONB NOT NULL DEFAULT '[]',
    
    -- Metadata
    generated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    generated_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- LEGAL PARAMETER NOTIFICATIONS TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS legal_parameter_notifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Parameter change details
    parameter_key VARCHAR(50) NOT NULL,
    old_value DECIMAL(15,4) NOT NULL,
    new_value DECIMAL(15,4) NOT NULL,
    effective_date DATE NOT NULL,
    
    -- Impact assessment
    affected_calculations TEXT[] NOT NULL DEFAULT '{}',
    impact_description TEXT,
    
    -- Notification status
    notification_sent BOOLEAN NOT NULL DEFAULT FALSE,
    acknowledged_at TIMESTAMP WITH TIME ZONE,
    acknowledged_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- VALIDATION AUDIT LOG TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS validation_audit_log (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    
    -- Validation context
    entity_type VARCHAR(50) NOT NULL,
    entity_id UUID NOT NULL,
    validation_type VARCHAR(50) NOT NULL,
    
    -- Validation results
    is_valid BOOLEAN NOT NULL,
    errors JSONB NOT NULL DEFAULT '[]',
    warnings JSONB NOT NULL DEFAULT '[]',
    
    -- Context data
    validation_context JSONB NOT NULL DEFAULT '{}',
    legal_parameters_used JSONB NOT NULL DEFAULT '{}',
    validation_rules_applied JSONB NOT NULL DEFAULT '[]',
    
    -- Metadata
    validated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    validated_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- LEGAL COMPLIANCE VIOLATIONS TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS legal_compliance_violations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    
    -- Violation details
    violation_code VARCHAR(100) NOT NULL,
    violation_message TEXT NOT NULL,
    legal_reference TEXT NOT NULL,
    affected_calculation VARCHAR(100) NOT NULL,
    
    -- Context
    entity_type VARCHAR(50) NOT NULL,
    entity_id UUID NOT NULL,
    severity VARCHAR(20) NOT NULL CHECK (severity IN ('LOW', 'MEDIUM', 'HIGH', 'CRITICAL')),
    
    -- Resolution
    status VARCHAR(20) NOT NULL DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'IN_PROGRESS', 'RESOLVED', 'IGNORED')),
    resolution_notes TEXT,
    resolved_at TIMESTAMP WITH TIME ZONE,
    resolved_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Metadata
    detected_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    detected_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- LEGAL PARAMETER CHANGE HISTORY TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS legal_parameter_change_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    
    -- Parameter details
    parameter_key VARCHAR(50) NOT NULL,
    parameter_name VARCHAR(255) NOT NULL,
    
    -- Change details
    old_value DECIMAL(15,4),
    new_value DECIMAL(15,4) NOT NULL,
    change_reason TEXT,
    legal_reference TEXT,
    
    -- Effective dates
    effective_date DATE NOT NULL,
    announced_date DATE,
    
    -- Impact assessment
    estimated_affected_employees INTEGER DEFAULT 0,
    estimated_financial_impact DECIMAL(15,2) DEFAULT 0,
    impact_notes TEXT,
    
    -- Change metadata
    changed_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    approved_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    -- Timestamps
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- VALIDATION RULES EXECUTION LOG TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS validation_rules_execution_log (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    
    -- Rule execution details
    rule_id VARCHAR(100) NOT NULL,
    rule_name VARCHAR(255) NOT NULL,
    rule_type VARCHAR(20) NOT NULL CHECK (rule_type IN ('LEGAL', 'BUSINESS')),
    
    -- Execution context
    entity_type VARCHAR(50) NOT NULL,
    entity_id UUID NOT NULL,
    execution_context JSONB NOT NULL DEFAULT '{}',
    
    -- Execution results
    execution_result VARCHAR(20) NOT NULL CHECK (execution_result IN ('PASSED', 'FAILED', 'ERROR')),
    error_message TEXT,
    execution_time_ms INTEGER,
    
    -- Timestamps
    executed_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW(),
    created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- INDEXES
-- ============================================================================

-- Compliance Reports indexes
CREATE INDEX IF NOT EXISTS idx_compliance_reports_company_id ON compliance_reports(company_id);
CREATE INDEX IF NOT EXISTS idx_compliance_reports_report_type ON compliance_reports(report_type);
CREATE INDEX IF NOT EXISTS idx_compliance_reports_period ON compliance_reports(period_start, period_end);
CREATE INDEX IF NOT EXISTS idx_compliance_reports_generated_at ON compliance_reports(generated_at);

-- Legal Parameter Notifications indexes
CREATE INDEX IF NOT EXISTS idx_legal_parameter_notifications_parameter_key ON legal_parameter_notifications(parameter_key);
CREATE INDEX IF NOT EXISTS idx_legal_parameter_notifications_effective_date ON legal_parameter_notifications(effective_date);
CREATE INDEX IF NOT EXISTS idx_legal_parameter_notifications_notification_sent ON legal_parameter_notifications(notification_sent);
CREATE INDEX IF NOT EXISTS idx_legal_parameter_notifications_created_at ON legal_parameter_notifications(created_at);

-- Validation Audit Log indexes
CREATE INDEX IF NOT EXISTS idx_validation_audit_log_company_id ON validation_audit_log(company_id);
CREATE INDEX IF NOT EXISTS idx_validation_audit_log_entity ON validation_audit_log(entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_validation_audit_log_validation_type ON validation_audit_log(validation_type);
CREATE INDEX IF NOT EXISTS idx_validation_audit_log_validated_at ON validation_audit_log(validated_at);

-- Legal Compliance Violations indexes
CREATE INDEX IF NOT EXISTS idx_legal_compliance_violations_company_id ON legal_compliance_violations(company_id);
CREATE INDEX IF NOT EXISTS idx_legal_compliance_violations_entity ON legal_compliance_violations(entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_legal_compliance_violations_status ON legal_compliance_violations(status);
CREATE INDEX IF NOT EXISTS idx_legal_compliance_violations_severity ON legal_compliance_violations(severity);
CREATE INDEX IF NOT EXISTS idx_legal_compliance_violations_detected_at ON legal_compliance_violations(detected_at);

-- Legal Parameter Change History indexes
CREATE INDEX IF NOT EXISTS idx_legal_parameter_change_history_parameter_key ON legal_parameter_change_history(parameter_key);
CREATE INDEX IF NOT EXISTS idx_legal_parameter_change_history_effective_date ON legal_parameter_change_history(effective_date);
CREATE INDEX IF NOT EXISTS idx_legal_parameter_change_history_created_at ON legal_parameter_change_history(created_at);

-- Validation Rules Execution Log indexes
CREATE INDEX IF NOT EXISTS idx_validation_rules_execution_log_company_id ON validation_rules_execution_log(company_id);
CREATE INDEX IF NOT EXISTS idx_validation_rules_execution_log_rule_id ON validation_rules_execution_log(rule_id);
CREATE INDEX IF NOT EXISTS idx_validation_rules_execution_log_entity ON validation_rules_execution_log(entity_type, entity_id);
CREATE INDEX IF NOT EXISTS idx_validation_rules_execution_log_executed_at ON validation_rules_execution_log(executed_at);

-- ============================================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================================

-- Enable RLS on all tables
ALTER TABLE compliance_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE legal_parameter_notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE validation_audit_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE legal_compliance_violations ENABLE ROW LEVEL SECURITY;
ALTER TABLE legal_parameter_change_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE validation_rules_execution_log ENABLE ROW LEVEL SECURITY;

-- Compliance Reports policies
CREATE POLICY "Company isolation for compliance reports" ON compliance_reports
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

-- Legal Parameter Notifications policies (global access for system notifications)
CREATE POLICY "Global access for legal parameter notifications" ON legal_parameter_notifications
    FOR ALL USING (true);

-- Validation Audit Log policies
CREATE POLICY "Company isolation for validation audit log" ON validation_audit_log
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

-- Legal Compliance Violations policies
CREATE POLICY "Company isolation for legal compliance violations" ON legal_compliance_violations
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

-- Legal Parameter Change History policies (global access for transparency)
CREATE POLICY "Global access for legal parameter change history" ON legal_parameter_change_history
    FOR ALL USING (true);

-- Validation Rules Execution Log policies
CREATE POLICY "Company isolation for validation rules execution log" ON validation_rules_execution_log
    FOR ALL USING (
        company_id IN (
            SELECT company_id FROM company_users 
            WHERE user_id = auth.uid() AND is_active = true
        )
    );

-- ============================================================================
-- TRIGGERS
-- ============================================================================

-- Update timestamps trigger
CREATE TRIGGER update_compliance_reports_updated_at 
    BEFORE UPDATE ON compliance_reports 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_legal_parameter_notifications_updated_at 
    BEFORE UPDATE ON legal_parameter_notifications 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_legal_compliance_violations_updated_at 
    BEFORE UPDATE ON legal_compliance_violations 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_legal_parameter_change_history_updated_at 
    BEFORE UPDATE ON legal_parameter_change_history 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================================
-- FUNCTIONS
-- ============================================================================

-- Function to create legal parameter notification
CREATE OR REPLACE FUNCTION create_legal_parameter_notification(
    p_parameter_key VARCHAR(50),
    p_old_value DECIMAL(15,4),
    p_new_value DECIMAL(15,4),
    p_effective_date DATE,
    p_affected_calculations TEXT[] DEFAULT '{}'
) RETURNS UUID AS $$
DECLARE
    notification_id UUID;
BEGIN
    INSERT INTO legal_parameter_notifications (
        parameter_key,
        old_value,
        new_value,
        effective_date,
        affected_calculations
    ) VALUES (
        p_parameter_key,
        p_old_value,
        p_new_value,
        p_effective_date,
        p_affected_calculations
    ) RETURNING id INTO notification_id;
    
    RETURN notification_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to log validation result
CREATE OR REPLACE FUNCTION log_validation_result(
    p_company_id UUID,
    p_entity_type VARCHAR(50),
    p_entity_id UUID,
    p_validation_type VARCHAR(50),
    p_is_valid BOOLEAN,
    p_errors JSONB DEFAULT '[]',
    p_warnings JSONB DEFAULT '[]',
    p_validation_context JSONB DEFAULT '{}',
    p_legal_parameters_used JSONB DEFAULT '{}',
    p_validation_rules_applied JSONB DEFAULT '[]',
    p_validated_by UUID DEFAULT NULL
) RETURNS UUID AS $$
DECLARE
    log_id UUID;
BEGIN
    INSERT INTO validation_audit_log (
        company_id,
        entity_type,
        entity_id,
        validation_type,
        is_valid,
        errors,
        warnings,
        validation_context,
        legal_parameters_used,
        validation_rules_applied,
        validated_by
    ) VALUES (
        p_company_id,
        p_entity_type,
        p_entity_id,
        p_validation_type,
        p_is_valid,
        p_errors,
        p_warnings,
        p_validation_context,
        p_legal_parameters_used,
        p_validation_rules_applied,
        p_validated_by
    ) RETURNING id INTO log_id;
    
    RETURN log_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to create compliance violation
CREATE OR REPLACE FUNCTION create_compliance_violation(
    p_company_id UUID,
    p_violation_code VARCHAR(100),
    p_violation_message TEXT,
    p_legal_reference TEXT,
    p_affected_calculation VARCHAR(100),
    p_entity_type VARCHAR(50),
    p_entity_id UUID,
    p_severity VARCHAR(20) DEFAULT 'MEDIUM',
    p_detected_by UUID DEFAULT NULL
) RETURNS UUID AS $$
DECLARE
    violation_id UUID;
BEGIN
    INSERT INTO legal_compliance_violations (
        company_id,
        violation_code,
        violation_message,
        legal_reference,
        affected_calculation,
        entity_type,
        entity_id,
        severity,
        detected_by
    ) VALUES (
        p_company_id,
        p_violation_code,
        p_violation_message,
        p_legal_reference,
        p_affected_calculation,
        p_entity_type,
        p_entity_id,
        p_severity,
        p_detected_by
    ) RETURNING id INTO violation_id;
    
    RETURN violation_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to get compliance summary for a company
CREATE OR REPLACE FUNCTION get_compliance_summary(
    p_company_id UUID,
    p_start_date DATE DEFAULT NULL,
    p_end_date DATE DEFAULT NULL
) RETURNS TABLE (
    total_validations BIGINT,
    passed_validations BIGINT,
    failed_validations BIGINT,
    warnings_count BIGINT,
    critical_violations BIGINT,
    compliance_score DECIMAL(5,2)
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        COUNT(*) as total_validations,
        COUNT(*) FILTER (WHERE is_valid = true) as passed_validations,
        COUNT(*) FILTER (WHERE is_valid = false) as failed_validations,
        SUM(jsonb_array_length(warnings)) as warnings_count,
        COUNT(*) FILTER (WHERE 
            jsonb_array_length(errors) > 0 AND 
            EXISTS (
                SELECT 1 FROM jsonb_array_elements(errors) as error
                WHERE error->>'code' IN ('SALARY_BELOW_MINIMUM', 'OVERTIME_LIMIT_EXCEEDED', 'PENSION_DEDUCTION_INCORRECT')
            )
        ) as critical_violations,
        CASE 
            WHEN COUNT(*) = 0 THEN 100.00
            ELSE ROUND((COUNT(*) FILTER (WHERE is_valid = true)::DECIMAL / COUNT(*)) * 100, 2)
        END as compliance_score
    FROM validation_audit_log
    WHERE company_id = p_company_id
        AND (p_start_date IS NULL OR validated_at >= p_start_date)
        AND (p_end_date IS NULL OR validated_at <= p_end_date);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ============================================================================
-- COMMENTS
-- ============================================================================

COMMENT ON TABLE compliance_reports IS 'Stores comprehensive compliance reports with validation results and audit trails';
COMMENT ON TABLE legal_parameter_notifications IS 'Tracks notifications for legal parameter changes and their impact';
COMMENT ON TABLE validation_audit_log IS 'Comprehensive audit log for all validation operations';
COMMENT ON TABLE legal_compliance_violations IS 'Tracks legal compliance violations with resolution status';
COMMENT ON TABLE legal_parameter_change_history IS 'Historical record of all legal parameter changes';
COMMENT ON TABLE validation_rules_execution_log IS 'Detailed log of validation rule executions';

COMMENT ON FUNCTION create_legal_parameter_notification IS 'Creates a notification for legal parameter changes';
COMMENT ON FUNCTION log_validation_result IS 'Logs the result of a validation operation';
COMMENT ON FUNCTION create_compliance_violation IS 'Creates a record of a legal compliance violation';
COMMENT ON FUNCTION get_compliance_summary IS 'Returns compliance summary statistics for a company';