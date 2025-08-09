# Design Document

## Overview

El sistema multiempresa de planillas es una aplicación web moderna desarrollada en Vue 3 que permite gestionar las planillas de múltiples empresas cumpliendo con las leyes laborales peruanas. El sistema utiliza Supabase como backend con PostgreSQL, implementando Row Level Security (RLS) para el aislamiento multiempresa. La arquitectura frontend está basada en Vue 3 con Composition API, Tailwind CSS para estilos, Headless UI para componentes, Pinia para gestión de estado y Vue Router para navegación.

El diseño se enfoca en proporcionar una experiencia de usuario fluida y profesional, con interfaces responsivas que funcionan en dispositivos móviles y de escritorio. El sistema maneja diferentes regímenes laborales peruanos (General, REMYPE, Minero, Construcción Civil) y genera automáticamente los archivos requeridos por SUNAT y MTPE.

## Architecture

### Frontend Architecture

```
src/
├── components/           # Componentes reutilizables
│   ├── ui/              # Componentes base (botones, inputs, modales)
│   ├── forms/           # Componentes de formularios específicos
│   ├── layout/          # Componentes de layout (sidebar, header)
│   └── charts/          # Componentes de gráficos con ApexCharts
├── views/               # Páginas principales
│   ├── auth/            # Login y autenticación
│   ├── dashboard/       # Dashboard principal
│   ├── companies/       # Gestión de empresas
│   ├── employees/       # Gestión de empleados
│   ├── payroll/         # Gestión de planillas
│   ├── benefits/        # Gestión de beneficios sociales
│   └── reports/         # Reportes y exportaciones
├── stores/              # Stores de Pinia
│   ├── auth.ts          # Autenticación y usuario
│   ├── companies.ts     # Gestión de empresas
│   ├── employees.ts     # Gestión de empleados
│   ├── payroll.ts       # Gestión de planillas
│   └── legal.ts         # Parámetros legales
├── router/              # Configuración de rutas
├── composables/         # Composables reutilizables
│   ├── useAuth.ts       # Lógica de autenticación
│   ├── useSupabase.ts   # Cliente Supabase
│   └── useLegalParams.ts # Parámetros legales
└── utils/               # Utilidades y helpers
    ├── supabase.ts      # Configuración Supabase
    ├── calculations.ts  # Cálculos de planilla
    └── formatters.ts    # Formateo de datos
```

### Backend Architecture (Supabase)

El backend utiliza la estructura de base de datos existente en las migraciones de Supabase:

- **Core Tables**: companies, company_users, employees
- **Catalog Tables**: labor_regimes, sunat_document_types, pension_systems, health_systems
- **Payroll Tables**: payrolls, payroll_calculations, payroll_items
- **Benefits Tables**: cts_calculations, gratification_calculations, vacation_records
- **Legal Tables**: legal_parameters, sunat_concepts

### Technology Stack

- **Frontend**: Vue 3 (Composition API), TypeScript
- **Styling**: Tailwind CSS 4.x
- **UI Components**: Headless UI Vue
- **Icons**: Lucide Vue Next
- **Charts**: ApexCharts
- **State Management**: Pinia
- **Routing**: Vue Router 4
- **Date Handling**: Day.js
- **Backend**: Supabase (PostgreSQL + Auth + Storage)
- **Build Tool**: Vite

## Components and Interfaces

### Authentication Components

#### LoginForm.vue

```vue
<template>
  <div class="min-h-screen flex items-center justify-center bg-gray-50 py-12 px-4 sm:px-6 lg:px-8">
    <div class="max-w-md w-full space-y-8">
      <div class="text-center">
        <h2 class="mt-6 text-3xl font-extrabold text-gray-900">Sistema de Planillas</h2>
        <p class="mt-2 text-sm text-gray-600">Ingresa a tu cuenta</p>
      </div>
      <form class="mt-8 space-y-6" @submit.prevent="handleLogin">
        <!-- Email input -->
        <div>
          <label for="email" class="sr-only">Email</label>
          <input
            id="email"
            v-model="form.email"
            type="email"
            required
            class="relative block w-full px-3 py-2 border border-gray-300 rounded-md placeholder-gray-500 text-gray-900 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
            placeholder="Email"
          />
        </div>
        <!-- Password input -->
        <div>
          <label for="password" class="sr-only">Contraseña</label>
          <input
            id="password"
            v-model="form.password"
            type="password"
            required
            class="relative block w-full px-3 py-2 border border-gray-300 rounded-md placeholder-gray-500 text-gray-900 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
            placeholder="Contraseña"
          />
        </div>
        <!-- Submit button -->
        <button
          type="submit"
          :disabled="loading"
          class="group relative w-full flex justify-center py-2 px-4 border border-transparent text-sm font-medium rounded-md text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500 disabled:opacity-50"
        >
          <span v-if="loading">Ingresando...</span>
          <span v-else>Ingresar</span>
        </button>
      </form>
    </div>
  </div>
</template>
```

