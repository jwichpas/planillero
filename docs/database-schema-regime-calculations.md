# Database Schema: Labor Regime Specific Calculations

## Overview

This document describes the database schema for labor regime specific calculations in the Sistema de Planillas Peru. These tables and functions implement the different calculation methods for each Peruvian labor regime (General, REMYPE, Mining, Construction Civil) with their specific rules for gratifications, CTS, vacations, and indemnifications.

## Tables

### 1. regime_calculation_rules
Stores specific calculation rules for each labor regime and benefit type.

**Key Fields:**
- `labor_regime_id`: Reference to the labor regime
- `rule_type`: Type of calculation ('GRATIFICATION', 'CTS', 'VACATION', 'INDEMNIFICATION', etc.)
- `rule_name`: Human-readable rule name
- `calculation_formula`: Mathematical formula or description
- `calculation_function`: PostgreSQL function name if applicable
- `rule_parameters`: JSONB with flexible parameters
- `applies_when`: JSONB conditions for rule application
- `priority`: Priority when multiple rules could apply
- `legal_reference`: Legal basis for the rule
- `effective_date/end_date`: Rule validity period

**Rule Types:**
- **BASIC_SALARY**: Minimum wage rules
- **OVERTIME**: Overtime calculation rules
- **GRATIFICATION**: Gratification calculation methods
- **CTS**: CTS calculation formulas
- **VACATION**: Vacation entitlement rules
- **FAMILY_ALLOWANCE**: Family allowance rules
- **NIGHT_SHIFT_BONUS**: Night shift bonus calculations
- **PRODUCTIVITY_BONUS**: Productivity bonus rules
- **INDEMNIFICATION**: Termination indemnification rules
- **EMPLOYER_CONTRIBUTIONS**: Employer contribution rates
- **MINIMUM_WAGE**: Minimum wage requirements

### 2. regime_transition_rules
Rules for transitioning between labor regimes with benefit preservation.

**Key Fields:**
- `from_regime_id/to_regime_id`: Source and target regimes
- `transition_type`: Type of transition ('COMPANY_GROWTH', 'COMPANY_CHANGE', 'REGIME_CHANGE', 'VOLUNTARY')
- `preserve_benefits`: Whether to preserve existing benefits
- `preserve_seniority`: Whether to preserve seniority
- `preserve_salary_level`: Whether to preserve salary level
- `preservation_rules`: JSONB with specific preservation rules
- `waiting_period_days`: Required waiting period
- `requires_employee_consent`: Whether employee consent is needed
- `requires_authority_approval`: Whether authority approval is needed
- `notification_period_days`: Required notification period

**Transition Types:**
- **COMPANY_GROWTH**: Company exceeds size limits (REMYPE transitions)
- **COMPANY_CHANGE**: Employee changes companies
- **REGIME_CHANGE**: Legal regime change
- **VOLUNTARY**: Voluntary transition

### 3. employee_regime_history
Historical record of employee regime transitions with approval workflow.

**Key Fields:**
- `employee_id`: Employee being transitioned
- `from_regime_id/to_regime_id`: Source and target regimes
- `transition_type`: Type of transition
- `effective_date`: When transition takes effect
- `change_reason`: Reason for the change
- `benefits_preserved`: JSONB with preserved benefits
- `salary_adjustment`: Salary adjustment amount
- `employee_consent_given`: Whether employee consented
- `status`: Transition status ('PENDING', 'APPROVED', 'REJECTED', 'ACTIVE', 'CANCELLED')

## Regime-Specific Calculation Rules

### General Regime (Code: 01)
Based on Decreto Legislativo 728.

**Key Rules:**
- **Minimum Wage**: RMV (S/ 1,130)
- **Gratification**: Full monthly salary (100%)
- **CTS**: Full formula: (Basic + Family Allowance + 1/6 Gratification) × months / 12
- **Vacation**: 30 calendar days per year
- **Overtime**: 25% day, 35% night, max 48 hours/month
- **Indemnification**: 1.5 monthly salaries per year, max 12 salaries

### REMYPE Microempresa (Code: 16)
For companies with annual sales up to 150 UIT.

**Key Rules:**
- **Minimum Wage**: RMV (S/ 1,130)
- **Gratification**: None (0%)
- **CTS**: None (0%)
- **Vacation**: 15 calendar days per year
- **Indemnification**: 10 daily salaries per year, max 90 days

