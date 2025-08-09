# Database Schema: Functions and Triggers System

## Overview

This document describes the comprehensive database functions and triggers system for the Sistema de Planillas Peru. These functions provide automatic validation, data consistency, audit logging, calculation triggers, and SUNAT compliance export capabilities.

## Core Validation Functions

### validate_payroll_calculation()
**Type**: BEFORE Trigger Function  
**Applied to**: `payroll_calculations`

Validates payroll calculations against legal parameters and regime-specific rules.

**Validations Performed:**
- Minimum wage compliance by regime
- Overtime hours limits (max 48 hours/month)
- Family allowance amount accuracy
- Cross-reference with employee regime data

**Behavior:**
- Sets `is_valid = false` and populates `validation_errors` if issues found
- Logs validation errors to audit system
- Allows calculation to proceed but marks as invalid

### validate_business_rules()
**Type**: BEFORE Trigger Function  
**Applied to**: `employees`, `payroll_calculations`, `cts_calculations`, `gratification_calculations`

Enforces business rules before data insertion/update.

**Employee Validations:**
- Document number uniqueness within company
- Termination date after hire date
- Positive basic salary amounts
- Valid date ranges

**Calculation Validations:**
- Valid period years and months
- Non-negative salary amounts
- Proper gratification periods (July/December only)
- Valid CTS period ranges

**Behavior:**
- Raises exception if validation fails
- Prevents invalid data from being stored
- Provides detailed error messages

## Data Consistency Functions

### ensure_data_consistency()
**Type**: AFTER Trigger Function  
**Applied to**: `employees`, `payroll_calculations`, `attendance_records`, `cts_calculations`

Ensures data consistency and provides comprehensive audit logging.

**Consistency Checks:**
- Employee-company relationship validation
- Payroll calculation-employee company matching
- Future date validation for attendance
- Cross-table referential integrity

**Audit Logging:**
- Logs all INSERT, UPDATE, DELETE operations
- Captures old and new values for updates
- Tracks changed fields
- Records user context and timestamps

**Behavior:**
- Logs operation details automatically
- Raises exceptions for critical consistency violations
- Maintains complete audit trail

## Calculation Trigger Functions

### trigger_dependent_calculations()
**Type**: AFTER Trigger Function  
**Applied to**: `employees`, `attendance_records`, `legal_parameters`

Automatically triggers recalculations when dependent data changes.

**Employee Changes:**
- Marks payroll calculations for recalculation when salary or regime changes
- Updates current period calculations only
- Preserves approved calculations

**Attendance Changes:**
- Updates attendance summaries automatically
- Recalculates monthly totals
- Maintains real-time attendance data

**Legal Parameter Changes:**
- Marks all pending calculations for recalculation
- System-wide impact for parameter updates
- Preserves calculation history

### handle_legal_parameter_update()
**Type**: AFTER Trigger Function  
**Applied to**: `legal_parameters`

Manages legal parameter updates with notifications and history tracking.

**Actions Performed:**
- Records parameter change in history table
- Creates system notifications for affected users
- Identifies all affected companies
- Sets notification expiration and priority

**Notification Details:**
- Targets company owners, admins, and HR users
- Includes old and new parameter values
- Provides direct link to parameter settings
- Sets 30-day expiration for review

## SUNAT Compliance Functions

### generate_t_registro_line(employee_id)
Generates T-Registro export line with all 29 required fields for MTPE compliance.

**Output Format:**
```
DocumentType|DocumentNumber|CountryCode|LaborRegime|EducationLevel|WorkerType|ContractType|PensionRegime|HealthRegime|HireDate|TerminationDate|BasicSalary|NightShift|Unionized|PayrollPeriodicity|InitialBasicSalary|EmployeeStatus|FifthCategoryExempt|PaymentType|BankCCI|BankEntity|AccountType|LinkType|WorkdayType|WeeklyHours|WorkZone|TransportSubsidy|TrainingModality|AgreementEmployerRUC
```

**Features:**
- Complete SUNAT table code mapping
- Default value handling for missing data
- Date formatting (DD/MM/YYYY)
- Boolean to numeric conversion (1/0)

### generate_plame_payroll_line(employee_id, year, month, concept_code, accrued, paid)
Generates PLAME payroll export line for concept-based reporting.

**Output Format:**
```
DocumentType|DocumentNumber|ConceptCode|AccruedAmount|PaidAmount
```

**Usage:**
- One line per employee per concept
- Maps to SUNAT Tabla 22 concepts
- Separates accrued vs. paid amounts

### generate_plame_working_days_line(employee_id, date, hours, minutes, overtime, suspension)
Generates PLAME working days export line for attendance reporting.

**Output Format:**
```
DocumentType|DocumentNumber|WorkDate|RegularHours|RegularMinutes|OvertimeHours25|OvertimeMinutes25|OvertimeHours35|OvertimeMinutes35|SuspensionType
```

**Features:**
- Detailed hour and minute tracking
- Separate overtime rates (25% and 35%)
- Suspension type integration
- Daily attendance record format

## Validation and Maintenance Functions

### validate_all_calculations(company_id, year, month)
Comprehensive validation of all company calculations for a specific period.

**Returns:**
- `validation_summary`: Overall statistics
- `total_employees`: Employee count
- `valid_calculations`: Passed validations
- `invalid_calculations`: Failed validations
- `validation_details`: Detailed error information

**Use Cases:**
- Pre-export validation
- Monthly calculation review
- Compliance auditing
- Error identification and correction