### Layout Components

#### AppSidebar.vue

```vue
<template>
  <div class="flex h-screen bg-gray-100">
    <!-- Sidebar -->
    <div class="hidden md:flex md:w-64 md:flex-col">
      <div class="flex flex-col flex-grow pt-5 overflow-y-auto bg-white border-r border-gray-200">
        <!-- Logo -->
        <div class="flex items-center flex-shrink-0 px-4">
          <h1 class="text-xl font-semibold text-gray-900">Planillero</h1>
        </div>

        <!-- Navigation -->
        <nav class="mt-8 flex-1 px-2 space-y-1">
          <router-link
            v-for="item in navigation"
            :key="item.name"
            :to="item.href"
            class="group flex items-center px-2 py-2 text-sm font-medium rounded-md transition-colors"
            :class="[
              $route.path.startsWith(item.href)
                ? 'bg-indigo-100 text-indigo-900'
                : 'text-gray-600 hover:bg-gray-50 hover:text-gray-900',
            ]"
          >
            <component
              :is="item.icon"
              class="mr-3 h-5 w-5 flex-shrink-0"
              :class="[
                $route.path.startsWith(item.href)
                  ? 'text-indigo-500'
                  : 'text-gray-400 group-hover:text-gray-500',
              ]"
            />
            {{ item.name }}
          </router-link>
        </nav>

        <!-- User menu -->
        <div class="flex-shrink-0 flex border-t border-gray-200 p-4">
          <Menu as="div" class="relative w-full">
            <MenuButton
              class="w-full flex items-center text-sm rounded-full focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
            >
              <div class="flex items-center w-full">
                <div class="h-8 w-8 rounded-full bg-indigo-500 flex items-center justify-center">
                  <span class="text-sm font-medium text-white">
                    {{ userInitials }}
                  </span>
                </div>
                <div class="ml-3 text-left">
                  <p class="text-sm font-medium text-gray-700">{{ user?.email }}</p>
                  <p class="text-xs text-gray-500">{{ currentCompany?.business_name }}</p>
                </div>
              </div>
            </MenuButton>
            <MenuItems
              class="absolute bottom-full left-0 w-full mb-2 bg-white rounded-md shadow-lg ring-1 ring-black ring-opacity-5 focus:outline-none"
            >
              <MenuItem v-slot="{ active }">
                <button
                  @click="logout"
                  class="w-full text-left px-4 py-2 text-sm text-gray-700 hover:bg-gray-100"
                >
                  Cerrar Sesión
                </button>
              </MenuItem>
            </MenuItems>
          </Menu>
        </div>
      </div>
    </div>

    <!-- Main content -->
    <div class="flex flex-col flex-1 overflow-hidden">
      <main class="flex-1 relative overflow-y-auto focus:outline-none">
        <router-view />
      </main>
    </div>
  </div>
</template>
```

### Business Components

#### EmployeeForm.vue

