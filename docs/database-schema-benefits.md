# Benefits Calculation Schema - Sistema de Planillas Perú

## Migración Implementada: 20250105000000_create_benefits_calculation_tables.sql

Esta migración implementa el **sistema completo de beneficios sociales** peruanos: CTS, gratificaciones, vacaciones y liquidaciones con cálculos automáticos según régimen laboral.

## 📋 Tablas Principales Creadas

### 1. `cts_calculations` - Cálculos de CTS
Tabla para cálculos de Compensación por Tiempo de Servicios (mayo y noviembre).

```sql
CREATE TYPE cts_period AS ENUM ('MAY', 'NOVEMBER');
CREATE TYPE benefit_status AS ENUM ('DRAFT', 'CALCULATED', 'APPROVED', 'PAID', 'CANCELLED');

CREATE TABLE cts_calculations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    
    -- Período de CTS
    year INTEGER NOT NULL,
    period cts_period NOT NULL, -- MAY (Nov-Abr) o NOVEMBER (May-Oct)
    period_start_date DATE NOT NULL,
    period_end_date DATE NOT NULL,
    deposit_date DATE, -- Fecha límite de depósito (15 mayo/noviembre)
    
    -- Snapshot del empleado
    employee_basic_salary DECIMAL(10,2) NOT NULL,
    employee_labor_regime_id UUID NOT NULL REFERENCES labor_regimes(id),
    employee_hire_date DATE NOT NULL,
    
    -- Componentes del cálculo CTS
    basic_salary_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    family_allowance_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    gratification_sixth_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00, -- 1/6 gratificación
    computed_salary DECIMAL(10,2) NOT NULL DEFAULT 0.00, -- Remuneración computable
    
    -- Tiempo trabajado
    months_worked DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    days_worked INTEGER NOT NULL DEFAULT 0,
    total_days_in_period INTEGER NOT NULL DEFAULT 0,
    
    -- Monto CTS calculado
    cts_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    regime_cts_rate DECIMAL(4,2) NOT NULL DEFAULT 1.00, -- Tasa según régimen
    
    -- Estado y procesamiento
    status benefit_status NOT NULL DEFAULT 'DRAFT',
    calculation_notes TEXT,
    calculated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    approved_at TIMESTAMP WITH TIME ZONE,
    paid_at TIMESTAMP WITH TIME ZONE,
    
    UNIQUE(company_id, employee_id, year, period)
);
```

**Fórmula CTS Aplicada:**
```
CTS = (Remuneración Computable × Meses Trabajados / 12) × Tasa Régimen

Remuneración Computable = Básico + Asignación Familiar + (1/6 Gratificación)

Tasas por Régimen:
- General (01): 1.0 (100%)
- Pequeña REMYPE (17): 0.5 (50%)
- Construcción Civil (21): 0.15 (15%)
- Micro REMYPE (16): 0.0 (0%)
```

### 2. `gratification_calculations` - Cálculos de Gratificaciones
Tabla para gratificaciones de julio (Fiestas Patrias) y diciembre (Navidad).

```sql
CREATE TYPE gratification_period AS ENUM ('JULY', 'DECEMBER');

CREATE TABLE gratification_calculations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    
    -- Período de gratificación
    year INTEGER NOT NULL,
    period gratification_period NOT NULL, -- JULY (Ene-Jun) o DECEMBER (Jul-Dic)
    period_start_date DATE NOT NULL,
    period_end_date DATE NOT NULL,
    payment_date DATE, -- Fecha límite de pago (15 julio/diciembre)
    
    -- Componentes del cálculo
    basic_salary_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    regular_bonuses_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    computed_salary DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Tiempo trabajado
    months_worked DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    days_worked INTEGER NOT NULL DEFAULT 0,
    total_days_in_period INTEGER NOT NULL DEFAULT 0,
    
    -- Monto gratificación
    gratification_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    regime_gratification_rate DECIMAL(4,2) NOT NULL DEFAULT 1.00,
    
    -- Descuentos
    pension_deduction DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    income_tax_deduction DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    other_deductions DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    total_deductions DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    net_gratification DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Estado
    status benefit_status NOT NULL DEFAULT 'DRAFT',
    
    UNIQUE(company_id, employee_id, year, period)
);
```

**Fórmula Gratificación Aplicada:**
```
Si Meses Trabajados >= 6:
    Gratificación = Remuneración Computable × Tasa Régimen
Si Meses Trabajados < 6:
    Gratificación = (Remuneración Computable × Meses / 6) × Tasa Régimen

Tasas por Régimen:
- General (01): 1.0 (1 remuneración completa)
- Pequeña REMYPE (17): 0.5 (media remuneración)
- Micro REMYPE (16): 0.0 (sin gratificación)
```

