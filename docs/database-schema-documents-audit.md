# Database Schema: Documents and Audit System

## Overview

This document describes the database schema for document management and comprehensive audit system in the Sistema de Planillas Peru. These tables handle PDF document generation, storage, access control, and complete audit trails for compliance and security.

## Tables

### 1. generated_documents
Stores all generated PDF documents (payslips, certificates, reports) with access control and audit capabilities.

**Key Fields:**
- `document_type`: Type of document ('PAYSLIP', 'CTS_CERTIFICATE', 'GRATIFICATION_CERTIFICATE', etc.)
- `document_title`: Human-readable document title
- `file_name`: Original filename
- `file_path`: Storage path in file system
- `file_size_bytes`: File size for storage management
- `period_year/month`: Document period for payroll-related documents
- `source_data`: JSONB data used to generate the document
- `document_hash`: SHA-256 hash for integrity verification
- `is_digitally_signed`: Digital signature status
- `access_level`: Access control ('EMPLOYEE', 'MANAGER', 'HR', 'ADMIN', 'PUBLIC')
- `status`: Document lifecycle status ('GENERATING', 'GENERATED', 'DELIVERED', 'ARCHIVED', 'EXPIRED')
- `expires_at`: Document expiration date (default 7 years)
- `retention_period_days`: Retention policy (default 2555 days = 7 years)

**Document Types:**
- **PAYSLIP**: Monthly payroll slips
- **CTS_CERTIFICATE**: CTS deposit certificates
- **GRATIFICATION_CERTIFICATE**: Gratification payment certificates
- **VACATION_CERTIFICATE**: Vacation payment certificates
- **LIQUIDATION_CERTIFICATE**: Employment termination certificates
- **EMPLOYMENT_CERTIFICATE**: Employment verification letters
- **SALARY_CERTIFICATE**: Salary verification letters
- **BENEFITS_SUMMARY**: Annual benefits summary
- **PAYROLL_REPORT**: Company payroll reports
- **ATTENDANCE_REPORT**: Attendance summary reports
- **LEGAL_REPORT**: Legal compliance reports

### 2. audit_logs
Complete audit trail for all system operations with detailed context and user information.

**Key Fields:**
- `operation_type`: Type of operation ('CREATE', 'READ', 'UPDATE', 'DELETE', 'LOGIN', 'CALCULATION', etc.)
- `entity_type`: Table or entity affected
- `entity_id`: ID of the affected record
- `user_id/email/role`: Complete user context
- `operation_description`: Human-readable description
- `operation_result`: Result status ('SUCCESS', 'FAILURE', 'PARTIAL', 'WARNING')
- `old_values/new_values`: JSONB data changes
- `affected_fields`: Array of changed fields
- `ip_address`: User IP address
- `user_agent`: Browser/client information
- `session_id`: Session tracking
- `metadata`: Additional operation-specific data
- `duration_ms`: Operation performance tracking

**Operation Types:**
- **Data Operations**: CREATE, READ, UPDATE, DELETE
- **Authentication**: LOGIN, LOGOUT, PASSWORD_CHANGE
- **Business Operations**: CALCULATION, DOCUMENT_GENERATION, REPORT_EXPORT
- **Bulk Operations**: IMPORT, BULK_OPERATION
- **System Operations**: SETTINGS_CHANGE, PERMISSION_CHANGE, BACKUP, RESTORE

### 3. import_logs
Detailed tracking of Excel/CSV import operations with rollback capabilities.

**Key Fields:**
- `import_type`: Type of import ('EMPLOYEES', 'ATTENDANCE', 'PAYROLL_DATA', etc.)
- `import_source`: Source type ('EXCEL', 'CSV', 'API', 'MANUAL')
- `original_filename`: Uploaded file name
- `file_size_bytes`: File size
- `file_hash`: SHA-256 hash for integrity
- `status`: Import status ('PROCESSING', 'COMPLETED', 'FAILED', 'PARTIAL', 'CANCELLED')
- `total_rows/processed_rows/successful_rows/failed_rows/skipped_rows`: Detailed statistics
- `validation_errors/processing_errors/warnings`: JSONB arrays of issues
- `import_settings`: Configuration used for import
- `column_mapping`: How columns were mapped
- `is_rollback_available`: Whether rollback is possible
- `rollback_data`: Data needed for rollback
- `import_summary`: Summary of what was imported
- `affected_entities`: Array of created/updated entity IDs

