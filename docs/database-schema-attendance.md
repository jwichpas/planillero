# Attendance and Suspension Schema - Sistema de Planillas Perú

## Migración Implementada: 20250103000000_create_attendance_and_suspension_tables.sql

Esta migración implementa el **sistema completo de asistencias y suspensiones** con los 35 tipos de suspensión de SUNAT (Tabla 21) y exportación PLAME.

## 📋 Tablas Principales Creadas

### 1. `suspension_types` - Tipos de Suspensión (SUNAT Tabla 21)
Catálogo completo de los 35 tipos de suspensión laboral según normativa peruana.

```sql
CREATE TABLE suspension_types (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE, -- 01-35
    description TEXT NOT NULL,
    abbreviated_description VARCHAR(100) NOT NULL,
    type VARCHAR(20) NOT NULL CHECK (type IN ('PERFECT', 'IMPERFECT')),
    is_subsidized BOOLEAN NOT NULL DEFAULT false,
    category VARCHAR(2) NOT NULL CHECK (category IN ('SP', 'SI')), -- S.P. o S.I.
    affects_payroll BOOLEAN NOT NULL DEFAULT true,
    legal_reference TEXT,
    is_active BOOLEAN DEFAULT true
);
```

**Tipos de Suspensión Implementados:**

| Código | Descripción | Tipo | Subsidiado | Categoría |
|--------|-------------|------|------------|-----------|
| 01 | Licencia sindical | IMPERFECT | ✅ | SI |
| 02 | Licencia por paternidad | IMPERFECT | ✅ | SI |
| 03 | Licencia por adopción | IMPERFECT | ✅ | SI |
| 04 | Licencia por fallecimiento familiar | IMPERFECT | ✅ | SI |
| 05 | Licencia por enfermedad familiar | IMPERFECT | ✅ | SI |
| 09 | Licencia por motivos particulares | PERFECT | ❌ | SP |
| 10 | Licencia por enfermedad | IMPERFECT | ✅ | SI |
| 11 | Licencia por accidente de trabajo | IMPERFECT | ✅ | SI |
| 13 | Licencia pre natal | IMPERFECT | ✅ | SI |
| 14 | Licencia post natal | IMPERFECT | ✅ | SI |
| 16 | Suspensión disciplinaria | PERFECT | ❌ | SP |
| 20 | Suspensión por fuerza mayor | PERFECT | ❌ | SP |
| 28 | Suspensión por huelga | PERFECT | ❌ | SP |
| 31 | Descanso vacacional | IMPERFECT | ✅ | SI |
| ... | (31 tipos más) | ... | ... | ... |

**Clasificación:**
- **PERFECT** (Suspensión Perfecta): Sin pago de remuneración
- **IMPERFECT** (Suspensión Imperfecta): Con subsidio o pago
- **SP** (Sin Pago): No genera remuneración
- **SI** (Subsidiado): Genera pago o subsidio

### 2. `attendance_records` - Registros de Asistencia
Tabla principal para el registro diario de asistencias con cálculo automático de horas.

```sql
CREATE TYPE attendance_status AS ENUM (
    'PRESENT',     -- Presente
    'ABSENT',      -- Ausente
    'LATE',        -- Tardanza
    'PERMISSION',  -- Permiso
    'VACATION',    -- Vacaciones
    'SICK_LEAVE',  -- Licencia médica
    'SUSPENSION',  -- Suspensión
    'HOLIDAY',     -- Feriado
    'REST_DAY'     -- Día de descanso
);

CREATE TABLE attendance_records (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    attendance_date DATE NOT NULL,
    status attendance_status NOT NULL DEFAULT 'PRESENT',
    suspension_type_id UUID REFERENCES suspension_types(id),
    
    -- Control de horarios
    check_in_time TIME,
    check_out_time TIME,
    scheduled_start_time TIME DEFAULT '08:00:00',
    scheduled_end_time TIME DEFAULT '17:00:00',
    
    -- Campos calculados automáticamente
    worked_hours DECIMAL(4,2) DEFAULT 0.00,
    ordinary_hours DECIMAL(4,2) DEFAULT 0.00,
    overtime_hours DECIMAL(4,2) DEFAULT 0.00,
    ordinary_minutes INTEGER DEFAULT 0,
    overtime_minutes INTEGER DEFAULT 0,
    late_minutes INTEGER DEFAULT 0,
    
    -- Información adicional
    notes TEXT,
    is_holiday BOOLEAN DEFAULT false,
    is_rest_day BOOLEAN DEFAULT false,
    
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    
    UNIQUE(company_id, employee_id, attendance_date)
);
```