### check_data_integrity()
Performs comprehensive data integrity checks across all tables.

**Checks Performed:**
- Orphaned records (employees without companies)
- Missing references (calculations without employees)
- Duplicate document numbers within companies
- Invalid salary amounts (zero or negative)
- Future hire dates
- Invalid termination dates

**Returns:**
- Check name and status (PASS/FAIL)
- Description of the check
- Count of affected records

### perform_database_maintenance()
Automated database maintenance and cleanup operations.

**Operations:**
- Cleans old audit logs (2+ years)
- Removes old activity logs (1+ year)
- Purges old performance logs (6+ months)
- Marks expired documents
- Cleans completed import logs
- Updates database statistics

**Scheduling:**
- Designed for automated execution
- Returns detailed maintenance log
- Logs completion in audit system

### update_legal_parameter_impact(parameter_key, new_value, effective_date)
Manages system-wide impact of legal parameter changes.

**Actions:**
- Counts affected companies and employees
- Marks calculations for recalculation
- Creates recalculation jobs per company
- Logs mass update operations

**Returns:**
- Number of affected companies
- Number of affected employees
- Number of recalculation jobs created

## Applied Triggers Summary

### Validation Triggers (BEFORE)
- `trigger_validate_payroll_calculation` → `payroll_calculations`
- `trigger_employees_business_rules` → `employees`
- `trigger_payroll_calculations_business_rules` → `payroll_calculations`
- `trigger_cts_calculations_business_rules` → `cts_calculations`
- `trigger_gratification_calculations_business_rules` → `gratification_calculations`

### Consistency Triggers (AFTER)
- `trigger_employees_consistency` → `employees`
- `trigger_payroll_calculations_consistency` → `payroll_calculations`
- `trigger_attendance_records_consistency` → `attendance_records`
- `trigger_cts_calculations_consistency` → `cts_calculations`

### Calculation Triggers (AFTER)
- `trigger_employees_dependent_calculations` → `employees`
- `trigger_attendance_dependent_calculations` → `attendance_records`
- `trigger_legal_parameters_dependent_calculations` → `legal_parameters`

### Parameter Update Triggers (AFTER)
- `trigger_legal_parameter_update` → `legal_parameters`

## Trigger Categories and Purposes

### 1. Data Consistency
**Purpose**: Maintain referential integrity and audit trails  
**Timing**: AFTER operations  
**Impact**: Logs all changes, validates relationships

### 2. Validation
**Purpose**: Enforce business rules and legal compliance  
**Timing**: BEFORE operations  
**Impact**: Prevents invalid data entry, ensures compliance

### 3. Dependent Calculations
**Purpose**: Maintain calculation accuracy through automatic updates  
**Timing**: AFTER operations  
**Impact**: Triggers recalculations when dependencies change

### 4. Legal Parameter Updates
**Purpose**: Manage system-wide parameter changes  
**Timing**: AFTER operations  
**Impact**: Notifies users, triggers mass recalculations

### 5. Audit Logging
**Purpose**: Complete operation tracking for compliance  
**Timing**: AFTER operations  
**Impact**: Maintains comprehensive audit trail

## Performance Considerations

### Trigger Optimization
- Minimal processing in trigger functions
- Efficient queries with proper indexing
- Conditional execution based on actual changes
- Batch operations for mass updates

### Maintenance Scheduling
- Automated cleanup during low-usage periods
- Incremental maintenance operations
- Statistics updates for query optimization
- Monitoring of trigger performance

### Error Handling
- Graceful degradation for non-critical validations
- Detailed error logging for troubleshooting
- Transaction rollback for critical failures
- User-friendly error messages

## Monitoring and Diagnostics

### Active Triggers View
The `v_active_triggers` view provides comprehensive trigger monitoring:

```sql
SELECT * FROM v_active_triggers 
WHERE trigger_category = 'Validation'
ORDER BY tablename, triggername;
```

**Columns:**
- `trigger_category`: Functional grouping
- `trigger_timing`: BEFORE/AFTER execution
- `trigger_events`: INSERT/UPDATE/DELETE events
- `tablename`: Target table
- `triggername`: Trigger identifier

### Integrity Monitoring
Regular integrity checks help maintain data quality:

```sql
-- Run comprehensive integrity check
SELECT * FROM check_data_integrity()
WHERE status = 'FAIL';

-- Validate specific period calculations
SELECT * FROM validate_all_calculations(
    'company-uuid', 
    2025, 
    1
);
```

## Usage Examples

```sql
-- Manual validation of payroll calculations
SELECT * FROM validate_all_calculations(
    'company-uuid',
    2025,
    1
);

-- Generate T-Registro line for employee
SELECT generate_t_registro_line('employee-uuid');

-- Generate PLAME payroll line
SELECT generate_plame_payroll_line(
    'employee-uuid',
    2025,
    1,
    '0121', -- Basic salary concept
    2500.00, -- Accrued amount
    2500.00  -- Paid amount
);

-- Check data integrity
SELECT * FROM check_data_integrity()
WHERE status = 'FAIL';

-- Perform maintenance
SELECT perform_database_maintenance();

-- Update legal parameter impact
SELECT * FROM update_legal_parameter_impact(
    'RMV',
    1200.00,
    '2025-05-01'
);

-- View active triggers
SELECT * FROM v_active_triggers
WHERE tablename = 'employees';
```

This comprehensive functions and triggers system ensures data integrity, legal compliance, and automated maintenance while providing powerful tools for SUNAT reporting and system monitoring.