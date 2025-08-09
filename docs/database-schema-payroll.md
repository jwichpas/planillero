# Payroll and Calculation Schema - Sistema de Planillas Perú

## Migración Implementada: 20250104000000_create_payroll_and_calculation_tables.sql

Esta migración implementa el **sistema completo de planillas y cálculos salariales** con integración a asistencias, regímenes laborales y parámetros legales peruanos.

## 📋 Tablas Principales Creadas

### 1. `payroll_periods` - Períodos de Planilla
Tabla para gestionar períodos mensuales de planilla por empresa.

```sql
CREATE TABLE payroll_periods (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    year INTEGER NOT NULL CHECK (year >= 2020 AND year <= 2050),
    month INTEGER NOT NULL CHECK (month >= 1 AND month <= 12),
    period_name VARCHAR(50) NOT NULL, -- "Enero 2025", "Febrero 2025"
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    payment_date DATE,
    is_closed BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    UNIQUE(company_id, year, month)
);
```

**Características:**
- ✅ **Único por empresa/mes**: Previene duplicados
- ✅ **Control de fechas**: Validación de rango de fechas
- ✅ **Estado de cierre**: Previene modificaciones posteriores
- ✅ **Auditoría**: Registro de quién creó el período

### 2. `payrolls` - Planillas (Cabecera)
Tabla principal de planillas con totales consolidados.

```sql
CREATE TYPE payroll_status AS ENUM (
    'DRAFT',        -- Borrador
    'CALCULATED',   -- Calculada
    'APPROVED',     -- Aprobada
    'PAID',         -- Pagada
    'CANCELLED'     -- Cancelada
);

CREATE TABLE payrolls (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    payroll_period_id UUID NOT NULL REFERENCES payroll_periods(id) ON DELETE CASCADE,
    
    payroll_number VARCHAR(20) NOT NULL,
    description TEXT,
    status payroll_status NOT NULL DEFAULT 'DRAFT',
    
    -- Totales consolidados (calculados automáticamente)
    total_employees INTEGER NOT NULL DEFAULT 0,
    total_gross_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    total_net_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    total_deductions DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    total_employer_contributions DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    
    -- Control de procesamiento
    calculated_at TIMESTAMP WITH TIME ZONE,
    approved_at TIMESTAMP WITH TIME ZONE,
    paid_at TIMESTAMP WITH TIME ZONE,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    approved_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    UNIQUE(company_id, payroll_period_id, payroll_number)
);
```

**Estados de Planilla:**
- **DRAFT**: Borrador, se puede modificar
- **CALCULATED**: Calculada, lista para revisión
- **APPROVED**: Aprobada, lista para pago
- **PAID**: Pagada, no se puede modificar
- **CANCELLED**: Cancelada

### 3. `payroll_calculations` - Cálculos por Empleado
Tabla de cálculos individuales con todos los componentes salariales.

```sql
CREATE TABLE payroll_calculations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    payroll_id UUID NOT NULL REFERENCES payrolls(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    
    -- Snapshot del empleado al momento del cálculo
    employee_basic_salary DECIMAL(10,2) NOT NULL,
    employee_labor_regime_id UUID NOT NULL REFERENCES labor_regimes(id),
    employee_has_family_allowance BOOLEAN NOT NULL DEFAULT false,
    
    -- Datos de asistencia
    attendance_summary_id UUID REFERENCES attendance_summaries(id),
    worked_days DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    absent_days INTEGER NOT NULL DEFAULT 0,
    late_days INTEGER NOT NULL DEFAULT 0,
    overtime_hours DECIMAL(6,2) NOT NULL DEFAULT 0.00,
    
    -- Cálculos de ingresos
    basic_salary_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    family_allowance_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    overtime_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    bonuses_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    other_income_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    gross_salary DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Descuentos del empleado
    pension_deduction DECIMAL(10,2) NOT NULL DEFAULT 0.00,      -- ONP/AFP
    health_deduction DECIMAL(10,2) NOT NULL DEFAULT 0.00,       -- Usualmente 0
    income_tax_deduction DECIMAL(10,2) NOT NULL DEFAULT 0.00,   -- 5ta categoría
    absence_deduction DECIMAL(10,2) NOT NULL DEFAULT 0.00,      -- Faltas
    late_deduction DECIMAL(10,2) NOT NULL DEFAULT 0.00,         -- Tardanzas
    advance_deduction DECIMAL(10,2) NOT NULL DEFAULT 0.00,      -- Adelantos
    other_deductions DECIMAL(10,2) NOT NULL DEFAULT 0.00,       -- Otros
    total_deductions DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    net_salary DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Aportes del empleador
    essalud_contribution DECIMAL(10,2) NOT NULL DEFAULT 0.00,   -- 9%
    sctr_contribution DECIMAL(10,2) NOT NULL DEFAULT 0.00,      -- Variable
    senati_contribution DECIMAL(10,2) NOT NULL DEFAULT 0.00,    -- 0.75%
    sencico_contribution DECIMAL(10,2) NOT NULL DEFAULT 0.00,   -- 0.2%
    total_employer_contributions DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    calculation_notes TEXT,
    is_active BOOLEAN DEFAULT true,
    calculated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(payroll_id, employee_id)
);
```