### 4. user_activity_logs
User behavior tracking for analytics, security, and system optimization.

**Key Fields:**
- `activity_type`: Type of activity ('PAGE_VIEW', 'FEATURE_ACCESS', 'SEARCH', etc.)
- `activity_description`: Detailed description
- `page_url/title`: Page context
- `ip_address`: User location
- `user_agent`: Browser information
- `browser_name/version`: Parsed browser details
- `os_name/version`: Operating system details
- `device_type`: Device classification ('desktop', 'mobile', 'tablet')
- `session_id`: Session tracking
- `page_load_time_ms`: Performance metrics
- `activity_data`: Additional activity-specific data

**Activity Types:**
- **Navigation**: PAGE_VIEW, FEATURE_ACCESS
- **User Actions**: SEARCH, FILTER_APPLY, EXPORT, PRINT
- **Business Actions**: CALCULATION_REQUEST, REPORT_GENERATION
- **System**: SETTINGS_VIEW, HELP_ACCESS, ERROR_ENCOUNTERED

### 5. document_access_logs
Tracking of document access for security and compliance auditing.

**Key Fields:**
- `document_id`: Reference to accessed document
- `accessed_by`: User who accessed the document
- `access_type`: Type of access ('VIEW', 'DOWNLOAD', 'PRINT', 'SHARE', 'DELETE')
- `access_method`: How document was accessed ('WEB', 'API', 'EMAIL_LINK', 'DIRECT_LINK')
- `access_granted`: Whether access was successful
- `denial_reason`: Reason if access was denied
- `access_duration_ms`: How long document was accessed
- `bytes_transferred`: Amount of data transferred (for downloads)
- `ip_address`: User location
- `user_agent`: Browser information

### 6. system_performance_logs
Performance metrics for system monitoring and optimization.

**Key Fields:**
- `metric_type`: Type of metric ('DATABASE_QUERY', 'API_REQUEST', 'CALCULATION_PERFORMANCE', etc.)
- `metric_name`: Specific metric name
- `metric_value`: Numeric value
- `metric_unit`: Unit of measurement ('ms', 'seconds', 'mb', 'percent')
- `operation_id`: Reference to specific operation
- `details`: Additional metric-specific data

**Metric Types:**
- **Performance**: DATABASE_QUERY, API_REQUEST, CALCULATION_PERFORMANCE
- **Operations**: DOCUMENT_GENERATION, IMPORT_PERFORMANCE, EXPORT_PERFORMANCE
- **System**: SYSTEM_RESOURCE

## Functions

### Audit Functions

#### log_audit_event(...)
Records audit events with complete user context and operation details.

```sql
SELECT log_audit_event(
    company_id,
    'UPDATE',
    'employees',
    employee_id,
    'Employee salary updated',
    old_values_jsonb,
    new_values_jsonb,
    ARRAY['basic_salary', 'updated_at']
);
```

#### get_entity_audit_trail(entity_type, entity_id, company_id)
Retrieves complete audit history for a specific entity.

### Activity Logging Functions

#### log_user_activity(...)
Records user activity for behavior analysis and security monitoring.

```sql
SELECT log_user_activity(
    company_id,
    'CALCULATION_REQUEST',
    'User requested payroll calculation for January 2025',
    '/payroll/calculate',
    'Payroll Calculation'
);
```

### Document Management Functions

#### create_generated_document(...)
Creates a new document record with metadata and security settings.

#### log_document_access(...)
Records document access events for audit and security.

### Import Management Functions

#### create_import_log(...)
Initiates an import operation log.

#### update_import_log_results(...)
Updates import results with detailed statistics and error information.

### Performance Monitoring Functions

#### log_performance_metric(...)
Records system performance metrics for monitoring.

### Maintenance Functions

#### cleanup_expired_documents()
Automated cleanup of expired documents according to retention policies.

