# Planillero

Sistema multiempresa de gestión de planillas desarrollado en Vue 3 que cumple con las leyes laborales peruanas. Permite gestionar empleados, calcular planillas, beneficios sociales y generar reportes para SUNAT y MTPE.

## Características Principales

- **Gestión Multiempresa**: Manejo de múltiples empresas desde una sola plataforma
- **Regímenes Laborales**: Soporte completo para régimen general, REMYPE, minero y construcción civil
- **Cálculos Automáticos**: Planillas, CTS, gratificaciones, vacaciones y liquidaciones
- **Cumplimiento Legal**: Generación de archivos PLAME y T-Registro para SUNAT/MTPE
- **Interfaz Moderna**: Diseño responsive con Tailwind CSS y componentes Headless UI
- **Seguridad**: Autenticación con Supabase y Row Level Security (RLS)

## Stack Tecnológico

### Frontend

- **Vue 3** con Composition API y TypeScript
- **Tailwind CSS 4.x** para estilos
- **Headless UI Vue** para componentes de interfaz
- **Lucide Vue Next** para iconografía
- **ApexCharts** para visualización de datos
- **Pinia** para gestión de estado
- **Vue Router 4** para navegación
- **Day.js** para manejo de fechas

### Backend

- **Supabase** (PostgreSQL + Auth + Storage)
- **Row Level Security (RLS)** para aislamiento multiempresa
- **Migraciones SQL** para estructura de base de datos

### Herramientas de Desarrollo

- **Vite** como build tool
- **Vitest** para testing unitario
- **ESLint** y **Prettier** para calidad de código
- **TypeScript** para tipado estático

## Estructura del Proyecto

```
src/
├── components/           # Componentes reutilizables
│   ├── ui/              # Componentes base
│   ├── forms/           # Formularios específicos
│   ├── layout/          # Componentes de layout
│   ├── benefits/        # Gestión de beneficios sociales
│   └── modals/          # Modales del sistema
├── views/               # Páginas principales
│   ├── auth/            # Autenticación
│   ├── companies/       # Gestión de empresas
│   ├── employees/       # Gestión de empleados
│   ├── payroll/         # Gestión de planillas
│   └── benefits/        # Beneficios sociales
├── stores/              # Stores de Pinia
├── composables/         # Composables reutilizables
├── router/              # Configuración de rutas
└── utils/               # Utilidades y helpers
```

## Funcionalidades

### Gestión de Empresas

- Registro y administración de múltiples empresas
- Validación de RUC peruano
- Configuración de regímenes laborales
- Selector de empresa activa

### Gestión de Empleados

- Registro completo según T-Registro de MTPE
- Soporte para diferentes tipos de documento
- Configuración de regímenes laborales específicos
- Gestión de datos bancarios y sistemas de pensiones

### Cálculo de Planillas

- Cálculos automáticos por régimen laboral
- Conceptos remunerativos y no remunerativos
- Descuentos legales (ONP/AFP, EsSalud, 5ta categoría)
- Aportes del empleador (EsSalud, SCTR, SENATI, SENCICO)

### Beneficios Sociales

- **CTS**: Cálculo semestral y trunco
- **Gratificaciones**: Julio y diciembre por régimen
- **Vacaciones**: Gestión de períodos y compensaciones
- **Liquidaciones**: Cálculo integral al cese

### Reportes y Exportaciones

- Archivos PLAME para SUNAT
- T-Registro para MTPE
- Exportación a Excel y PDF
- Reportes de planillas y beneficios

## Configuración del Proyecto

### Requisitos Previos

- Node.js 20.19.0+ o 22.12.0+
- npm o yarn
- Cuenta de Supabase

### Instalación

```bash
# Clonar el repositorio
git clone <repository-url>
cd planillero

# Instalar dependencias
npm install

# Configurar variables de entorno
cp .env.example .env.local
# Editar .env.local con las credenciales de Supabase
```

### Variables de Entorno

```env
VITE_SUPABASE_URL=your_supabase_url
VITE_SUPABASE_ANON_KEY=your_supabase_anon_key
```

### Comandos Disponibles

```bash
# Desarrollo con hot-reload
npm run dev

# Build para producción
npm run build

# Preview del build
npm run preview

# Tests unitarios
npm run test:unit

# Linting y formateo
npm run lint
npm run format

# Type checking
npm run type-check
```

## Base de Datos

El proyecto utiliza Supabase con PostgreSQL y incluye:

- **Tablas principales**: companies, employees, payrolls
- **Catálogos**: labor_regimes, document_types, pension_systems
- **Beneficios**: cts_calculations, gratification_calculations, vacation_records
- **Parámetros legales**: legal_parameters, sunat_concepts
- **Row Level Security (RLS)** para seguridad multiempresa

## Cumplimiento Legal

### Regímenes Laborales Soportados

- **Régimen General**: Gratificaciones completas, CTS completa, 30 días de vacaciones
- **REMYPE Microempresa**: 15 días de vacaciones, indemnización 10 días/año
- **REMYPE Pequeña Empresa**: Media gratificación, CTS 15 días, seguro de vida
- **Régimen Minero**: RMV + 25%, participación utilidades 8%
- **Construcción Civil**: Jornales por categoría, BUC correspondiente

### Archivos Generados

- **PLAME**: Formato ffffaaaamm###########.rem con códigos Tabla 22
- **T-Registro**: Formato RP\_###########.tra con 29 campos requeridos

## Contribución

1. Fork el proyecto
2. Crear una rama para tu feature (`git checkout -b feature/nueva-funcionalidad`)
3. Commit tus cambios (`git commit -am 'Agregar nueva funcionalidad'`)
4. Push a la rama (`git push origin feature/nueva-funcionalidad`)
5. Crear un Pull Request

## Licencia

Este proyecto está bajo la Licencia MIT. Ver el archivo `LICENSE` para más detalles.

## Soporte

Para reportar bugs o solicitar nuevas funcionalidades, por favor crear un issue en el repositorio del proyecto.