**Componentes del Cálculo:**

#### **Ingresos:**
- `basic_salary_amount`: Salario básico proporcional a días trabajados
- `family_allowance_amount`: Asignación familiar (S/113 si aplica)
- `overtime_amount`: Horas extras (25% diurnas, 35% nocturnas)
- `bonuses_amount`: Bonificaciones adicionales
- `gross_salary`: Total de ingresos

#### **Descuentos:**
- `pension_deduction`: ONP (13%) o AFP (~10%)
- `absence_deduction`: Faltas y suspensiones perfectas
- `late_deduction`: Descuentos por tardanzas
- `advance_deduction`: Adelantos de sueldo
- `net_salary`: Salario neto después de descuentos

#### **Aportes del Empleador:**
- `essalud_contribution`: EsSalud (9%)
- `sctr_contribution`: SCTR (1.23% + 1.00% si aplica)
- `senati_contribution`: SENATI (0.75%)
- `sencico_contribution`: SENCICO (0.2% construcción)

### 4. `payroll_items` - Desglose Detallado
Tabla para el desglose detallado usando códigos SUNAT (Tabla 22).

```sql
CREATE TABLE payroll_items (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    payroll_calculation_id UUID NOT NULL REFERENCES payroll_calculations(id) ON DELETE CASCADE,
    
    -- Información del concepto SUNAT (Tabla 22)
    concept_code VARCHAR(4) NOT NULL, -- 0101, 0201, etc.
    concept_name VARCHAR(255) NOT NULL,
    concept_type VARCHAR(20) NOT NULL CHECK (concept_type IN ('INCOME', 'DEDUCTION', 'CONTRIBUTION')),
    
    -- Montos
    calculated_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    paid_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Detalles del cálculo
    base_amount DECIMAL(10,2),     -- Base para cálculos porcentuales
    rate DECIMAL(5,2),             -- Tasa porcentual si aplica
    quantity DECIMAL(8,2),         -- Cantidad (horas, días, etc.)
    unit_value DECIMAL(10,2),      -- Valor unitario
    
    -- Metadatos
    calculation_formula TEXT,
    notes TEXT,
    is_taxable BOOLEAN DEFAULT true,
    affects_cts BOOLEAN DEFAULT true,
    affects_gratification BOOLEAN DEFAULT true
);
```

**Códigos SUNAT Principales:**
- `0121`: Remuneración básica
- `0201`: Asignación familiar
- `0105/0106`: Horas extras (25%/35%)
- `0601`: Aporte AFP
- `0613`: Aporte ONP
- `0617`: Impuesto a la renta 5ta categoría

### 5. `legal_parameters` - Parámetros Legales
Tabla de parámetros legales actualizables con vigencia temporal.

```sql
CREATE TABLE legal_parameters (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    parameter_key VARCHAR(50) NOT NULL UNIQUE,
    parameter_name VARCHAR(255) NOT NULL,
    parameter_value DECIMAL(10,4) NOT NULL,
    parameter_unit VARCHAR(20) NOT NULL CHECK (parameter_unit IN ('PERCENTAGE', 'AMOUNT', 'DAYS', 'MULTIPLIER')),
    effective_date DATE NOT NULL,
    end_date DATE,
    legal_reference TEXT,
    description TEXT,
    is_active BOOLEAN DEFAULT true
);
```