#### scheduled_cleanup_job()
Comprehensive cleanup job for old logs and expired data.

## Triggers and Automation

### Audit Triggers
Automatic audit logging for critical tables:

```sql
-- Example: Employee changes audit
CREATE TRIGGER trigger_audit_employees
    AFTER INSERT OR UPDATE OR DELETE ON employees
    FOR EACH ROW EXECUTE FUNCTION audit_employees_changes();
```

### Performance Triggers
Automatic performance logging for key operations:

```sql
-- Example: Payroll calculation performance
CREATE TRIGGER trigger_log_payroll_performance
    AFTER INSERT ON payroll_calculations
    FOR EACH ROW EXECUTE FUNCTION log_payroll_calculation_performance();
```

## Views and Statistics

### document_statistics
Aggregated document statistics by company and type:
- Total documents by type
- Status distribution
- File size statistics
- Generation timeline

### import_statistics
Import operation statistics:
- Success/failure rates
- Performance metrics
- Row processing statistics
- Timeline analysis

### user_activity_summary
User activity analysis (last 30 days):
- Activity counts by type
- User engagement metrics
- Active days tracking

## Row Level Security (RLS)

Comprehensive security policies:

### Document Access
- Users can view documents for their companies
- Employees can view their own documents
- HR/Admin can manage all company documents

### Audit Logs
- Company admins can view audit logs for their companies
- System can log all operations

### Import Logs
- Users can view/manage imports for their companies
- Role-based access control

### Activity Logs
- Admins can view user activity for their companies
- Users can view their own activity

## Data Retention Policies

### Documents
- Default retention: 7 years
- Configurable per document type
- Automatic expiration marking
- Secure deletion after retention period

### Audit Logs
- Audit logs: 2 years retention
- Critical operations: Permanent retention
- Automated cleanup

### Activity Logs
- User activity: 1 year retention
- Performance logs: 6 months retention
- Automated cleanup

### Import Logs
- Import history: 2 years retention
- Rollback data: 90 days retention

## Performance Optimization

### Indexing Strategy
- Time-based indexes for log tables
- Company-based partitioning
- User and entity-based indexes
- Status and type-based indexes

### Partitioning
- Monthly partitioning for high-volume tables
- Automatic partition management
- Efficient query performance

### Archival Strategy
- Automated data archival
- Compressed storage for old data
- Efficient retrieval mechanisms

## Compliance Features

### Legal Requirements
- Complete audit trail for labor law compliance
- Document retention according to Peruvian regulations
- Secure document access and integrity verification
- User activity monitoring for security compliance

### Security Features
- Digital signatures for critical documents
- Document integrity verification (SHA-256 hashes)
- Access control and authorization logging
- IP address and session tracking

### Privacy Protection
- Personal data access logging
- Consent tracking capabilities
- Data anonymization for analytics
- Secure deletion procedures

## Usage Examples

```sql
-- Create a payslip document
SELECT create_generated_document(
    'company-uuid',
    'employee-uuid',
    'PAYSLIP',
    'Boleta de Pago - Enero 2025',
    'payslip_202501_employee.pdf',
    '/documents/payslips/2025/01/payslip_202501_employee.pdf',
    245760,
    2025,
    1,
    '{"employee_name": "Juan Pérez", "net_salary": 2500.00}',
    'payslip_template_v2',
    'sha256hash...'
);

-- Log document access
SELECT log_document_access(
    'document-uuid',
    'DOWNLOAD',
    'WEB',
    5000,
    245760
);

-- Get audit trail for employee
SELECT * FROM get_entity_audit_trail(
    'employees',
    'employee-uuid',
    'company-uuid'
);

-- Log performance metric
SELECT log_performance_metric(
    'CALCULATION_PERFORMANCE',
    'payroll_calculation_duration',
    1250.5,
    'ms',
    'calc-operation-123',
    'company-uuid',
    '{"employee_count": 50, "calculation_type": "monthly_payroll"}'
);
```

This comprehensive audit and document system ensures full compliance with Peruvian labor regulations while providing detailed insights into system usage and performance.