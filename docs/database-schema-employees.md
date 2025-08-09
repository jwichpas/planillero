# Employee and Labor Regime Schema - Sistema de Planillas Perú

## Migración Implementada: 20250102000000_create_employee_and_labor_regime_tables.sql

Esta migración implementa las **tablas de empleados y regímenes laborales** siguiendo la estructura T-Registro de SUNAT y los regímenes laborales peruanos específicos.

## 📋 Tablas Principales Creadas

### 1. `employees` - Empleados
Tabla principal de empleados siguiendo la estructura T-Registro (29 campos) para cumplimiento SUNAT.

```sql
CREATE TABLE employees (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    
    -- Información Personal (T-Registro campos 1-3)
    document_type_id UUID NOT NULL REFERENCES sunat_document_types(id),
    document_number VARCHAR(15) NOT NULL,
    country_id UUID REFERENCES countries(id),
    
    -- Información Básica
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    full_name VARCHAR(255) GENERATED ALWAYS AS (first_name || ' ' || last_name) STORED,
    email VARCHAR(255),
    phone VARCHAR(20),
    address TEXT,
    
    -- Información Laboral (T-Registro campos 4-7)
    labor_regime_id UUID NOT NULL REFERENCES labor_regimes(id),
    education_level VARCHAR(2),
    worker_type VARCHAR(2) NOT NULL DEFAULT '01',
    contract_type VARCHAR(2) NOT NULL DEFAULT '01',
    
    -- Pensiones y Salud (T-Registro campos 8-9)
    pension_system_id UUID NOT NULL REFERENCES pension_systems(id),
    health_system_id UUID NOT NULL REFERENCES health_systems(id),
    
    -- Fechas de Empleo (T-Registro campos 10-11)
    hire_date DATE NOT NULL,
    termination_date DATE,
    
    -- Información Salarial (T-Registro campos 12, 15-16)
    basic_salary DECIMAL(10,2) NOT NULL CHECK (basic_salary > 0),
    payroll_periodicity VARCHAR(1) DEFAULT '1',
    initial_basic_salary DECIMAL(10,2),
    
    -- Condiciones de Trabajo (T-Registro campos 13-14, 24-27)
    is_night_shift BOOLEAN DEFAULT false,
    is_unionized BOOLEAN DEFAULT false,
    workday_type VARCHAR(2) DEFAULT '01',
    weekly_hours INTEGER DEFAULT 48 CHECK (weekly_hours <= 48),
    work_zone VARCHAR(2) DEFAULT '01',
    has_transport_subsidy BOOLEAN DEFAULT false,
    
    -- Información de Pago (T-Registro campos 19-22)
    payment_type VARCHAR(1) DEFAULT '2',
    bank_account_cci VARCHAR(20),
    financial_entity_id UUID REFERENCES financial_entities(id),
    account_type_id UUID REFERENCES account_types(id),
    
    -- Información Legal (T-Registro campos 17-18)
    status VARCHAR(2) DEFAULT '01',
    is_fifth_category_exempt BOOLEAN DEFAULT false,
    
    -- Información de Beneficios
    has_family_allowance BOOLEAN DEFAULT false,
    family_allowance_children INTEGER DEFAULT 0,
    
    -- Campos del Sistema
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL
);
```

**Características Especiales:**
- ✅ **Cumplimiento T-Registro**: Todos los 29 campos requeridos por SUNAT
- ✅ **Validaciones automáticas**: Cuenta bancaria requerida si pago por depósito
- ✅ **País requerido**: Para pasaportes y documentos extranjeros
- ✅ **Nombre completo generado**: Campo calculado automáticamente
- ✅ **Multi-tenancy**: Aislamiento completo por empresa

### 2. `labor_regimes` - Regímenes Laborales
Catálogo de regímenes laborales peruanos con parámetros específicos de cálculo.