**Características Especiales:**
- ✅ **Cálculo automático de horas**: Trigger que calcula horas trabajadas
- ✅ **Validación de horarios**: Check-out debe ser posterior a check-in
- ✅ **Límites de horas**: Máximo 24h trabajadas, 8h ordinarias, 16h extras
- ✅ **Suspensión requerida**: Si status es SUSPENSION, debe tener suspension_type_id
- ✅ **Único por día**: Un registro por empleado por fecha

### 3. `attendance_summaries` - Resúmenes Mensuales
Tabla de resúmenes calculados para optimizar consultas de planilla.

```sql
CREATE TABLE attendance_summaries (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    year INTEGER NOT NULL,
    month INTEGER NOT NULL,
    
    -- Resumen de días
    total_days INTEGER NOT NULL DEFAULT 0,
    present_days INTEGER NOT NULL DEFAULT 0,
    absent_days INTEGER NOT NULL DEFAULT 0,
    late_days INTEGER NOT NULL DEFAULT 0,
    vacation_days INTEGER NOT NULL DEFAULT 0,
    sick_leave_days INTEGER NOT NULL DEFAULT 0,
    suspension_days INTEGER NOT NULL DEFAULT 0,
    holiday_days INTEGER NOT NULL DEFAULT 0,
    rest_days INTEGER NOT NULL DEFAULT 0,
    
    -- Desglose de suspensiones
    perfect_suspension_days INTEGER NOT NULL DEFAULT 0,      -- Sin pago
    imperfect_suspension_days INTEGER NOT NULL DEFAULT 0,    -- Subsidiado
    non_subsidized_suspension_days INTEGER NOT NULL DEFAULT 0,
    subsidized_suspension_days INTEGER NOT NULL DEFAULT 0,
    
    -- Resumen de horas
    total_worked_hours DECIMAL(6,2) NOT NULL DEFAULT 0.00,
    total_ordinary_hours DECIMAL(6,2) NOT NULL DEFAULT 0.00,
    total_overtime_hours DECIMAL(6,2) NOT NULL DEFAULT 0.00,
    total_late_minutes INTEGER NOT NULL DEFAULT 0,
    
    -- Días efectivamente laborados (para cálculos salariales)
    effective_worked_days DECIMAL(4,2) NOT NULL DEFAULT 0.00,
    
    -- Descuentos calculados
    absence_deduction_amount DECIMAL(10,2) DEFAULT 0.00,
    late_deduction_amount DECIMAL(10,2) DEFAULT 0.00,
    
    calculated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(company_id, employee_id, year, month)
);
```

**Campos Clave:**
- `effective_worked_days`: Días que generan pago (presente + suspensiones imperfectas)
- `perfect_suspension_days`: Días sin pago que se descuentan del salario
- `absence_deduction_amount`: Monto a descontar por faltas y suspensiones perfectas

### 4. `working_day_records` - Registros PLAME (Estructura 14)
Tabla para exportación de jornadas laborales a SUNAT en formato PLAME.

```sql
CREATE TABLE working_day_records (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    year INTEGER NOT NULL,
    month INTEGER NOT NULL,
    
    -- Identificación del empleado para PLAME
    document_type_code VARCHAR(2) NOT NULL,
    document_number VARCHAR(15) NOT NULL,
    
    -- Horas trabajadas (límites PLAME: máx 360 horas, 59 minutos)
    ordinary_hours INTEGER NOT NULL DEFAULT 0 CHECK (ordinary_hours >= 0 AND ordinary_hours <= 360),
    ordinary_minutes INTEGER NOT NULL DEFAULT 0 CHECK (ordinary_minutes >= 0 AND ordinary_minutes <= 59),
    overtime_hours INTEGER NOT NULL DEFAULT 0 CHECK (overtime_hours >= 0 AND overtime_hours <= 360),
    overtime_minutes INTEGER NOT NULL DEFAULT 0 CHECK (overtime_minutes >= 0 AND overtime_minutes <= 59),
    
    generated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(company_id, employee_id, year, month)
);
```

**Características PLAME:**
- ✅ **Límites SUNAT**: Máximo 360 horas y 59 minutos
- ✅ **Formato correcto**: Separación de horas ordinarias y extras
- ✅ **Identificación**: Tipo y número de documento del empleado
- ✅ **Exportación mensual**: Un registro por empleado por mes

## 🔧 Funciones Auxiliares Especializadas

### `calculate_worked_hours(check_in, check_out, scheduled_start, scheduled_end)`
Calcula horas trabajadas, ordinarias y extras basado en horarios.