**Parámetros Precargados (2025):**

| Parámetro | Valor | Unidad | Descripción |
|-----------|-------|--------|-------------|
| RMV | 1,130.00 | AMOUNT | Remuneración Mínima Vital |
| UIT | 5,150.00 | AMOUNT | Unidad Impositiva Tributaria |
| FAMILY_ALLOWANCE | 113.00 | AMOUNT | Asignación Familiar (10% RMV) |
| ESSALUD_RATE | 9.00 | PERCENTAGE | Aporte EsSalud |
| ONP_RATE | 13.00 | PERCENTAGE | Descuento ONP |
| AFP_AVERAGE_RATE | 10.00 | PERCENTAGE | Promedio AFP |
| OVERTIME_RATE_25 | 25.00 | PERCENTAGE | Horas extras diurnas |
| OVERTIME_RATE_35 | 35.00 | PERCENTAGE | Horas extras nocturnas |
| MINING_WAGE_MULTIPLIER | 1.25 | MULTIPLIER | Salario mínimo minero |
| SENATI_RATE | 0.75 | PERCENTAGE | Aporte SENATI |
| SENCICO_RATE | 0.20 | PERCENTAGE | Aporte SENCICO |

## 🔧 Funciones de Cálculo Especializadas

### `get_legal_parameter(param_key, reference_date)`
Obtiene el valor vigente de un parámetro legal en una fecha específica.

```sql
SELECT get_legal_parameter('RMV', '2025-01-01');
-- Retorna: 1130.00
```

### `calculate_basic_salary(monthly_salary, worked_days, total_days)`
Calcula salario básico proporcional a días trabajados.

```sql
SELECT calculate_basic_salary(1500.00, 28.5, 30);
-- Retorna: 1425.00 (1500 * 28.5 / 30)
```

**Fórmula Aplicada:**
```
Salario Proporcional = (Salario Mensual / 30) × Días Trabajados
```

### `calculate_family_allowance_amount(has_allowance, worked_days, total_days)`
Calcula asignación familiar proporcional.

```sql
SELECT calculate_family_allowance_amount(true, 28.5, 30);
-- Retorna: 107.35 (113 * 28.5 / 30)
```

### `calculate_overtime_amount(monthly_salary, overtime_hours, is_night)`
Calcula monto de horas extras con recargo correspondiente.

```sql
SELECT calculate_overtime_amount(1500.00, 10.0, false);
-- Retorna: 78.13 (1500/30/8 * 1.25 * 10)
```

**Fórmulas Aplicadas:**
```
Tarifa Horaria = Salario Mensual / 30 días / 8 horas
Horas Extras Diurnas = Tarifa Horaria × 1.25 × Horas
Horas Extras Nocturnas = Tarifa Horaria × 1.35 × Horas
```

### `calculate_pension_deduction(gross_salary, pension_type)`
Calcula descuento previsional según sistema.

```sql
SELECT calculate_pension_deduction(2000.00, 'ONP');
-- Retorna: 260.00 (2000 * 13%)

SELECT calculate_pension_deduction(2000.00, 'AFP');
-- Retorna: 200.00 (2000 * 10%)
```

### `calculate_employer_contributions(gross_salary, labor_regime_code)`
Calcula todos los aportes del empleador según régimen.

```sql
SELECT * FROM calculate_employer_contributions(2000.00, '01');
-- Retorna: essalud=180.00, sctr=0.00, senati=15.00, sencico=0.00, total=195.00

SELECT * FROM calculate_employer_contributions(2000.00, '20'); -- Minero
-- Retorna: essalud=180.00, sctr=44.60, senati=15.00, sencico=0.00, total=239.60
```

### `calculate_employee_payroll(employee_uuid, payroll_uuid, attendance_summary_uuid)`
Función principal que calcula la planilla completa de un empleado.

```sql
SELECT calculate_employee_payroll(
    'employee-uuid', 
    'payroll-uuid', 
    'attendance-summary-uuid'
);
-- Retorna: UUID del cálculo creado/actualizado
```

