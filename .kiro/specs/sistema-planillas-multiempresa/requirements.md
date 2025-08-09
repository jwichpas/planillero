# Requirements Document

## Introduction

El sistema multiempresa de planillas es una aplicación web desarrollada en Vue 3 que permite gestionar las planillas de múltiples empresas de acuerdo a las leyes laborales peruanas. El sistema debe manejar diferentes regímenes laborales (General, REMYPE, Minero, Construcción Civil), cumplir con las normativas de SUNAT y MTPE, y proporcionar una interfaz intuitiva para la gestión de empleados, cálculos de planilla y reportes legales.

## Requirements

### Requirement 1

**User Story:** Como administrador del sistema, quiero tener una pantalla de login segura y profesional, para que pueda acceder al sistema de manera controlada y mantener la seguridad de los datos empresariales.

#### Acceptance Criteria

1. WHEN el usuario accede a la aplicación THEN el sistema SHALL mostrar una pantalla de login con campos para email/usuario y contraseña
2. WHEN el usuario ingresa credenciales válidas THEN el sistema SHALL autenticar al usuario y redirigirlo al dashboard principal
3. WHEN el usuario ingresa credenciales inválidas THEN el sistema SHALL mostrar un mensaje de error claro
4. WHEN el usuario está autenticado THEN el sistema SHALL mantener la sesión activa hasta que el usuario cierre sesión o expire el token
5. IF el usuario no está autenticado THEN el sistema SHALL redirigir automáticamente a la pantalla de login

### Requirement 2

**User Story:** Como usuario autenticado, quiero tener un sidebar de navegación con todas las opciones del sistema, para que pueda acceder fácilmente a las diferentes funcionalidades de gestión de planillas.

#### Acceptance Criteria

1. WHEN el usuario está autenticado THEN el sistema SHALL mostrar un sidebar con las opciones de navegación principales
2. WHEN el usuario hace clic en una opción del sidebar THEN el sistema SHALL navegar a la sección correspondiente
3. WHEN el usuario está en una sección específica THEN el sistema SHALL resaltar la opción activa en el sidebar
4. IF el usuario tiene permisos limitados THEN el sistema SHALL mostrar solo las opciones a las que tiene acceso
5. WHEN el usuario hace clic en "Cerrar Sesión" THEN el sistema SHALL cerrar la sesión y redirigir al login

### Requirement 3

**User Story:** Como administrador de empresa, quiero gestionar la información de múltiples empresas, para que pueda manejar las planillas de diferentes organizaciones desde una sola plataforma.

#### Acceptance Criteria

1. WHEN el usuario accede a la gestión de empresas THEN el sistema SHALL mostrar una lista de todas las empresas registradas
2. WHEN el usuario crea una nueva empresa THEN el sistema SHALL validar que el RUC sea válido según formato peruano
3. WHEN el usuario selecciona una empresa THEN el sistema SHALL cambiar el contexto de trabajo a esa empresa específica
4. IF una empresa tiene régimen REMYPE THEN el sistema SHALL validar los límites de ventas anuales (150 UIT microempresa, 1700 UIT pequeña empresa)
5. WHEN el usuario actualiza datos de empresa THEN el sistema SHALL guardar los cambios y actualizar la información en tiempo real

### Requirement 4

**User Story:** Como encargado de recursos humanos, quiero registrar y gestionar empleados con todos sus datos laborales, para que pueda mantener actualizada la información requerida por SUNAT y MTPE según el T-Registro.

#### Acceptance Criteria

1. WHEN el usuario registra un nuevo empleado THEN el sistema SHALL validar que todos los campos obligatorios del T-Registro estén completos
2. WHEN el usuario selecciona un régimen laboral THEN el sistema SHALL aplicar automáticamente las reglas específicas de ese régimen
3. IF el empleado tiene documento tipo pasaporte (07) o extranjero (24) THEN el sistema SHALL requerir el país emisor
4. WHEN el usuario configura el tipo de pago como depósito THEN el sistema SHALL requerir la cuenta interbancaria (CCI)
5. WHEN el usuario asigna horas semanales THEN el sistema SHALL validar que no excedan 48 horas máximo

### Requirement 5

**User Story:** Como calculista de planillas, quiero que el sistema calcule automáticamente los conceptos de planilla según el régimen laboral, para que pueda generar planillas precisas y conformes a la legislación peruana.

#### Acceptance Criteria

1. WHEN el sistema calcula planilla para régimen general THEN el sistema SHALL aplicar gratificaciones completas, CTS completa y 30 días de vacaciones
2. WHEN el sistema calcula planilla para microempresa REMYPE THEN el sistema SHALL aplicar 15 días de vacaciones y indemnización de 10 días por año
3. WHEN el sistema calcula planilla para pequeña empresa REMYPE THEN el sistema SHALL aplicar media gratificación, CTS de 15 días y seguro de vida
4. IF el empleado es del régimen minero THEN el sistema SHALL aplicar remuneración mínima de S/. 1,412.50 y participación en utilidades del 8%
5. WHEN el sistema calcula construcción civil THEN el sistema SHALL aplicar jornales según categoría (operario, oficial, peón) y BUC correspondiente

### Requirement 6

**User Story:** Como responsable de cumplimiento, quiero generar reportes y archivos para SUNAT y MTPE, para que pueda cumplir con las obligaciones legales de presentación de información laboral.

#### Acceptance Criteria