### REMYPE Pequeña Empresa (Code: 17)
For companies with annual sales between 150-1,700 UIT.

**Key Rules:**
- **Minimum Wage**: RMV (S/ 1,130)
- **Gratification**: Half monthly salary (50%)
- **CTS**: Reduced (15 daily salaries per year, max 90 days)
- **Vacation**: 15 calendar days per year
- **Indemnification**: 20 daily salaries per year, max 120 days

### Mining Regime (Code: 20)
Special regime for mining activities.

**Key Rules:**
- **Minimum Wage**: RMV + 25% (S/ 1,412.50)
- **Gratification**: Full + mining bonuses
- **CTS**: Full + mining allowances
- **Vacation**: 30 calendar days per year
- **Productivity Bonus**: Up to 20% of basic salary
- **Special Contributions**: SCTR pension (1.23%) and health (1.00%)

### Construction Civil (Code: 21)
Based on collective bargaining agreements.

**Key Rules:**
- **Daily Wages**: Operario S/ 86.80, Oficial S/ 68.10, Peón S/ 61.30
- **Gratification**: 40 daily wages (July: 7 months worked, December: 5 months worked)
- **CTS**: 15% of total basic wages during period
- **Vacation**: 30 days + 10% compensation of annual basic salary
- **BUC Bonus**: 32% for operarios, 30% for oficiales and peones
- **Mobility Bonus**: S/ 8.60 per day worked

## Calculation Functions

### calculate_regime_gratification(employee_id, period_year, period_month, company_id)
Calculates gratification based on the employee's labor regime.

**Parameters:**
- `employee_id`: Employee UUID
- `period_year`: Calculation year
- `period_month`: 7 for July, 12 for December
- `company_id`: Company UUID

**Returns:**
- `gratification_amount`: Calculated amount
- `calculation_details`: JSONB with calculation breakdown
- `legal_compliance`: Whether calculation meets legal requirements
- `compliance_notes`: Array of compliance notes

**Regime-Specific Logic:**
- **General (01)**: Full monthly salary if 6+ months worked, proportional otherwise
- **Microempresa (16)**: Always 0
- **Pequeña Empresa (17)**: Half monthly salary if 6+ months worked, proportional otherwise
- **Mining (20)**: Full salary + 10% mining bonus
- **Construction (21)**: 40 daily wages with specific month requirements

### calculate_regime_cts(employee_id, period_start, period_end, company_id)
Calculates CTS based on the employee's labor regime.

**Parameters:**
- `employee_id`: Employee UUID
- `period_start/end`: CTS calculation period
- `company_id`: Company UUID

**Returns:**
- `cts_amount`: Calculated CTS amount
- `calculation_details`: JSONB with calculation breakdown
- `legal_compliance`: Whether calculation meets legal requirements
- `compliance_notes`: Array of compliance notes

**Regime-Specific Logic:**
- **General (01)**: (Basic + Family Allowance + 1/6 Gratification) × months / 12
- **Microempresa (16)**: Always 0
- **Pequeña Empresa (17)**: 15 daily salaries per year, max 90 days
- **Mining (20)**: Full formula + mining allowances
- **Construction (21)**: 15% of total basic wages

### calculate_regime_vacation(employee_id, vacation_year, company_id)
Calculates vacation entitlement based on the employee's labor regime.

**Parameters:**
- `employee_id`: Employee UUID
- `vacation_year`: Year for vacation calculation
- `company_id`: Company UUID

**Returns:**
- `vacation_days`: Number of vacation days earned
- `vacation_amount`: Monetary value of vacation
- `calculation_details`: JSONB with calculation breakdown
- `legal_compliance`: Whether calculation meets legal requirements
- `compliance_notes`: Array of compliance notes

**Regime-Specific Logic:**
- **General (01), Mining (20)**: 30 days per year, proportional
- **REMYPE (16, 17)**: 15 days per year, proportional
- **Construction (21)**: 30 days + 10% annual salary compensation

### calculate_regime_indemnification(employee_id, termination_date, termination_reason, company_id)
Calculates indemnification for unjustified dismissal based on labor regime.

