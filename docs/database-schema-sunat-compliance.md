# Database Schema: SUNAT Compliance System

## Overview

This document describes the database schema for SUNAT compliance in the Sistema de Planillas Peru. These tables implement all SUNAT parametric tables, T-Registro structure, and PLAME export functionality required for Peruvian labor law compliance.

## SUNAT Parametric Tables

### Core Identity and Classification Tables

#### 1. sunat_document_types (Tabla 3)
Document types for employee identification.

**Key Codes:**
- `01`: DNI (Documento Nacional de Identidad)
- `04`: CE (Carné de Extranjería)
- `07`: Pasaporte (requires country code)
- `09`: CSR (Carné de Solicitante de Refugio)
- `23`: PTP (Permiso Temporal de Permanencia)
- `24`: DIE (Documento de identidad extranjero, requires country code)

#### 2. sunat_labor_regimes (Tabla 33)
Labor regimes for employee classification.

**Key Codes:**
- `01`: Régimen General (D.L. 728)
- `16`: Microempresa REMYPE
- `17`: Pequeña Empresa REMYPE
- `18`: Agrario (Ley 27360)
- `20`: Mineros
- `21`: Construcción Civil
- `22`: Pesquero
- `23`: CAS (Contratación Administrativa de Servicios)
- `24`: Régimen Público (D.L. 276)

#### 3. sunat_worker_types (Tabla 1)
Worker type classification.

**Key Codes:**
- `01`: Trabajador del régimen privado
- `02`: Trabajador del régimen público
- `03`: Personal en formación
- `04`: Prestador de servicios (4ta categoría)
- `05`: Trabajador de construcción civil
- `06`: Trabajador del hogar
- `07`: Trabajador pesquero
- `08`: Trabajador agrario
- `09`: Trabajador minero

#### 4. sunat_contract_types (Tabla 2)
Contract type classification.

**Key Codes:**
- `01`: Indefinido
- `02`: Obra o servicio determinado
- `03`: Prácticas pre o post laborales
- `04`: Capacitación laboral
- `05`: Tiempo parcial
- `06`: Intermitente
- `07`: Temporada
- `08`: Inicio o incremento de actividad

### Social Security and Benefits Tables

#### 5. sunat_pension_systems (Tabla 4)
Pension system classification.

**Key Codes:**
- `01`: ONP (13% contribution rate)
- `02`: AFP (~10% contribution rate)
- `03`: No afiliado

#### 6. sunat_health_systems (Tabla 5)
Health system classification.

**Key Codes:**
- `01`: ESSALUD (9% contribution rate)
- `02`: SIS (Seguro Integral de Salud)
- `03`: EPS Pago Directo (6.75% rate)
- `04`: EPS + ESSALUD (9% rate)
- `05`: No asegurado

### Work Conditions and Payment Tables

#### 7. sunat_education_levels (Tabla 9)
Education level classification.

**Categories:**
- `01-04`: Primary education levels
- `05-06`: Secondary education levels
- `07-08`: Technical education levels
- `09-10`: University education levels
- `11-12`: Postgraduate levels

#### 8. sunat_work_zones (Tabla 11)
Geographic work zones.

**Key Codes:**
- `01`: Costa
- `02`: Sierra
- `03`: Selva

#### 9. sunat_workday_types (Tabla 12)
Workday type classification.

**Key Codes:**
- `01`: Jornada completa (48 hours)
- `02`: Jornada parcial (24 hours)

#### 10. sunat_payroll_periodicity (Tabla 13)
Payroll frequency.

**Key Codes:**
- `1`: Mensual (12 periods/year)
- `2`: Quincenal (24 periods/year)
- `3`: Semanal (52 periods/year)
- `4`: Diaria (365 periods/year)

#### 11. sunat_payment_types (Tabla 14)
Payment method classification.

**Key Codes:**
- `1`: Efectivo
- `2`: Depósito en cuenta (requires bank account)

#### 12. sunat_employee_status (Tabla 15)
Employee status classification.

**Key Codes:**
- `01`: Activo
- `02`: Cesado
- `03`: Suspendido

### Banking and Financial Tables

#### 13. sunat_bank_entities (Tabla 6)
Banking institutions in Peru.

**Major Banks:**
- `002`: Banco de Crédito del Perú
- `003`: Interbank
- `009`: Scotiabank
- `011`: Banco de la Nación
- `022`: Santander
- `801-810`: Cajas Municipales

#### 14. sunat_account_types (Tabla 7)
Bank account types.

**Key Codes:**
- `01`: Cuenta corriente
- `02`: Cuenta de ahorros
- `03`: Cuenta CTS

### Additional Classification Tables

#### 15. sunat_link_types (Tabla 8)
Employment relationship types.

**Key Codes:**
- `01`: Vínculo directo
- `02`: Tercerización
- `03`: Cooperativa de trabajadores
- `04`: Empresa de servicios especiales

#### 16. sunat_training_modalities (Tabla 16)
Training modality classification.

**Key Codes:**
- `00`: No aplica
- `01`: Prácticas pre profesionales
- `02`: Prácticas profesionales
- `03`: Capacitación laboral juvenil
- `04`: Pasantía

#### 17. sunat_countries (Tabla 26)
Country codes for foreign documents.

**Key Countries:**
- `032`: Argentina
- `076`: Brasil
- `152`: Chile
- `170`: Colombia
- `218`: Ecuador
- `604`: Perú (default)
- `840`: Estados Unidos

## Export Management Tables

### 18. t_registro_exports
T-Registro export management for MTPE compliance.

