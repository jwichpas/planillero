# Core Database Schema - Sistema de Planillas Perú

## Migración Implementada: 20250101000000_create_core_company_tables.sql

Esta migración implementa las **tablas fundamentales** para el sistema multi-empresa de planillas peruano.

## 📋 Tablas Creadas

### 1. `companies` - Empresas
Almacena la información básica de las empresas registradas en el sistema.

```sql
CREATE TABLE companies (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    ruc VARCHAR(11) NOT NULL UNIQUE,
    business_name VARCHAR(255) NOT NULL,
    trade_name VARCHAR(255),
    address TEXT NOT NULL,
    district VARCHAR(100) NOT NULL,
    province VARCHAR(100) NOT NULL,
    department VARCHAR(100) NOT NULL,
    phone VARCHAR(20),
    email VARCHAR(255),
    website VARCHAR(255),
    economic_activity VARCHAR(255),
    labor_regime_id UUID, -- Será vinculado cuando se cree la tabla labor_regimes
    logo TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**Características:**
- ✅ RUC validado (11 dígitos numéricos)
- ✅ Email validado con regex
- ✅ Índices optimizados para búsquedas
- ✅ Row Level Security (RLS) habilitado

### 2. `company_users` - Usuarios por Empresa
Tabla de relación many-to-many entre usuarios y empresas con roles específicos.

```sql
CREATE TYPE company_role AS ENUM (
    'OWNER',      -- Propietario (todos los permisos)
    'ADMIN',      -- Administrador general
    'HR_MANAGER', -- Gerente de RRHH
    'HR_ASSISTANT', -- Asistente de RRHH
    'VIEWER'      -- Solo lectura
);

CREATE TABLE company_users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    role company_role NOT NULL DEFAULT 'VIEWER',
    permissions JSONB DEFAULT '[]',
    invited_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    accepted_at TIMESTAMP WITH TIME ZONE,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(company_id, user_id)
);
```

**Características:**
- ✅ Roles jerárquicos definidos
- ✅ Sistema de invitaciones (accepted_at)
- ✅ Permisos adicionales en JSONB
- ✅ Previene duplicados usuario-empresa

### 3. `company_settings` - Configuraciones por Empresa
Configuraciones específicas de cada empresa para el procesamiento de planillas.

```sql
CREATE TABLE company_settings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_id UUID NOT NULL REFERENCES companies(id) ON DELETE CASCADE UNIQUE,
    payroll_day INTEGER DEFAULT 30 CHECK (payroll_day >= 1 AND payroll_day <= 31),
    cts_deposit_bank VARCHAR(255),
    gratification_payment_day INTEGER DEFAULT 15 CHECK (gratification_payment_day >= 1 AND gratification_payment_day <= 31),
    vacation_policy VARCHAR(20) DEFAULT 'CALENDAR_YEAR' CHECK (vacation_policy IN ('CALENDAR_YEAR', 'HIRE_DATE_ANNIVERSARY')),
    overtime_policy VARCHAR(20) DEFAULT 'AUTOMATIC' CHECK (overtime_policy IN ('AUTOMATIC', 'MANUAL_APPROVAL')),
    attendance_integration VARCHAR(20) DEFAULT 'MANUAL' CHECK (attendance_integration IN ('MANUAL', 'BIOMETRIC', 'EXCEL_IMPORT')),
    email_notifications BOOLEAN DEFAULT true,
    pdf_watermark VARCHAR(255),
    custom_fields JSONB DEFAULT '[]',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

**Características:**
- ✅ Una configuración por empresa (UNIQUE)
- ✅ Validaciones de rango para días
- ✅ Políticas configurables de vacaciones y horas extras
- ✅ Campos personalizables en JSONB

### 4. `permissions` - Permisos del Sistema
Catálogo de permisos granulares para control de acceso.

```sql
CREATE TABLE permissions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    resource VARCHAR(50) NOT NULL,
    action VARCHAR(20) NOT NULL,
    description TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE(resource, action),
    CONSTRAINT permissions_action_check CHECK (action IN ('CREATE', 'READ', 'UPDATE', 'DELETE'))
);
```

**Permisos Predefinidos:**
- `companies` (CREATE, READ, UPDATE, DELETE)
- `users` (CREATE, READ, UPDATE, DELETE)
- `employees` (CREATE, READ, UPDATE, DELETE)
- `payrolls` (CREATE, READ, UPDATE, DELETE)
- `benefits` (CREATE, READ, UPDATE, DELETE)
- `attendance` (CREATE, READ, UPDATE, DELETE)
- `reports` (CREATE, READ, UPDATE, DELETE)
- `settings` (CREATE, READ, UPDATE, DELETE)