**Parameters:**
- `employee_id`: Employee UUID
- `termination_date`: Date of termination
- `termination_reason`: Reason for termination
- `company_id`: Company UUID

**Returns:**
- `indemnification_amount`: Calculated indemnification
- `calculation_details`: JSONB with calculation breakdown
- `legal_compliance`: Whether calculation meets legal requirements
- `compliance_notes`: Array of compliance notes

**Regime-Specific Logic:**
- **General (01), Mining (20), Construction (21)**: 1.5 monthly salaries per year, max 12
- **Microempresa (16)**: 10 daily salaries per year, max 90 days
- **Pequeña Empresa (17)**: 20 daily salaries per year, max 120 days

## Regime Transition Functions

### validate_regime_transition(employee_id, from_regime_code, to_regime_code, transition_type, company_id)
Validates whether a regime transition is legally valid.

**Returns:**
- `is_valid`: Boolean validation result
- `validation_errors`: Array of error messages
- `validation_warnings`: Array of warning messages
- `transition_requirements`: JSONB with requirements

**Validation Rules:**
- Checks waiting periods between transitions
- Validates legal restrictions (e.g., cannot downgrade existing workers from General to REMYPE)
- Verifies transition type compatibility
- Checks benefit preservation requirements

### process_regime_transition(employee_id, to_regime_code, transition_type, effective_date, change_reason, company_id)
Processes a regime transition with proper workflow.

**Returns:**
- `transition_id`: UUID of the created transition record

**Process:**
1. Validates the transition
2. Creates transition record in PENDING status
3. Logs audit event
4. Triggers approval workflow if required

## Utility Functions

### get_regime_calculation_summary(employee_id, calculation_date, company_id)
Returns a summary of calculation parameters for an employee's regime.

**Returns:**
- `regime_code`: Labor regime code
- `regime_description`: Regime description
- `minimum_wage`: Applicable minimum wage
- `gratification_rate`: Gratification rate (0.0, 0.5, or 1.0)
- `cts_rate`: CTS rate
- `vacation_days`: Annual vacation days
- `overtime_day_rate/night_rate`: Overtime rates
- `indemnification_rate`: Indemnification rate
- `special_benefits`: JSONB with special benefits

## Views

### v_regime_comparison
Comparative view of benefits and rates across all labor regimes.

**Columns:**
- Basic regime information
- Vacation days comparison
- Gratification and CTS rates
- Overtime rates
- Indemnification rules
- Special benefits and contributions

## Legal Compliance Features

### Automatic Validation
- All calculations include legal compliance validation
- Compliance notes explain any deviations or special conditions
- Automatic detection of minimum requirements not met

### Audit Trail
- Complete history of regime transitions
- Approval workflow for regime changes
- Legal justification requirements
- Employee consent tracking

### Benefit Preservation
- Automatic preservation of benefits during valid transitions
- Grace periods for company growth transitions
- Seniority preservation across regime changes
- Salary level protection where legally required

## Usage Examples

```sql
-- Calculate July gratification for an employee
SELECT * FROM calculate_regime_gratification(
    'employee-uuid',
    2025,
    7,
    'company-uuid'
);

-- Calculate CTS for May-November period
SELECT * FROM calculate_regime_cts(
    'employee-uuid',
    '2025-05-01',
    '2025-11-30',
    'company-uuid'
);

-- Calculate vacation entitlement for 2025
SELECT * FROM calculate_regime_vacation(
    'employee-uuid',
    2025,
    'company-uuid'
);

-- Calculate indemnification for unjustified dismissal
SELECT * FROM calculate_regime_indemnification(
    'employee-uuid',
    '2025-06-15',
    'UNJUSTIFIED_DISMISSAL',
    'company-uuid'
);

-- Validate transition from General to REMYPE
SELECT * FROM validate_regime_transition(
    'employee-uuid',
    '01',
    '17',
    'COMPANY_CHANGE',
    'company-uuid'
);

-- Get regime calculation summary
SELECT * FROM get_regime_calculation_summary(
    'employee-uuid',
    CURRENT_DATE,
    'company-uuid'
);

-- Compare all regimes
SELECT * FROM v_regime_comparison;
```

This comprehensive regime calculation system ensures accurate and legally compliant calculations for all Peruvian labor regimes while providing flexibility for regime transitions and benefit preservation.