```vue
<template>
  <form @submit.prevent="handleSubmit" class="space-y-6">
    <!-- Personal Information -->
    <div class="bg-white shadow px-4 py-5 sm:rounded-lg sm:p-6">
      <div class="md:grid md:grid-cols-3 md:gap-6">
        <div class="md:col-span-1">
          <h3 class="text-lg font-medium leading-6 text-gray-900">Información Personal</h3>
          <p class="mt-1 text-sm text-gray-500">Datos básicos del empleado según T-Registro</p>
        </div>
        <div class="mt-5 md:mt-0 md:col-span-2">
          <div class="grid grid-cols-6 gap-6">
            <!-- Document Type -->
            <div class="col-span-6 sm:col-span-3">
              <label class="block text-sm font-medium text-gray-700"> Tipo de Documento </label>
              <select
                v-model="form.document_type_id"
                required
                class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
              >
                <option value="">Seleccionar...</option>
                <option v-for="docType in documentTypes" :key="docType.id" :value="docType.id">
                  {{ docType.description }}
                </option>
              </select>
            </div>

            <!-- Document Number -->
            <div class="col-span-6 sm:col-span-3">
              <label class="block text-sm font-medium text-gray-700"> Número de Documento </label>
              <input
                v-model="form.document_number"
                type="text"
                required
                maxlength="15"
                class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
              />
            </div>

            <!-- Names -->
            <div class="col-span-6 sm:col-span-3">
              <label class="block text-sm font-medium text-gray-700"> Nombres </label>
              <input
                v-model="form.first_name"
                type="text"
                required
                class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
              />
            </div>

            <div class="col-span-6 sm:col-span-3">
              <label class="block text-sm font-medium text-gray-700"> Apellidos </label>
              <input
                v-model="form.last_name"
                type="text"
                required
                class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
              />
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Employment Information -->
    <div class="bg-white shadow px-4 py-5 sm:rounded-lg sm:p-6">
      <div class="md:grid md:grid-cols-3 md:gap-6">
        <div class="md:col-span-1">
          <h3 class="text-lg font-medium leading-6 text-gray-900">Información Laboral</h3>
          <p class="mt-1 text-sm text-gray-500">Régimen laboral y condiciones de trabajo</p>
        </div>
        <div class="mt-5 md:mt-0 md:col-span-2">
          <div class="grid grid-cols-6 gap-6">
            <!-- Labor Regime -->
            <div class="col-span-6 sm:col-span-3">
              <label class="block text-sm font-medium text-gray-700"> Régimen Laboral </label>
              <select
                v-model="form.labor_regime_id"
                required
                class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
              >
                <option value="">Seleccionar...</option>
                <option v-for="regime in laborRegimes" :key="regime.id" :value="regime.id">
                  {{ regime.abbreviated_name }}
                </option>
              </select>
            </div>

            <!-- Basic Salary -->
            <div class="col-span-6 sm:col-span-3">
              <label class="block text-sm font-medium text-gray-700"> Salario Básico (S/) </label>
              <input
                v-model.number="form.basic_salary"
                type="number"
                step="0.01"
                min="0"
                required
                class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
              />
            </div>

            <!-- Hire Date -->
            <div class="col-span-6 sm:col-span-3">
              <label class="block text-sm font-medium text-gray-700"> Fecha de Ingreso </label>
              <input
                v-model="form.hire_date"
                type="date"
                required
                class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
              />
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Submit Button -->
    <div class="flex justify-end">
      <button
        type="button"
        @click="$emit('cancel')"
        class="bg-white py-2 px-4 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
      >
        Cancelar
      </button>
      <button
        type="submit"
        :disabled="loading"
        class="ml-3 inline-flex justify-center py-2 px-4 border border-transparent shadow-sm text-sm font-medium rounded-md text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500 disabled:opacity-50"
      >
        {{ loading ? 'Guardando...' : 'Guardar' }}
      </button>
    </div>
  </form>
</template>
```

## Data Models

### TypeScript Interfaces