### 3. `vacation_balances` - Saldos de Vacaciones
Tabla para control de saldos vacacionales por empleado y año.

```sql
CREATE TABLE vacation_balances (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    
    -- Año vacacional
    vacation_year INTEGER NOT NULL,
    year_start_date DATE NOT NULL, -- Desde fecha de contratación
    year_end_date DATE NOT NULL,   -- Un año después
    
    -- Snapshot del empleado
    employee_basic_salary DECIMAL(10,2) NOT NULL,
    employee_labor_regime_id UUID NOT NULL REFERENCES labor_regimes(id),
    employee_hire_date DATE NOT NULL,
    
    -- Cálculo de vacaciones
    total_vacation_days INTEGER NOT NULL DEFAULT 30, -- 30 general, 15 REMYPE
    earned_days DECIMAL(4,2) NOT NULL DEFAULT 0.00,  -- Días ganados
    used_days DECIMAL(4,2) NOT NULL DEFAULT 0.00,    -- Días usados
    remaining_days DECIMAL(4,2) NOT NULL DEFAULT 0.00, -- Días pendientes
    
    -- Valor monetario
    daily_vacation_rate DECIMAL(10,2) NOT NULL DEFAULT 0.00, -- Salario/30
    monetary_value DECIMAL(10,2) NOT NULL DEFAULT 0.00,      -- Días × Tarifa
    
    -- Compensación vacacional
    compensation_rate DECIMAL(4,2) NOT NULL DEFAULT 1.00, -- 1.33 si no se toman
    total_compensation DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Estado
    is_current BOOLEAN DEFAULT true, -- Solo un balance actual por empleado
    last_calculation_date TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(company_id, employee_id, vacation_year)
);
```

**Días de Vacaciones por Régimen:**
- **General (01)**: 30 días calendario
- **REMYPE (16, 17)**: 15 días calendario
- **Minero (20)**: 30 días calendario
- **Construcción Civil (21)**: 30 días calendario

### 4. `vacation_usage` - Uso de Vacaciones
Tabla para registrar el uso específico de días de vacaciones.

```sql
CREATE TABLE vacation_usage (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    vacation_balance_id UUID NOT NULL REFERENCES vacation_balances(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    
    -- Información del uso
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    days_used DECIMAL(4,2) NOT NULL CHECK (days_used > 0),
    usage_type VARCHAR(20) NOT NULL CHECK (usage_type IN ('VACATION', 'COMPENSATION', 'LIQUIDATION')),
    
    -- Información de pago
    daily_rate DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    total_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Estado
    status benefit_status NOT NULL DEFAULT 'DRAFT',
    notes TEXT
);
```

### 5. `liquidations` - Liquidaciones de Beneficios
Tabla para liquidaciones completas al cese del empleado.

```sql
CREATE TABLE liquidations (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    
    -- Información del cese
    termination_date DATE NOT NULL,
    termination_reason VARCHAR(100) NOT NULL,
    termination_type VARCHAR(20) NOT NULL CHECK (termination_type IN ('VOLUNTARY', 'DISMISSAL', 'MUTUAL', 'RETIREMENT')),
    
    -- Snapshot del empleado
    employee_basic_salary DECIMAL(10,2) NOT NULL,
    employee_labor_regime_id UUID NOT NULL REFERENCES labor_regimes(id),
    employee_hire_date DATE NOT NULL,
    years_of_service DECIMAL(6,2) NOT NULL DEFAULT 0.00,
    
    -- Cálculos de beneficios
    vacation_pay DECIMAL(10,2) NOT NULL DEFAULT 0.00,        -- Vacaciones no gozadas
    truncated_gratification DECIMAL(10,2) NOT NULL DEFAULT 0.00, -- Gratificación trunca
    cts_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,          -- CTS acumulada
    indemnification DECIMAL(10,2) NOT NULL DEFAULT 0.00,     -- Indemnización por despido
    other_benefits DECIMAL(10,2) NOT NULL DEFAULT 0.00,      -- Otros beneficios
    total_benefits DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Descuentos
    pending_loans DECIMAL(10,2) NOT NULL DEFAULT 0.00,       -- Préstamos pendientes
    other_deductions DECIMAL(10,2) NOT NULL DEFAULT 0.00,    -- Otros descuentos
    total_deductions DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Monto neto
    net_amount DECIMAL(10,2) NOT NULL DEFAULT 0.00,
    
    -- Estado
    status benefit_status NOT NULL DEFAULT 'DRAFT',
    
    UNIQUE(company_id, employee_id, termination_date)
);
```