**Key Fields:**
- `export_type`: 'FULL', 'INCREMENTAL', 'SPECIFIC'
- `file_name`: Format: `RP_{RUC}.tra`
- `total_employees`: Number of employees to export
- `exported_employees`: Successfully exported employees
- `employee_ids`: Array of specific employee IDs (for selective exports)
- `validation_errors`: JSONB array of validation issues
- `export_settings`: Configuration used for export

**Export Process:**
1. Create export record with `create_t_registro_export()`
2. Validate employee data with `validate_t_registro_employee()`
3. Generate T-Registro file with 29 fields per employee
4. Update export status and statistics

### 19. plame_exports
PLAME export management for SUNAT payroll reporting.

**Key Fields:**
- `export_type`: 'PAYROLL', 'WORKING_DAYS', 'BOTH'
- `payroll_file_name`: Format: `{RUC}{YYYY}{MM}000000000.rem`
- `working_days_file_name`: Format: `{RUC}{YYYY}{MM}000000000.jor`
- `period_year/month`: Reporting period
- `total_payroll_records`: Number of payroll concept records
- `total_working_day_records`: Number of working day records

**Export Process:**
1. Create export record with `create_plame_export()`
2. Generate payroll data (.rem file) from approved calculations
3. Generate working days data (.jor file) from attendance records
4. Validate against SUNAT Tabla 22 concepts
5. Update export status and file information

## Validation Functions

### validate_t_registro_employee(employee_id, company_id)
Comprehensive validation of employee data for T-Registro export.

**Validations:**
- Required fields (document number, type, labor regime, basic salary, hire date)
- Country code requirement for passports and foreign documents
- Weekly hours limit (maximum 48 hours)
- Bank account requirement for deposit payment type
- Cross-reference validation with SUNAT tables

**Returns:**
- `is_valid`: Boolean validation result
- `validation_errors`: Array of error messages
- `validation_warnings`: Array of warning messages

### validate_sunat_export_data(company_id, export_type)
Company-wide validation for SUNAT exports.

**Returns:**
- `total_employees`: Total employee count
- `valid_employees`: Employees passing validation
- `invalid_employees`: Employees with validation errors
- `validation_summary`: JSONB with detailed statistics

## Export Views

### v_t_registro_employees
Complete T-Registro employee data view with all 29 required fields.

**Key Fields:**
- Employee identification (document type, number, country)
- Labor classification (regime, worker type, contract type)
- Social security (pension system, health system)
- Work conditions (salary, hours, zone, shift)
- Payment information (type, bank account, CCI)
- Contract dates and status

### v_plame_payroll_data
PLAME payroll export data with concept codes and amounts.

**Key Fields:**
- Employee identification
- Period information
- Concept codes from SUNAT Tabla 22
- Accrued and paid amounts
- Calculation approval status

### v_plame_working_days
PLAME working days export data with hours and suspension information.

**Key Fields:**
- Employee identification
- Work date and period
- Regular and overtime hours/minutes
- Suspension types and days
- Attendance status

## Functions and Utilities

### create_t_registro_export(company_id, export_type, employee_ids, period_year, period_month)
Creates a new T-Registro export with validation and configuration.

### create_plame_export(company_id, period_year, period_month, export_type)
Creates a new PLAME export for the specified period.

### get_sunat_code(table_name, description)
Utility function to find SUNAT codes by table and description.

### get_export_statistics(company_id, export_type)
Returns export statistics including success rates and performance metrics.

## Compliance Features

### T-Registro Compliance (MTPE)
- Complete 29-field employee data structure
- Automatic validation against SUNAT parametric tables
- Support for all labor regimes and worker types
- Country code validation for foreign documents
- Bank account validation for deposit payments

### PLAME Compliance (SUNAT)
- Payroll concept mapping to SUNAT Tabla 22
- Working days structure with hours and minutes
- Suspension type integration (35 types from Tabla 21)
- Period-based export with proper file naming
- Validation against approved calculations only

### Data Integrity
- Foreign key constraints to SUNAT tables
- Automatic validation triggers on employee updates
- Comprehensive error logging and audit trails
- Cross-reference validation between related tables

## Row Level Security (RLS)

### SUNAT Catalog Tables
- Read access for all authenticated users
- Write access restricted to system administrators
- No company-level isolation (global reference data)

### Export Tables
- Company-level data isolation
- HR and Admin roles can manage exports
- Employee-level access restrictions
- Audit trail for all export operations

## Performance Optimization

### Indexing Strategy
- Code-based indexes on all SUNAT tables
- Company and period-based indexes on export tables
- Status and type-based indexes for filtering
- Composite indexes for common query patterns

### Data Management
- Automatic cleanup of old export records
- Efficient validation with batch processing
- Optimized views for export data generation
- Performance monitoring for export operations

## Usage Examples

```sql
-- Validate employee for T-Registro
SELECT * FROM validate_t_registro_employee(
    'employee-uuid',
    'company-uuid'
);

-- Create T-Registro export
SELECT create_t_registro_export(
    'company-uuid',
    'FULL',
    NULL, -- All employees
    2025,
    1
);

-- Create PLAME export
SELECT create_plame_export(
    'company-uuid',
    2025,
    1,
    'BOTH'
);

-- Get export statistics
SELECT * FROM get_export_statistics(
    'company-uuid',
    'ALL'
);

-- Get T-Registro data for export
SELECT * FROM v_t_registro_employees
WHERE company_id = 'company-uuid'
AND employee_status = '01'; -- Active employees

-- Get PLAME payroll data
SELECT * FROM v_plame_payroll_data
WHERE company_id = 'company-uuid'
AND period_year = 2025
AND period_month = 1;
```

This comprehensive SUNAT compliance system ensures full adherence to Peruvian labor reporting requirements while providing efficient data management and export capabilities.