**Proceso Completo:**
1. **Obtiene datos del empleado** (salario, régimen, beneficios)
2. **Obtiene datos de asistencia** (días trabajados, horas extras, faltas)
3. **Calcula ingresos** (básico, asignación familiar, horas extras)
4. **Calcula descuentos** (pensión, faltas, tardanzas)
5. **Calcula aportes empleador** (EsSalud, SCTR, SENATI, SENCICO)
6. **Inserta/actualiza** el registro de cálculo

### `update_payroll_totals(payroll_uuid)`
Actualiza los totales consolidados de una planilla.

```sql
SELECT update_payroll_totals('payroll-uuid');
-- Actualiza automáticamente los totales en la tabla payrolls
```

## 🔄 Triggers Automáticos

### `trigger_update_payroll_totals()`
Se ejecuta automáticamente cuando se modifican los cálculos individuales:

1. **Recalcula totales** de empleados, montos brutos, netos, descuentos
2. **Actualiza la planilla** con los nuevos totales
3. **Mantiene consistencia** entre cálculos individuales y totales

## 📊 Casos de Uso Implementados

### 1. Empleado Régimen General - Mes Completo
```sql
-- Empleado con salario S/1,500, 30 días trabajados, sin horas extras
SELECT calculate_employee_payroll('employee-uuid', 'payroll-uuid', 'attendance-uuid');

-- Resultado esperado:
-- basic_salary_amount: 1500.00
-- family_allowance_amount: 113.00 (si tiene hijos)
-- overtime_amount: 0.00
-- gross_salary: 1613.00
-- pension_deduction: 209.69 (13% ONP)
-- net_salary: 1403.31
-- essalud_contribution: 145.17 (9%)
```

### 2. Empleado con Faltas y Horas Extras
```sql
-- Empleado faltó 2 días, trabajó 10 horas extras diurnas
-- worked_days: 28.0, overtime_hours: 10.0, absence_deduction: 100.00

-- Resultado esperado:
-- basic_salary_amount: 1400.00 (1500 * 28/30)
-- overtime_amount: 78.13 (horas extras 25%)
-- absence_deduction: 100.00 (faltas)
-- gross_salary: 1591.13
-- net_salary: 1284.44
```

### 3. Empleado Minero con SCTR
```sql
-- Empleado régimen minero (código 20)
-- Salario mínimo: S/1,412.50 (RMV * 1.25)

-- Resultado esperado:
-- essalud_contribution: 127.13 (9%)
-- sctr_contribution: 31.56 (2.23%)
-- senati_contribution: 10.59 (0.75%)
-- total_employer_contributions: 169.28
```

### 4. Empleado Construcción Civil con SENCICO
```sql
-- Empleado régimen construcción (código 21)

-- Resultado esperado:
-- essalud_contribution: 135.00 (9%)
-- sencico_contribution: 3.00 (0.2%)
-- senati_contribution: 11.25 (0.75%)
-- total_employer_contributions: 149.25
```

## 🔐 Row Level Security (RLS)

### Políticas de Planillas
- **SELECT**: Solo planillas de empresas donde el usuario es miembro
- **INSERT/UPDATE**: Solo HR_MANAGER o superior puede gestionar
- **DELETE**: Solo OWNER puede eliminar planillas

### Políticas de Cálculos
- **SELECT**: Solo cálculos de planillas de sus empresas
- **MODIFY**: Solo HR_MANAGER o superior

### Políticas de Parámetros Legales
- **SELECT**: Todos los usuarios autenticados
- **MODIFY**: Solo administradores del sistema

## 📈 Optimizaciones de Performance

### Índices Estratégicos
- `idx_payrolls_company_period` - Consultas por empresa y período
- `idx_payroll_calculations_payroll_id` - Cálculos por planilla
- `idx_payroll_calculations_employee_id` - Historial por empleado
- `idx_payroll_items_concept_code` - Búsqueda por concepto SUNAT

### Cálculos Optimizados
- **Totales automáticos**: Trigger actualiza totales de planilla
- **Parámetros cacheados**: Función optimizada para obtener parámetros
- **Cálculos en lote**: Función para procesar múltiples empleados