1. WHEN el usuario genera archivo PLAME THEN el sistema SHALL crear el archivo con formato ffffaaaamm###########.rem usando códigos de Tabla 22
2. WHEN el usuario genera archivo T-Registro THEN el sistema SHALL crear el archivo RP\_###########.tra con los 29 campos requeridos
3. WHEN el sistema exporta conceptos THEN el sistema SHALL usar los códigos SUNAT correctos (0121 para básico, 0401 para gratificaciones, etc.)
4. IF hay errores en los datos THEN el sistema SHALL mostrar un reporte de validación antes de generar los archivos
5. WHEN el usuario descarga reportes THEN el sistema SHALL generar archivos en formato requerido por las entidades fiscalizadoras

### Requirement 7

**User Story:** Como usuario del sistema, quiero una interfaz responsive y moderna usando las librerías disponibles, para que pueda trabajar eficientemente desde cualquier dispositivo.

#### Acceptance Criteria

1. WHEN el usuario accede desde cualquier dispositivo THEN el sistema SHALL mostrar una interfaz responsive usando Tailwind CSS
2. WHEN el usuario interactúa con componentes THEN el sistema SHALL usar Headless UI para elementos como modales, dropdowns y formularios
3. WHEN el usuario visualiza datos THEN el sistema SHALL usar Lucide Vue Next para iconos consistentes en toda la aplicación
4. IF se requieren gráficos THEN el sistema SHALL usar ApexCharts para visualizaciones de datos de planilla
5. WHEN el usuario trabaja con fechas THEN el sistema SHALL usar Day.js para formateo y cálculos de fechas laborales

### Requirement 8

**User Story:** Como calculista de planillas, quiero gestionar el cálculo y provisión de CTS (Compensación por Tiempo de Servicios), para que pueda cumplir con las obligaciones de depósitos semestrales según la legislación peruana.

#### Acceptance Criteria

1. WHEN el sistema calcula CTS THEN el sistema SHALL considerar la remuneración computable (básico + asignación familiar + horas extras promedio)
2. WHEN es período de depósito (mayo y noviembre) THEN el sistema SHALL calcular CTS proporcional desde el último depósito
3. IF el empleado es de régimen general THEN el sistema SHALL calcular CTS completa (1/12 de remuneración por mes trabajado)
4. IF el empleado es de pequeña empresa REMYPE THEN el sistema SHALL calcular CTS de 15 días por año con tope de 90 días
5. WHEN el empleado cesa THEN el sistema SHALL calcular CTS trunca hasta la fecha de cese

### Requirement 9

**User Story:** Como calculista de planillas, quiero gestionar el cálculo de gratificaciones legales, para que pueda cumplir con los pagos obligatorios de julio y diciembre según cada régimen laboral.

#### Acceptance Criteria

1. WHEN es período de gratificaciones (julio/diciembre) THEN el sistema SHALL calcular gratificación según régimen del empleado
2. IF el empleado es de régimen general THEN el sistema SHALL calcular una remuneración completa más 9% de bonificación extraordinaria
3. IF el empleado es de pequeña empresa REMYPE THEN el sistema SHALL calcular media remuneración por gratificación
4. IF el empleado es de construcción civil THEN el sistema SHALL calcular 40 jornales básicos (7 meses para julio, 5 meses para diciembre)
5. WHEN el empleado trabajó menos de 6 meses THEN el sistema SHALL calcular gratificación proporcional

### Requirement 10

**User Story:** Como encargado de recursos humanos, quiero gestionar el cálculo y registro de vacaciones, para que pueda controlar los períodos vacacionales y pagos correspondientes según cada régimen laboral.

#### Acceptance Criteria

1. WHEN el empleado cumple un año de servicios THEN el sistema SHALL generar automáticamente el derecho vacacional
2. IF el empleado es de régimen general THEN el sistema SHALL asignar 30 días calendario de vacaciones
3. IF el empleado es REMYPE THEN el sistema SHALL asignar 15 días calendario de vacaciones
4. WHEN el empleado toma vacaciones THEN el sistema SHALL calcular la remuneración vacacional más 1/3 adicional
5. WHEN el empleado no goza vacaciones THEN el sistema SHALL calcular compensación vacacional (triple remuneración)

### Requirement 11

**User Story:** Como encargado de recursos humanos, quiero procesar liquidaciones de beneficios sociales al cese, para que pueda calcular correctamente todos los conceptos adeudados al trabajador según su régimen laboral.

#### Acceptance Criteria

1. WHEN un empleado cesa THEN el sistema SHALL calcular automáticamente todos los beneficios pendientes
2. WHEN se procesa liquidación THEN el sistema SHALL incluir CTS trunca, gratificación trunca, vacaciones truncas y compensación vacacional
3. IF el cese es por despido injustificado THEN el sistema SHALL calcular indemnización según régimen (45 días régimen general, 20 días pequeña empresa, 10 días microempresa)
4. WHEN se calcula liquidación THEN el sistema SHALL aplicar descuentos pendientes (préstamos, adelantos, etc.)
5. IF hay vacaciones no gozadas THEN el sistema SHALL calcular triple remuneración por días no disfrutados

### Requirement 12

**User Story:** Como administrador del sistema, quiero gestionar los parámetros legales actualizables, para que pueda mantener el sistema actualizado con los cambios en la legislación peruana.

#### Acceptance Criteria

1. WHEN cambian los parámetros legales THEN el sistema SHALL permitir actualizar RMV, UIT, asignación familiar desde una interfaz administrativa
2. WHEN se actualiza la UIT THEN el sistema SHALL recalcular automáticamente los límites REMYPE (150 UIT y 1700 UIT)
3. WHEN se modifica la RMV THEN el sistema SHALL actualizar la remuneración mínima minera (RMV + 25%)
4. IF hay cambios en jornales de construcción civil THEN el sistema SHALL permitir actualizar las tarifas por categoría
5. WHEN se actualizan parámetros THEN el sistema SHALL aplicar los cambios a partir de la fecha de vigencia especificada
