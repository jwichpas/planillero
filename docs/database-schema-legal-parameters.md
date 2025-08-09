# Database Schema: Legal Parameters and Configuration

## Overview

This document describes the database schema for legal parameters and configuration tables in the Sistema de Planillas Peru. These tables manage Peruvian labor law parameters, SUNAT compliance codes, validation rules, and company-specific overrides.

## Tables

### 1. legal_parameters
Stores current legal parameters for Peruvian labor law (RMV, UIT, contribution rates, etc.).

**Key Fields:**
- `parameter_key`: Unique identifier (e.g., 'RMV', 'UIT', 'FAMILY_ALLOWANCE')
- `parameter_value`: Numeric value of the parameter
- `parameter_unit`: Unit type ('SOLES', 'PERCENTAGE', 'DAYS', 'HOURS')
- `description`: Human-readable description
- `category`: Parameter category ('WAGE', 'TAX', 'CONTRIBUTION', 'BENEFIT')
- `legal_reference`: Legal basis for the parameter
- `source_authority`: Authority that sets the parameter ('SUNAT', 'MTPE', 'MEF')
- `effective_date`: When the parameter becomes effective
- `end_date`: When the parameter expires (optional)

**Current Parameters (2025):**
- RMV: S/ 1,130.00 (Minimum wage)
- UIT: S/ 5,150.00 (Tax unit)
- FAMILY_ALLOWANCE: S/ 113.00 (Family allowance)
- MIN_WAGE_MINING: S/ 1,412.50 (Mining minimum wage)
- ONP_RATE: 13% (ONP contribution)
- ESSALUD_RATE: 9% (ESSALUD contribution)
- OVERTIME_MAX_HOURS_MONTHLY: 48 hours

### 2. sunat_payroll_concepts
SUNAT Tabla 22 concepts for payroll reporting (income, deductions, contributions).

**Key Fields:**
- `code`: SUNAT concept code (e.g., '0121', '0401', '0601')
- `description`: Concept description
- `concept_type`: Type ('INCOME', 'DEDUCTION', 'CONTRIBUTION', 'OTHER')
- `affects_*`: Boolean flags for what this concept affects (ESSALUD, ONP, AFP, etc.)
- `is_taxable`: Whether the concept is subject to income tax
- `is_remunerative`: Whether the concept counts as remuneration
- `legal_reference`: Legal basis for the concept

**Major Concept Categories:**
- **0100-0199**: Income concepts (basic salary, overtime, vacation pay)
- **0200-0299**: Allowances (family allowance, vacation allowance)
- **0300-0399**: Bonuses (service bonuses, night shift bonus)
- **0400-0499**: Gratifications (July and December gratifications)
- **0500-0599**: Indemnifications (termination payments)
- **0600-0699**: Deductions (AFP, ONP, income tax)
- **0900-0999**: Other concepts (CTS, profit sharing, subsidies)
- **2000-2099**: Public sector concepts

### 3. regime_benefits
Specific benefits and rates for each labor regime (General, REMYPE, Mining, Construction).

**Key Fields:**
- `labor_regime_id`: Reference to labor regime
- `vacation_days`: Annual vacation days (30 for General, 15 for REMYPE)
- `gratification_rate`: Gratification multiplier (1.0 = full, 0.5 = half, 0.0 = none)
- `cts_rate`: CTS calculation rate
- `minimum_wage_multiplier`: Minimum wage multiplier (1.25 for mining)
- `overtime_rate_day/night`: Overtime rates (25% day, 35% night)
- `essalud_rate`: ESSALUD contribution rate (9%)
- `sctr_*_rate`: SCTR rates (mining only)
- `indemnification_*`: Termination payment rules
- `has_*`: Boolean flags for special benefits

**Regime-Specific Rules:**
- **General (01)**: Full benefits, 30 vacation days, full CTS and gratifications
- **Microempresa (16)**: No CTS or gratifications, 15 vacation days
- **Pequeña Empresa (17)**: Half CTS and gratifications, 15 vacation days
- **Mining (20)**: Full benefits + 25% minimum wage premium + SCTR
- **Construction (21)**: Special CTS calculation (15% of basic salary)

### 4. validation_rules
Legal compliance validation rules for payroll calculations.

**Key Fields:**
- `rule_code`: Unique rule identifier
- `rule_name`: Human-readable rule name
- `rule_type`: Type ('CALCULATION', 'LIMIT', 'REQUIREMENT', 'VALIDATION')
- `rule_description`: Detailed rule description
- `rule_formula`: Mathematical formula or logic
- `min_value/max_value`: Validation limits
- `applies_to_regimes`: Array of regime codes (empty = all regimes)
- `legal_reference`: Legal basis for the rule
- `penalty_description`: Consequences of rule violation