```sql
SELECT * FROM calculate_worked_hours('08:30:00', '18:00:00', '08:00:00', '17:00:00');
-- Retorna: worked_hours=9.50, ordinary_hours=8.00, overtime_hours=1.50, 
--          ordinary_minutes=0, overtime_minutes=30
```

**Lógica de Cálculo:**
- **Horas ordinarias**: Hasta el límite de jornada programada (8h)
- **Horas extras**: Todo lo que exceda la jornada ordinaria
- **Separación en minutos**: Para cumplir formato PLAME

### `calculate_absence_deductions(employee_uuid, year, month)`
Calcula descuentos por faltas y suspensiones perfectas.

```sql
SELECT calculate_absence_deductions('employee-uuid', 2025, 1);
-- Retorna: 150.00 (si tuvo 3 faltas con salario de S/1,500)
```

**Fórmula Aplicada:**
```
Descuento = (Salario Básico / 30) × (Días Ausentes + Días Suspensión Perfecta)
```

### `generate_attendance_summary(employee_uuid, year, month)`
Genera o actualiza el resumen mensual de asistencia.

```sql
SELECT generate_attendance_summary('employee-uuid', 2025, 1);
-- Retorna: UUID del resumen generado
```

**Proceso Automático:**
1. **Cuenta todos los tipos** de asistencia del mes
2. **Clasifica suspensiones** por tipo (perfecta/imperfecta)
3. **Suma horas trabajadas** ordinarias y extras
4. **Calcula días efectivos** para pago
5. **Determina descuentos** por faltas

### `generate_working_day_record(employee_uuid, year, month)`
Genera registro de jornada laboral para exportación PLAME.

```sql
SELECT generate_working_day_record('employee-uuid', 2025, 1);
-- Retorna: UUID del registro PLAME generado
```

**Formato PLAME Generado:**
- Horas ordinarias: 160h 30min (máx 360h 59min)
- Horas extras: 25h 15min (máx 360h 59min)
- Documento: 01|12345678 (tipo|número)

## 🔄 Triggers Automáticos

### `auto_calculate_attendance_hours()`
Se ejecuta automáticamente en INSERT/UPDATE de `attendance_records`:

1. **Calcula horas trabajadas** si hay check-in y check-out
2. **Separa ordinarias y extras** según jornada programada
3. **Calcula minutos de tardanza** si llegó tarde
4. **Resetea campos** para estados no laborables

**Ejemplo de Cálculo Automático:**
```sql
INSERT INTO attendance_records (
    company_id, employee_id, attendance_date, status,
    check_in_time, check_out_time
) VALUES (
    'company-uuid', 'employee-uuid', '2025-01-15', 'PRESENT',
    '08:30:00', '18:00:00'
);
-- Automáticamente calcula:
-- worked_hours = 9.50
-- ordinary_hours = 8.00  
-- overtime_hours = 1.50
-- late_minutes = 30
```

## 📊 Casos de Uso Implementados

### 1. Registro de Asistencia Normal
```sql
INSERT INTO attendance_records (
    company_id, employee_id, attendance_date, status,
    check_in_time, check_out_time
) VALUES (
    'company-uuid', 'employee-uuid', '2025-01-15', 'PRESENT',
    '08:00:00', '17:00:00'
);
-- Resultado: 8h ordinarias, 0h extras
```

### 2. Registro con Horas Extras
```sql
INSERT INTO attendance_records (
    company_id, employee_id, attendance_date, status,
    check_in_time, check_out_time
) VALUES (
    'company-uuid', 'employee-uuid', '2025-01-16', 'PRESENT',
    '08:00:00', '19:00:00'
);
-- Resultado: 8h ordinarias, 3h extras
```

### 3. Registro de Tardanza
```sql
INSERT INTO attendance_records (
    company_id, employee_id, attendance_date, status,
    check_in_time, check_out_time
) VALUES (
    'company-uuid', 'employee-uuid', '2025-01-17', 'LATE',
    '08:30:00', '17:30:00'
);
-- Resultado: 8h ordinarias, 1h extra, 30min tardanza
```

### 4. Registro de Suspensión
```sql
INSERT INTO attendance_records (
    company_id, employee_id, attendance_date, status,
    suspension_type_id
) VALUES (
    'company-uuid', 'employee-uuid', '2025-01-18', 'SUSPENSION',
    'licencia-enfermedad-uuid'
);
-- Resultado: Suspensión imperfecta (subsidiada)
```