```typescript
// Auth Types
interface User {
  id: string
  email: string
  created_at: string
}

interface Company {
  id: string
  ruc: string
  business_name: string
  trade_name?: string
  address: string
  district: string
  province: string
  department: string
  phone?: string
  email?: string
  labor_regime_id?: string
  is_active: boolean
  created_at: string
  updated_at: string
}

interface CompanyUser {
  id: string
  company_id: string
  user_id: string
  role: 'OWNER' | 'ADMIN' | 'HR_MANAGER' | 'HR_ASSISTANT' | 'VIEWER'
  is_active: boolean
  accepted_at?: string
  created_at: string
}

// Employee Types
interface Employee {
  id: string
  company_id: string
  document_type_id: string
  document_number: string
  country_id?: string
  first_name: string
  last_name: string
  full_name: string
  email?: string
  phone?: string
  address?: string
  labor_regime_id: string
  education_level?: string
  worker_type: string
  contract_type: string
  pension_system_id: string
  health_system_id: string
  hire_date: string
  termination_date?: string
  basic_salary: number
  payroll_periodicity: string
  initial_basic_salary?: number
  is_night_shift: boolean
  is_unionized: boolean
  workday_type: string
  weekly_hours: number
  work_zone: string
  has_transport_subsidy: boolean
  payment_type: string
  bank_account_cci?: string
  financial_entity_id?: string
  account_type_id?: string
  status: string
  is_fifth_category_exempt: boolean
  link_type: string
  training_modality: string
  agreement_employer_ruc?: string
  has_family_allowance: boolean
  family_allowance_children: number
  is_active: boolean
  created_at: string
  updated_at: string
}

// Payroll Types
interface PayrollPeriod {
  id: string
  company_id: string
  year: number
  month: number
  period_name: string
  start_date: string
  end_date: string
  payment_date?: string
  is_closed: boolean
  created_at: string
  updated_at: string
}

interface Payroll {
  id: string
  company_id: string
  payroll_period_id: string
  payroll_number: string
  description?: string
  status: 'DRAFT' | 'CALCULATED' | 'APPROVED' | 'PAID' | 'CANCELLED'
  total_employees: number
  total_gross_amount: number
  total_net_amount: number
  total_deductions: number
  total_employer_contributions: number
  calculated_at?: string
  approved_at?: string
  paid_at?: string
  created_at: string
  updated_at: string
}

interface PayrollCalculation {
  id: string
  payroll_id: string
  employee_id: string
  employee_basic_salary: number
  employee_labor_regime_id: string
  employee_has_family_allowance: boolean
  worked_days: number
  absent_days: number
  late_days: number
  overtime_hours: number
  basic_salary_amount: number
  family_allowance_amount: number
  overtime_amount: number
  bonuses_amount: number
  other_income_amount: number
  gross_salary: number
  pension_deduction: number
  health_deduction: number
  income_tax_deduction: number
  absence_deduction: number
  late_deduction: number
  advance_deduction: number
  other_deductions: number
  total_deductions: number
  net_salary: number
  essalud_contribution: number
  sctr_contribution: number
  senati_contribution: number
  sencico_contribution: number
  total_employer_contributions: number
  calculation_notes?: string
  is_active: boolean
  calculated_at: string
  created_at: string
  updated_at: string
}

// Benefits Types
interface CTSCalculation {
  id: string
  employee_id: string
  calculation_period_start: string
  calculation_period_end: string
  computable_salary: number
  months_worked: number
  days_worked: number
  cts_amount: number
  deposit_date?: string
  is_deposited: boolean
  bank_account?: string
  calculation_type: 'REGULAR' | 'TRUNCATED'
  notes?: string
  created_at: string
}

interface GratificationCalculation {
  id: string
  employee_id: string
  gratification_type: 'JULY' | 'DECEMBER'
  year: number
  months_worked: number
  basic_salary: number
  gratification_amount: number
  extraordinary_bonus: number
  total_amount: number
  payment_date?: string
  is_paid: boolean
  calculation_type: 'FULL' | 'PROPORTIONAL'
  notes?: string
  created_at: string
}

interface VacationRecord {
  id: string
  employee_id: string
  vacation_year: number
  earned_days: number
  taken_days: number
  pending_days: number
  start_date?: string
  end_date?: string
  vacation_pay?: number
  additional_third?: number
  compensation_pay?: number
  status: 'PENDING' | 'TAKEN' | 'COMPENSATED'
  notes?: string
  created_at: string
}

// Catalog Types
interface LaborRegime {
  id: string
  code: string
  name: string
  abbreviated_name: string
  description?: string
  is_active: boolean
  vacation_days: number
  gratification_months: number
  cts_months: number
  minimum_wage_multiplier: number
  is_remype: boolean
  remype_max_uit?: number
  remype_grace_years?: number
  created_at: string
  updated_at: string
}

interface LegalParameter {
  id: string
  parameter_key: string
  parameter_name: string
  parameter_value: number
  parameter_unit: 'PERCENTAGE' | 'AMOUNT' | 'DAYS' | 'MULTIPLIER'
  effective_date: string
  end_date?: string
  legal_reference?: string
  description?: string
  is_active: boolean
  created_at: string
  updated_at: string
}
```

## Error Handling

### Error Types

```typescript
interface ApiError {
  message: string
  code?: string
  details?: any
}

interface ValidationError {
  field: string
  message: string
}

interface FormErrors {
  [key: string]: string[]
}
```

### Error Handling Strategy

- **Network Errors**: Mostrar toast de error con opción de reintentar
- **Validation Errors**: Mostrar errores inline en formularios
- **Authentication Errors**: Redirigir al login automáticamente
- **Permission Errors**: Mostrar mensaje de acceso denegado
- **Business Logic Errors**: Mostrar modal con explicación detallada

## Testing Strategy

### Unit Testing

- **Composables**: Probar lógica de negocio aislada
- **Utilities**: Probar funciones de cálculo y formateo
- **Components**: Probar props, events y rendering básico

### Integration Testing

- **API Calls**: Probar integración con Supabase
- **Form Validation**: Probar validaciones completas
- **Navigation**: Probar flujos de navegación

### E2E Testing

- **Login Flow**: Probar autenticación completa
- **Employee Management**: Probar CRUD de empleados
- **Payroll Calculation**: Probar cálculo de planillas
- **Report Generation**: Probar generación de reportes

### Testing Tools

- **Vitest**: Unit testing framework
- **Vue Test Utils**: Component testing utilities
- **MSW**: API mocking para tests
- **Playwright**: E2E testing (futuro)