## 🚀 Integración con Frontend

### Crear Período de Planilla
```typescript
const period = await createPayrollPeriod({
  company_id: 'company-uuid',
  year: 2025,
  month: 1,
  period_name: 'Enero 2025',
  start_date: '2025-01-01',
  end_date: '2025-01-31',
  payment_date: '2025-02-05'
})
```

### Generar Planilla
```typescript
const payroll = await createPayroll({
  company_id: 'company-uuid',
  payroll_period_id: 'period-uuid',
  payroll_number: 'PLN-2025-001',
  description: 'Planilla Enero 2025'
})
```

### Calcular Empleado
```typescript
const calculationId = await calculateEmployeePayroll(
  'employee-uuid',
  'payroll-uuid',
  'attendance-summary-uuid'
)
```

### Procesar Planilla Completa
```typescript
// Calcular todos los empleados activos
const employees = await getActiveEmployees('company-uuid')
for (const employee of employees) {
  await calculateEmployeePayroll(
    employee.id,
    payrollId,
    employee.attendance_summary_id
  )
}

// Actualizar totales automáticamente (trigger)
// Cambiar estado a CALCULATED
await updatePayrollStatus(payrollId, 'CALCULATED')
```

### Aprobar y Pagar
```typescript
// Aprobar planilla
await approvePayroll(payrollId, userId)

// Marcar como pagada
await markPayrollAsPaid(payrollId)
```

## 📋 Validaciones Implementadas

### Validaciones de Datos
- ✅ **Montos positivos**: Salarios y descuentos no negativos
- ✅ **Períodos únicos**: Un período por empresa por mes
- ✅ **Empleado único**: Un cálculo por empleado por planilla
- ✅ **Estados válidos**: Transiciones de estado controladas

### Validaciones de Negocio
- ✅ **Parámetros vigentes**: Solo parámetros activos en fecha
- ✅ **Regímenes aplicables**: Aportes según régimen laboral
- ✅ **Límites legales**: Validación de límites SUNAT
- ✅ **Consistencia**: Totales coinciden con cálculos individuales

## 🧪 Casos de Prueba

### Cálculo Básico
```sql
-- Empleado estándar, mes completo
SELECT calculate_basic_salary(1500.00, 30.0, 30);
-- Esperado: 1500.00

SELECT calculate_family_allowance_amount(true, 30.0, 30);
-- Esperado: 113.00
```

### Horas Extras
```sql
-- 8 horas extras diurnas
SELECT calculate_overtime_amount(1500.00, 8.0, false);
-- Esperado: 62.50 (1500/30/8 * 1.25 * 8)
```

### Descuentos
```sql
-- ONP sobre salario bruto
SELECT calculate_pension_deduction(1613.00, 'ONP');
-- Esperado: 209.69 (1613 * 13%)
```

### Aportes Empleador
```sql
-- Régimen general
SELECT * FROM calculate_employer_contributions(1613.00, '01');
-- Esperado: essalud=145.17, senati=12.10, total=157.27
```

## 📝 Próximos Pasos

Con estas tablas implementadas, el sistema puede ahora:

1. ✅ **Procesar planillas** mensuales completas
2. ✅ **Calcular salarios** con todos los componentes
3. ✅ **Aplicar regímenes** laborales específicos
4. ✅ **Integrar asistencias** con descuentos automáticos
5. ✅ **Generar aportes** del empleador correctos
6. ✅ **Mantener parámetros** legales actualizados

### Siguiente Recomendación: **Tarea 11.5**
Crear tablas de beneficios sociales (CTS, gratificaciones, vacaciones, liquidaciones) que utilizarán estos cálculos de planilla.

## 🔗 Referencias

- **docs/regimenes-laborales-peru.md** - Regímenes laborales específicos
- **docs/sunat-tabla22-conceptos.md** - Códigos SUNAT para conceptos
- **Decreto Supremo 001-97-TR** - Ley de Productividad y Competitividad Laboral
- **Ley 26790** - EsSalud
- **Decreto Legislativo 19990** - ONP
- **Decreto Supremo 054-97-EF** - AFP