```sql
CREATE TABLE labor_regimes (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    code VARCHAR(2) NOT NULL UNIQUE,
    name VARCHAR(200) NOT NULL,
    abbreviated_name VARCHAR(50) NOT NULL,
    description TEXT,
    
    -- Parámetros específicos del régimen
    vacation_days INTEGER DEFAULT 30,
    gratification_months DECIMAL(3,1) DEFAULT 1.0,
    cts_months DECIMAL(3,1) DEFAULT 1.0,
    minimum_wage_multiplier DECIMAL(4,2) DEFAULT 1.0,
    
    -- Campos específicos REMYPE
    is_remype BOOLEAN DEFAULT false,
    remype_max_uit INTEGER,
    remype_grace_years INTEGER,
    
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**Regímenes Implementados:**

| Código | Régimen | Vacaciones | Gratificación | CTS | Salario Mín. | REMYPE |
|--------|---------|------------|---------------|-----|--------------|--------|
| 01 | General (D.L. 728) | 30 días | 100% | 100% | 1.0x | No |
| 16 | Microempresa | 15 días | 0% | 0% | 1.0x | Sí (150 UIT) |
| 17 | Pequeña Empresa | 15 días | 50% | 50% | 1.0x | Sí (1,700 UIT) |
| 18 | Agrario | 30 días | 100% | 100% | 1.0x | No |
| 19 | Exportación No Tradicional | 30 días | 100% | 100% | 1.0x | No |
| 20 | Mineros | 30 días | 100% | 100% | 1.25x | No |
| 21 | Construcción Civil | 30 días | 100% | 15% | 1.0x | No |

### 3. `employee_labor_history` - Historial de Regímenes
Seguimiento de cambios de régimen laboral con preservación de beneficios.

```sql
CREATE TABLE employee_labor_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    employee_id UUID NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    labor_regime_id UUID NOT NULL REFERENCES labor_regimes(id),
    effective_date DATE NOT NULL,
    end_date DATE,
    reason VARCHAR(255),
    preserve_benefits BOOLEAN DEFAULT false, -- Para trabajadores que pasan de general a REMYPE
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    created_by UUID REFERENCES auth.users(id) ON DELETE SET NULL
);
```

**Características:**
- ✅ **Seguimiento automático**: Trigger que registra cambios de régimen
- ✅ **Preservación de beneficios**: Para transiciones legales específicas
- ✅ **Auditoría completa**: Quién y cuándo hizo el cambio

## 📊 Tablas de Catálogos SUNAT

### 4. `sunat_document_types` - Tipos de Documento (Tabla 3)
```sql
-- Datos insertados automáticamente:
('01', 'DNI', 'DNI'),
('04', 'Carné de Extranjería', 'CE'),
('07', 'Pasaporte', 'Pasaporte'),
('09', 'Carné de Solicitante de Refugio', 'CSR'),
('22', 'Carné de Identidad de Representante de Estado Extranjero', 'CI-REE'),
('23', 'Permiso Temporal de Permanencia (PTP)', 'PTP'),
('24', 'Documento de identidad extranjero', 'Doc. Extranjero'),
('26', 'Carné del CPP (Cuerpo de Paz del Perú)', 'CPP')
```

### 5. `pension_systems` - Sistemas de Pensiones (Tabla 4)
```sql
-- Datos insertados automáticamente:
('01', 'ONP - Sistema Nacional de Pensiones', 'ONP', 13.00%),
('02', 'AFP - Administradora de Fondos de Pensiones', 'AFP', 10.00%),
('03', 'No afiliado', 'NONE', 0.00%),
('04', 'Sistema Privado de Pensiones (SPP)', 'AFP', 10.00%)
```

### 6. `health_systems` - Sistemas de Salud (Tabla 5)
```sql
-- Datos insertados automáticamente:
('01', 'ESSALUD', 'ESSALUD', 9.00%),
('02', 'SIS - Seguro Integral de Salud', 'SIS', 0.00%),
('03', 'EPS Pago Directo', 'EPS', 9.00%),
('04', 'EsSalud Migrante', 'ESSALUD', 9.00%),
('05', 'No asegurado', 'NONE', 0.00%),
('06', 'Seguro privado de salud', 'EPS', 0.00%)
```

### 7. `financial_entities` - Entidades Financieras (Tabla 6)
```sql
-- Principales bancos peruanos insertados:
('001', 'Banco de la Nación', 'BANK'),
('004', 'Banco de Crédito del Perú', 'BANK'),
('009', 'Banco Interbank', 'BANK'),
('011', 'BBVA', 'BANK'),
('021', 'Scotiabank Perú', 'BANK'),
('151', 'Mibanco', 'BANK'),
-- Y más...
```

### 8. `account_types` - Tipos de Cuenta (Tabla 7)
```sql
-- Datos insertados automáticamente:
('01', 'Cuenta Corriente', 'Cuenta corriente bancaria'),
('02', 'Cuenta de Ahorros', 'Cuenta de ahorros'),
('03', 'Cuenta Simple', 'Cuenta simple'),
('04', 'Cuenta MiPyME', 'Cuenta especial para micro y pequeñas empresas')
```

### 9. `countries` - Países (Tabla 26)
```sql
-- Principales países insertados con códigos ISO 3166-1 alpha-3:
('PER', 'Perú'),
('USA', 'Estados Unidos'),
('ESP', 'España'),
('CHN', 'China'),
-- Y más...
```

## 🔐 Row Level Security (RLS)

### Políticas de Empleados
- **SELECT**: Solo empleados de empresas donde el usuario es miembro
- **INSERT**: Solo usuarios con rol HR_MANAGER o superior
- **UPDATE**: HR_ASSISTANT puede actualizar, HR_MANAGER puede todo
- **DELETE**: Solo HR_MANAGER o superior

### Políticas de Catálogos
- **SELECT**: Todos los usuarios autenticados pueden ver catálogos
- **MODIFY**: Solo administradores del sistema

## 🔧 Funciones Auxiliares Especializadas

### `get_employee_details(employee_uuid)`
Obtiene información completa del empleado con datos relacionados.

```sql
SELECT * FROM get_employee_details('employee-uuid-here');
-- Retorna: employee_id, full_name, document_type, document_number, 
--          labor_regime, basic_salary, hire_date, is_active, company_name
```

### `calculate_family_allowance(employee_uuid)`
Calcula la asignación familiar (10% de RMV = S/113.0).

```sql
SELECT calculate_family_allowance('employee-uuid-here');
-- Retorna: 113.00 si tiene hijos, 0.00 si no
```

### `get_employee_t_registro_data(employee_uuid)`
Genera datos en formato T-Registro para exportación a SUNAT.

```sql
SELECT * FROM get_employee_t_registro_data('employee-uuid-here');
-- Retorna: Los 29 campos formateados según estructura T-Registro
```

### `can_change_labor_regime(employee_uuid, new_regime_code)`
Valida si un empleado puede cambiar de régimen laboral.

```sql
SELECT can_change_labor_regime('employee-uuid', '16');
-- Retorna: true/false según reglas de transición
```

## 🔄 Triggers Automáticos

### `track_labor_regime_change()`
Se ejecuta automáticamente cuando cambia el régimen laboral de un empleado:

1. **Cierra el período anterior** en `employee_labor_history`
2. **Abre nuevo período** con el nuevo régimen
3. **Registra quién hizo el cambio** y cuándo

### `validate_employee_country_requirement()`
Se ejecuta antes de INSERT/UPDATE en empleados para validar:

1. **Documentos tipo 07 (Pasaporte)** requieren país obligatorio
2. **Documentos tipo 24 (Extranjero)** requieren país obligatorio
3. **Otros documentos** no requieren país
4. **Error descriptivo** si falta país requerido

## 📊 Validaciones Implementadas

### Validaciones de Datos
- ✅ **RUC**: 11 dígitos numéricos
- ✅ **Email**: Formato válido
- ✅ **Fechas**: Fecha de cese posterior a contratación
- ✅ **Salario**: Mayor a cero
- ✅ **Horas semanales**: Máximo 48 horas

### Validaciones de Negocio
- ✅ **Cuenta bancaria**: Requerida si pago por depósito (CHECK constraint)
- ✅ **País**: Requerido para pasaportes y documentos extranjeros (TRIGGER validation)
- ✅ **Documento único**: Por empresa (UNIQUE constraint)
- ✅ **Asignación familiar**: Solo si tiene hijos (aplicación)

## 🚀 Integración con Frontend

Con estas tablas, el frontend puede ahora:

### Gestión de Empleados
```typescript
// Crear empleado
const newEmployee = {
  company_id: currentCompany.id,
  document_type_id: 'dni-uuid',
  document_number: '12345678',
  first_name: 'Juan',
  last_name: 'Pérez',
  labor_regime_id: 'general-regime-uuid',
  pension_system_id: 'onp-uuid',
  health_system_id: 'essalud-uuid',
  basic_salary: 1500.00,
  hire_date: '2025-01-01'
}
```

### Cambio de Régimen
```typescript
// Cambiar régimen laboral
await changeEmployeeLaborRegime(employeeId, 'remype-micro-uuid', {
  reason: 'Empresa se inscribió en REMYPE',
  preserve_benefits: true // Para trabajadores preexistentes
})
```

### Exportación T-Registro
```typescript
// Generar archivo T-Registro
const tRegistroData = await generateTRegistroExport(companyId)
// Formato: RP_20123456789.tra
```

## 📈 Optimizaciones de Performance

### Índices Estratégicos
- `idx_employees_company_id` - Filtrado por empresa
- `idx_employees_document` - Búsqueda por documento
- `idx_employees_full_name` - Búsqueda por nombre
- `idx_employees_labor_regime` - Agrupación por régimen
- `idx_employees_hire_date` - Ordenamiento por antigüedad

### Campos Calculados
- `full_name` - Generado automáticamente
- Índices compuestos para consultas frecuentes

## 🧪 Casos de Uso Implementados

### 1. Empleado Régimen General
```sql
INSERT INTO employees (
  company_id, document_type_id, document_number,
  first_name, last_name, labor_regime_id,
  pension_system_id, health_system_id,
  basic_salary, hire_date
) VALUES (
  'company-uuid', 'dni-type-uuid', '12345678',
  'Juan', 'Pérez', 'general-regime-uuid',
  'onp-uuid', 'essalud-uuid',
  1500.00, '2025-01-01'
);
```

### 2. Empleado REMYPE Microempresa
```sql
INSERT INTO employees (
  company_id, document_type_id, document_number,
  first_name, last_name, labor_regime_id,
  pension_system_id, health_system_id,
  basic_salary, hire_date
) VALUES (
  'company-uuid', 'dni-type-uuid', '87654321',
  'María', 'García', 'remype-micro-uuid',
  'afp-uuid', 'essalud-uuid',
  1130.00, '2025-01-01'
);
```

### 3. Empleado Minero
```sql
INSERT INTO employees (
  company_id, document_type_id, document_number,
  first_name, last_name, labor_regime_id,
  pension_system_id, health_system_id,
  basic_salary, hire_date
) VALUES (
  'company-uuid', 'dni-type-uuid', '11223344',
  'Carlos', 'Mendoza', 'mining-regime-uuid',
  'afp-uuid', 'essalud-uuid',
  1412.50, '2025-01-01' -- RMV + 25%
);
```

## 📝 Próximos Pasos

Con estas tablas implementadas, el sistema puede ahora:

1. ✅ **Gestionar empleados** con cumplimiento T-Registro
2. ✅ **Aplicar regímenes laborales** específicos peruanos
3. ✅ **Calcular beneficios** según régimen
4. ✅ **Exportar a SUNAT** en formato correcto
5. ✅ **Rastrear cambios** de régimen con auditoría

### Siguiente Recomendación: **Tarea 11.3**
Crear tablas de asistencias y suspensiones con los 35 tipos de la Tabla 21 SUNAT.

## 🔗 Referencias

- **docs/regimenes-laborales-peru.md** - Detalles de regímenes laborales
- **docs/t-registro-estructura.md** - Estructura T-Registro completa
- **Decreto Legislativo 728** - Régimen laboral general
- **Decreto Legislativo 1086** - REMYPE
- **SUNAT Tablas Paramétricas** - Códigos oficiales