### 5. `company_user_permissions` - Permisos Específicos
Tabla de relación para asignar permisos específicos a usuarios.

```sql
CREATE TABLE company_user_permissions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    company_user_id UUID NOT NULL REFERENCES company_users(id) ON DELETE CASCADE,
    permission_id UUID NOT NULL REFERENCES permissions(id) ON DELETE CASCADE,
    granted_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    granted_by UUID REFERENCES auth.users(id) ON DELETE SET NULL,
    UNIQUE(company_user_id, permission_id)
);
```

## 🔐 Row Level Security (RLS)

Todas las tablas tienen RLS habilitado con políticas específicas:

### Políticas de `companies`
- **SELECT**: Solo empresas donde el usuario es miembro activo
- **UPDATE**: Solo propietarios pueden actualizar
- **INSERT**: Cualquier usuario autenticado puede crear empresas
- **DELETE**: Solo propietarios pueden eliminar

### Políticas de `company_users`
- **SELECT**: Solo usuarios de la misma empresa
- **ALL**: Solo propietarios y administradores pueden gestionar usuarios
- **UPDATE**: Los usuarios pueden aceptar sus propias invitaciones

### Políticas de `company_settings`
- **SELECT**: Solo usuarios de la empresa
- **ALL**: Solo propietarios y administradores pueden modificar configuraciones

## 🔧 Funciones Auxiliares

### `get_user_companies(user_uuid UUID)`
Obtiene todas las empresas donde el usuario es miembro activo.

```sql
SELECT * FROM get_user_companies('user-uuid-here');
```

### `user_has_permission(user_uuid, company_uuid, resource, action)`
Verifica si un usuario tiene un permiso específico en una empresa.

```sql
SELECT user_has_permission(
    'user-uuid', 
    'company-uuid', 
    'employees', 
    'CREATE'
);
```

### `create_company_with_owner(...)`
Crea una empresa nueva con el usuario como propietario.

```sql
SELECT create_company_with_owner(
    'user-uuid',
    '20123456789',
    'Mi Empresa SAC',
    'Mi Empresa',
    'Av. Principal 123',
    'Lima',
    'Lima',
    'Lima'
);
```

### `invite_user_to_company(...)`
Invita un usuario a una empresa con un rol específico.

```sql
SELECT invite_user_to_company(
    'inviter-uuid',
    'company-uuid',
    'usuario@email.com',
    'HR_MANAGER'
);
```

## 📊 Índices Optimizados

- `idx_companies_ruc` - Búsqueda por RUC
- `idx_companies_is_active` - Filtrado por estado activo
- `idx_company_users_company_id` - Usuarios por empresa
- `idx_company_users_user_id` - Empresas por usuario
- `idx_company_users_company_user` - Relación compuesta
- Y más índices para optimizar consultas frecuentes

## 🔄 Triggers Automáticos

- **updated_at**: Se actualiza automáticamente en todas las tablas
- **Audit logs**: Se registran cambios en empresas y usuarios (preparado para auditoría)

## 🧪 Verificación de la Migración

La migración se aplicó correctamente si:

1. ✅ Todas las tablas existen
2. ✅ Los 32 permisos se insertaron correctamente
3. ✅ Las funciones auxiliares están disponibles
4. ✅ RLS está habilitado en todas las tablas
5. ✅ Los índices están creados
6. ✅ Los triggers funcionan

## 🚀 Próximos Pasos

Con estas tablas fundamentales creadas, el frontend puede ahora:

1. **Autenticarse** y gestionar empresas
2. **Cambiar entre empresas** (multi-tenancy)
3. **Gestionar usuarios** e invitaciones
4. **Configurar parámetros** por empresa
5. **Controlar permisos** granularmente

## 📝 Notas Importantes

- **Multi-tenancy**: Cada empresa tiene sus datos completamente aislados
- **Seguridad**: RLS garantiza que los usuarios solo vean datos de sus empresas
- **Escalabilidad**: Los índices optimizan las consultas más frecuentes
- **Flexibilidad**: JSONB permite campos personalizables sin cambios de schema
- **Auditoría**: Preparado para logging completo de cambios

Esta base sólida permite que el frontend existente se conecte correctamente a la base de datos y comience a funcionar con datos reales.