**Key Validation Rules:**
- **OT_MAX_HOURS**: Maximum 48 overtime hours per month
- **MIN_WAGE_***: Minimum wage validations by regime
- **FAMILY_ALLOWANCE**: S/ 113.0 per child validation
- **CTS_CALCULATION**: CTS formula validation
- **GRATIFICATION_***: Gratification amount validations
- **VACATION_DAYS_***: Vacation days by regime
- **AFP/ONP_RATE**: Contribution rate validations

### 5. legal_parameter_history
Audit trail for legal parameter changes.

**Key Fields:**
- `parameter_key`: Parameter that changed
- `old_value/new_value`: Before and after values
- `change_reason`: Reason for the change
- `legal_reference`: Legal basis for the change
- `effective_date`: When the change takes effect
- `changed_by`: User who made the change

### 6. company_legal_overrides
Company-specific legal parameter overrides (for authorized exceptions).

**Key Fields:**
- `company_id`: Company with the override
- `parameter_key`: Parameter being overridden
- `override_value`: Company-specific value
- `override_reason`: Business justification
- `legal_justification`: Legal basis for the exception
- `requested_by/approved_by`: Approval workflow
- `effective_date/end_date`: Override validity period

### 7. calculation_audit
Complete audit trail for all payroll calculations.

**Key Fields:**
- `company_id/employee_id`: Calculation context
- `calculation_type`: Type ('PAYROLL', 'CTS', 'GRATIFICATION', 'VACATION', 'LIQUIDATION')
- `calculation_id`: Reference to specific calculation
- `period_year/month`: Calculation period
- `input_data`: All input parameters (JSONB)
- `calculation_steps`: Step-by-step process (JSONB)
- `output_data`: Final results (JSONB)
- `legal_parameters_used`: Snapshot of parameters used (JSONB)
- `validation_rules_applied`: Rules that were validated (JSONB)
- `calculated_by`: User who performed the calculation
- `calculation_duration_ms`: Performance tracking

### 8. system_notifications
System notifications for legal updates and compliance alerts.

**Key Fields:**
- `notification_type`: Type ('LEGAL_PARAMETER_UPDATE', 'COMPLIANCE_ALERT', etc.)
- `title/message`: Notification content
- `severity`: Level ('INFO', 'WARNING', 'ERROR', 'CRITICAL')
- `target_companies/users/roles`: Targeting arrays
- `related_data`: Additional data (JSONB)
- `action_required`: Whether user action is needed
- `action_url`: Link to relevant page
- `expires_at`: Notification expiration

## Functions

### get_current_legal_parameters()
Returns all currently active legal parameters.

### get_company_legal_parameters(company_id)
Returns legal parameters for a specific company, including any overrides.

### validate_calculation(calculation_type, regime_code, calculation_data)
Validates calculations against applicable legal rules.

### log_calculation_audit(...)
Records complete audit trail for calculations.

### create_system_notification(...)
Creates system notifications for users and companies.

## Row Level Security (RLS)

All tables have RLS enabled with appropriate policies:

- **Legal parameters and catalog tables**: Read access for authenticated users, write access for system admins only
- **Company overrides**: Users can view/manage overrides for their companies (owners only)
- **Calculation audit**: Users can view audit records for their companies
- **System notifications**: Users see notifications targeted to them, their companies, or their roles

## Indexes

Comprehensive indexing for performance:
- Parameter keys and effective dates
- Company and employee references
- Calculation types and periods
- Notification targeting and expiration
- Active status flags

## Legal Compliance

This schema ensures compliance with:
- **SUNAT regulations**: Tabla 22 concepts, T-Registro structure
- **Labor law**: All Peruvian labor regimes and their specific rules
- **Audit requirements**: Complete calculation audit trail
- **Parameter tracking**: Historical changes with legal references

## Usage Examples

```sql
-- Get current minimum wage
SELECT parameter_value FROM legal_parameters 
WHERE parameter_key = 'RMV' AND is_active = true;

-- Get company-specific parameters
SELECT * FROM get_company_legal_parameters('company-uuid');

-- Validate overtime calculation
SELECT * FROM validate_calculation('PAYROLL', '01', '{"overtime_hours": 50}');

-- Log payroll calculation
SELECT log_calculation_audit(
    'company-uuid', 'employee-uuid', 'PAYROLL', 'payroll-uuid',
    2025, 1, '{"basic_salary": 1500}', '{"step1": "..."}', '{"net_pay": 1200}',
    '{"RMV": 1130, "ESSALUD_RATE": 9}'
);
```

This schema provides a robust foundation for legal compliance, audit trails, and flexible parameter management in the Peruvian payroll system.