**Indemnización por Despido según Régimen:**
- **General (01)**: 1.5 sueldos × años (máx. 12 sueldos)
- **Micro REMYPE (16)**: 10 días × años (máx. 90 días)
- **Pequeña REMYPE (17)**: 20 días × años (máx. 120 días)

## 🔧 Funciones de Cálculo Especializadas

### `calculate_cts(employee_uuid, year, period)`
Calcula CTS completa para un empleado en un período específico.

```sql
SELECT calculate_cts('employee-uuid', 2025, 'MAY');
-- Retorna: UUID del cálculo CTS creado/actualizado
```

**Proceso de Cálculo:**
1. **Obtiene datos del empleado** (salario, régimen, fecha contratación)
2. **Calcula período** (Nov-Abr para mayo, May-Oct para noviembre)
3. **Ajusta fechas** si fue contratado durante el período
4. **Calcula remuneración computable** (básico + asignación + 1/6 gratificación)
5. **Aplica fórmula CTS** con tasa según régimen
6. **Inserta/actualiza** el registro

### `calculate_gratification(employee_uuid, year, period)`
Calcula gratificación completa para un empleado.

```sql
SELECT calculate_gratification('employee-uuid', 2025, 'JULY');
-- Retorna: UUID del cálculo gratificación creado/actualizado
```

**Proceso de Cálculo:**
1. **Determina período** (Ene-Jun para julio, Jul-Dic para diciembre)
2. **Calcula meses trabajados** en el período
3. **Aplica regla 6 meses** (completa o proporcional)
4. **Calcula descuentos** (pensión, impuesto renta si aplica)
5. **Determina monto neto** después de descuentos

### `calculate_vacation_balance(employee_uuid, vacation_year)`
Calcula saldo vacacional para un año específico.

```sql
SELECT calculate_vacation_balance('employee-uuid', 2025);
-- Retorna: UUID del balance vacacional creado/actualizado
```

**Proceso de Cálculo:**
1. **Calcula año vacacional** desde fecha de contratación
2. **Determina días ganados** (30 general, 15 REMYPE)
3. **Obtiene días usados** de la tabla vacation_usage
4. **Calcula días restantes** y valor monetario
5. **Aplica compensación** (1.33 si no se toman)

### `calculate_liquidation(employee_uuid, termination_date, reason, type)`
Calcula liquidación completa al cese del empleado.

```sql
SELECT calculate_liquidation(
    'employee-uuid', 
    '2025-06-30', 
    'Renuncia voluntaria', 
    'VOLUNTARY'
);
-- Retorna: UUID de la liquidación creada/actualizada
```

**Componentes Calculados:**
1. **Vacaciones no gozadas** - Días pendientes × tarifa diaria
2. **Gratificación trunca** - Proporcional a meses trabajados
3. **CTS acumulada** - Último cálculo disponible
4. **Indemnización** - Según tipo de cese y régimen
5. **Descuentos** - Préstamos y otros pendientes

## 📊 Casos de Uso Implementados

### 1. CTS Empleado General - Período Completo
```sql
-- Empleado régimen general, 6 meses completos, salario S/1,500
SELECT calculate_cts('employee-uuid', 2025, 'MAY');

-- Resultado esperado:
-- basic_salary_amount: 1500.00
-- family_allowance_amount: 113.00 (si tiene hijos)
-- gratification_sixth_amount: 250.00 (1500/6)
-- computed_salary: 1863.00
-- months_worked: 6.00
-- cts_amount: 931.50 (1863 × 6/12 × 1.0)
```

### 2. CTS Empleado REMYPE Pequeña Empresa
```sql
-- Empleado pequeña REMYPE, tasa 50%
-- computed_salary: 1863.00, months_worked: 6.00, rate: 0.5
-- cts_amount: 465.75 (1863 × 6/12 × 0.5)
```

### 3. Gratificación Empleado con 4 Meses
```sql
-- Empleado con 4 meses trabajados (menos de 6)
SELECT calculate_gratification('employee-uuid', 2025, 'JULY');

-- Resultado esperado:
-- computed_salary: 1500.00
-- months_worked: 4.00
-- gratification_amount: 1000.00 (1500 × 4/6 × 1.0)
-- pension_deduction: 130.00 (13% ONP)
-- net_gratification: 870.00
```

### 4. Balance Vacacional REMYPE
```sql
-- Empleado REMYPE, 15 días anuales
SELECT calculate_vacation_balance('employee-uuid', 2025);

-- Resultado esperado:
-- total_vacation_days: 15
-- earned_days: 15.00 (año completo)
-- used_days: 5.00 (días ya tomados)
-- remaining_days: 10.00
-- daily_vacation_rate: 50.00 (1500/30)
-- monetary_value: 500.00 (10 × 50)
```