### 5. Registro de Falta
```sql
INSERT INTO attendance_records (
    company_id, employee_id, attendance_date, status
) VALUES (
    'company-uuid', 'employee-uuid', '2025-01-19', 'ABSENT'
);
-- Resultado: Día ausente (se descuenta del salario)
```

## 🔐 Row Level Security (RLS)

### Políticas de Asistencias
- **SELECT**: Solo asistencias de empresas donde el usuario es miembro
- **INSERT/UPDATE**: HR_ASSISTANT o superior puede gestionar
- **DELETE**: Solo HR_MANAGER o superior

### Políticas de Suspensiones
- **SELECT**: Todos los usuarios autenticados ven el catálogo
- **MODIFY**: Solo administradores del sistema

## 📈 Optimizaciones de Performance

### Índices Estratégicos
- `idx_attendance_records_company_employee_date` - Consultas por empleado y fecha
- `idx_attendance_records_date_range` - Reportes por rango de fechas
- `idx_attendance_summaries_company_period` - Resúmenes por período
- `idx_working_day_records_period` - Exportaciones PLAME

### Campos Calculados
- Horas trabajadas calculadas automáticamente
- Resúmenes mensuales precalculados
- Descuentos calculados en tiempo real

## 🚀 Integración con Frontend

### Registro de Asistencia Diaria
```typescript
// Marcar presente con horarios
await recordAttendance({
  employee_id: 'employee-uuid',
  attendance_date: '2025-01-15',
  status: 'PRESENT',
  check_in_time: '08:00:00',
  check_out_time: '17:00:00'
})
```

### Registro de Suspensión
```typescript
// Registrar licencia médica
await recordSuspension({
  employee_id: 'employee-uuid',
  attendance_date: '2025-01-16',
  status: 'SUSPENSION',
  suspension_type_id: 'licencia-enfermedad-uuid',
  notes: 'Licencia médica por 3 días'
})
```

### Generar Resumen Mensual
```typescript
// Calcular resumen del mes
const summaryId = await generateMonthlySummary(
  'employee-uuid', 2025, 1
)
```

### Exportar PLAME
```typescript
// Generar archivo .jor para PLAME
const plameData = await generatePLAMEExport(
  'company-uuid', 2025, 1
)
// Formato: 01|12345678|160|30|25|15
```

## 📋 Validaciones Implementadas

### Validaciones de Datos
- ✅ **Fecha única**: Un registro por empleado por día
- ✅ **Horarios lógicos**: Check-out posterior a check-in
- ✅ **Límites de horas**: Máximo 24h trabajadas por día
- ✅ **Suspensión requerida**: Tipo obligatorio para suspensiones

### Validaciones de Negocio
- ✅ **Códigos SUNAT**: Solo códigos 01-35 para suspensiones
- ✅ **Límites PLAME**: Máximo 360h 59min para exportación
- ✅ **Clasificación correcta**: Perfecta/Imperfecta según normativa

## 🧪 Casos de Prueba

### Cálculo de Horas Extras
```sql
-- Empleado trabaja 10 horas (8 ordinarias + 2 extras)
SELECT * FROM calculate_worked_hours('08:00:00', '18:00:00');
-- Esperado: worked_hours=10.00, ordinary_hours=8.00, overtime_hours=2.00
```

### Descuento por Faltas
```sql
-- Empleado con salario S/1,500 falta 2 días
SELECT calculate_absence_deductions('employee-uuid', 2025, 1);
-- Esperado: 100.00 (1500/30 * 2 = 100)
```

### Exportación PLAME
```sql
-- Generar registro PLAME para empleado
SELECT * FROM generate_working_day_record('employee-uuid', 2025, 1);
-- Esperado: Registro con horas dentro de límites SUNAT
```

## 📝 Próximos Pasos

Con estas tablas implementadas, el sistema puede ahora:

1. ✅ **Registrar asistencias** diarias con cálculo automático
2. ✅ **Gestionar suspensiones** según normativa peruana
3. ✅ **Calcular descuentos** por faltas automáticamente
4. ✅ **Generar resúmenes** mensuales optimizados
5. ✅ **Exportar a PLAME** en formato correcto

### Siguiente Recomendación: **Tarea 11.4**
Crear tablas de planillas y cálculos detallados para procesar los salarios.

## 🔗 Referencias

- **SUNAT Tabla 21** - Tipos de suspensión laboral
- **PLAME Estructura 14** - Jornada laboral (.jor)
- **Decreto Supremo 001-97-TR** - Suspensiones laborales
- **Ley 26644** - Licencias de maternidad
- **Ley 29409** - Licencia de paternidad