### 5. Liquidación por Despido
```sql
-- Empleado despedido, 3 años de servicio, régimen general
SELECT calculate_liquidation(
    'employee-uuid', 
    '2025-06-30', 
    'Despido por falta grave', 
    'DISMISSAL'
);

-- Resultado esperado:
-- vacation_pay: 500.00 (días pendientes)
-- truncated_gratification: 750.00 (6 meses × 1500/12)
-- cts_amount: 931.50 (último cálculo)
-- indemnification: 6750.00 (1500 × 1.5 × 3 años)
-- total_benefits: 8931.50
-- net_amount: 8931.50 (sin descuentos)
```

## 🔐 Row Level Security (RLS)

### Políticas de Beneficios
- **SELECT**: Solo beneficios de empresas donde el usuario es miembro
- **INSERT/UPDATE**: Solo HR_MANAGER o superior puede gestionar
- **DELETE**: Solo OWNER puede eliminar registros

### Políticas de Vacaciones
- **SELECT**: Todos los usuarios de la empresa pueden ver
- **MODIFY**: HR_ASSISTANT o superior puede gestionar uso de vacaciones

## 📈 Optimizaciones de Performance

### Índices Estratégicos
- `idx_cts_calculations_company_period` - Consultas por empresa y período
- `idx_gratification_calculations_year_period` - Gratificaciones por año
- `idx_vacation_balances_current` - Balances actuales
- `idx_liquidations_termination_date` - Liquidaciones por fecha

### Cálculos Optimizados
- **Snapshots de empleado** - Datos fijos al momento del cálculo
- **Períodos precalculados** - Fechas automáticas según normativa
- **Tasas por régimen** - Aplicación automática según labor_regimes

## 🚀 Integración con Frontend

### Calcular CTS Masivo
```typescript
// Calcular CTS para todos los empleados activos
const employees = await getActiveEmployees('company-uuid')
for (const employee of employees) {
  await calculateCTS(employee.id, 2025, 'MAY')
}
```

### Procesar Gratificaciones
```typescript
// Procesar gratificaciones de julio
const gratificationId = await calculateGratification(
  'employee-uuid', 
  2025, 
  'JULY'
)

// Aprobar y marcar como pagada
await approveGratification(gratificationId)
await markGratificationAsPaid(gratificationId)
```

### Gestionar Vacaciones
```typescript
// Actualizar balance vacacional
await calculateVacationBalance('employee-uuid', 2025)

// Registrar uso de vacaciones
await recordVacationUsage({
  employee_id: 'employee-uuid',
  start_date: '2025-07-01',
  end_date: '2025-07-15',
  days_used: 15,
  usage_type: 'VACATION'
})
```

### Procesar Liquidación
```typescript
// Calcular liquidación completa
const liquidationId = await calculateLiquidation(
  'employee-uuid',
  '2025-06-30',
  'Renuncia voluntaria',
  'VOLUNTARY'
)

// Generar documento de liquidación
await generateLiquidationDocument(liquidationId)
```

## 📋 Validaciones Implementadas

### Validaciones de Datos
- ✅ **Períodos únicos**: Un cálculo por empleado por período
- ✅ **Fechas lógicas**: Fecha fin posterior a fecha inicio
- ✅ **Montos positivos**: Beneficios y compensaciones no negativos
- ✅ **Balance vacacional**: Días restantes = ganados - usados

### Validaciones de Negocio
- ✅ **Regímenes aplicables**: Tasas según labor_regimes
- ✅ **Períodos correctos**: CTS (mayo/noviembre), gratificaciones (julio/diciembre)
- ✅ **Indemnización válida**: Según tipo de cese y régimen
- ✅ **Fechas límite**: Depósitos y pagos según normativa

## 📝 Próximos Pasos

Con estas tablas implementadas, el sistema puede ahora:

1. ✅ **Calcular CTS** automáticamente cada semestre
2. ✅ **Procesar gratificaciones** de julio y diciembre
3. ✅ **Gestionar vacaciones** con saldos actualizados
4. ✅ **Generar liquidaciones** completas al cese
5. ✅ **Aplicar regímenes** laborales específicos
6. ✅ **Controlar estados** de procesamiento y pago

### Siguiente Recomendación: **Tarea 11.6**
Crear tablas de parámetros legales y configuraciones que mantengan actualizados todos los valores normativos.

## 🔗 Referencias

- **Decreto Supremo 001-97-TR** - CTS
- **Ley 27735** - Gratificaciones
- **Decreto Legislativo 728** - Vacaciones
- **Decreto Legislativo 1086** - REMYPE
- **docs/regimenes-laborales-peru.md** - Regímenes específicos