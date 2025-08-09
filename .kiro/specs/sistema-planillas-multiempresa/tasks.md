# Implementation Plan

- [x] 1. Configurar estructura base del proyecto Vue 3
  - Configurar cliente Supabase con autenticación usando tablas auth.users existentes
  - Configurar Pinia stores básicos conectados a tablas companies, company_users, employees
  - Configurar Vue Router con guards que validen company_users.is_active
  - Configurar composables base (useAuth, useSupabase) usando RLS policies existentes
  - _Requirements: 1.1, 1.4, 1.5_

- [x] 2. Implementar sistema de autenticación y login
  - [x] 2.1 Crear composable useAuth para gestión de autenticación
    - Implementar funciones de login, logout usando Supabase Auth
    - Integrar con función get_user_companies() para obtener empresas del usuario
    - Usar tabla company_users para validar permisos y roles
    - Manejar estados de carga y errores de autenticación
    - _Requirements: 1.1, 1.4, 1.5_

  - [x] 2.2 Crear componente LoginForm con diseño profesional
    - Implementar formulario de login con validación usando Tailwind CSS
    - Agregar estados de carga y mensajes de error
    - Implementar diseño responsive para móvil y desktop
    - Usar Headless UI para elementos interactivos si es necesario
    - _Requirements: 1.1, 1.2, 1.3, 7.1, 7.2, 7.3_

  - [x] 2.3 Crear vista de login (LoginView.vue)
    - Integrar LoginForm con lógica de autenticación
    - Implementar redirección post-login al dashboard
    - Manejar errores de autenticación con mensajes claros
    - _Requirements: 1.1, 1.2, 1.3_

- [x] 3. Implementar layout principal con sidebar de navegación
  - [x] 3.1 Crear componente AppSidebar con navegación completa
    - Implementar sidebar responsive con Tailwind CSS
    - Agregar iconos usando Lucide Vue Next
    - Implementar menú de usuario con Headless UI Menu
    - Resaltar opción activa según ruta actual
    - _Requirements: 2.1, 2.2, 2.3, 7.1, 7.2, 7.3_

  - [x] 3.2 Crear layout principal (AppLayout.vue)
    - Integrar AppSidebar con área de contenido principal
    - Implementar diseño responsive para móvil con sidebar colapsable
    - Configurar router-view para mostrar contenido dinámico
    - _Requirements: 2.1, 2.2, 7.1_

  - [x] 3.3 Implementar funcionalidad de cerrar sesión
    - Agregar opción de logout en menú de usuario
    - Limpiar estado de autenticación y redirigir al login
    - Mostrar confirmación antes de cerrar sesión
    - _Requirements: 2.5_

- [x] 4. Implementar gestión multiempresa
  - [x] 4.1 Crear store de empresas (companies.ts)
    - Implementar CRUD usando tabla companies con RLS policies existentes
    - Usar función create_company_with_owner() para crear empresas
    - Integrar con tabla company_settings para configuraciones
    - Usar función user_has_permission() para validar acciones
    - Manejar contexto de empresa activa desde company_users
    - _Requirements: 3.1, 3.2, 3.3, 3.5_

  - [x] 4.2 Crear componente CompanySelector
    - Implementar selector de empresa activa en sidebar
    - Mostrar lista de empresas del usuario con Headless UI Listbox
    - Cambiar contexto de empresa y actualizar estado global
    - _Requirements: 3.3_

  - [x] 4.3 Crear formulario de empresa (CompanyForm.vue)
    - Usar campos de tabla companies (ruc, business_name, trade_name, address, etc.)
    - Integrar con tabla labor_regimes para selección de régimen
    - Validar RUC usando constraint companies_ruc_check existente
    - Validar límites REMYPE usando campos remype_max_uit de labor_regimes
    - _Requirements: 3.2, 3.4, 3.5_

  - [x] 4.4 Crear vista de gestión de empresas (CompaniesView.vue)
    - Implementar lista de empresas con opciones CRUD
    - Agregar modal para crear/editar empresas
    - Implementar búsqueda y filtros de empresas
    - _Requirements: 3.1, 3.2, 3.5_

- [x] 5. Implementar gestión de empleados
  - [x] 5.1 Crear store de empleados (employees.ts)
    - Usar tabla employees con todos los campos T-Registro existentes
    - Cargar catálogos desde sunat_document_types, labor_regimes, pension_systems, health_systems
    - Usar función get_employee_t_registro_data() para exportaciones
    - Integrar con tabla employee_labor_history para cambios de régimen
    - Usar función calculate_family_allowance() para asignación familiar
    - _Requirements: 4.1, 4.2, 4.4, 4.5_

  - [x] 5.2 Crear componente EmployeeForm con validaciones T-Registro
    - Usar todos los campos de tabla employees (29 campos T-Registro)
    - Integrar dropdowns con countries, financial_entities, account_types
    - Usar trigger employee_country_validation_trigger para validar país
    - Aplicar constraint employees_bank_account_required para datos bancarios
    - Usar función can_change_labor_regime() para validar cambios de régimen
    - _Requirements: 4.1, 4.2, 4.3, 4.4, 4.5, 7.1_

  - [x] 5.3 Crear vista de lista de empleados (EmployeesView.vue)
    - Implementar tabla de empleados con paginación
    - Agregar filtros por régimen laboral, estado, etc.
    - Implementar búsqueda por nombre y documento
    - Agregar acciones CRUD con modales
    - _Requirements: 4.1, 4.5_

  - [x] 5.4 Crear vista de detalle de empleado (EmployeeDetailView.vue)
    - Mostrar información completa del empleado
    - Implementar pestañas para datos personales, laborales, beneficios
    - Mostrar historial de cambios de régimen
    - Agregar opciones para editar y gestionar beneficios
    - _Requirements: 4.1, 4.5_

- [x] 6. Implementar cálculos de planilla
  - [x] 6.1 Crear store de planillas (payroll.ts)
    - Usar tablas payroll_periods, payrolls, payroll_calculations existentes
    - Integrar con función calculate_employee_payroll() para cálculos automáticos
    - Usar enum payroll_status para estados (DRAFT, CALCULATED, APPROVED, PAID)
    - Usar función update_payroll_totals() para actualizar totales
    - Integrar con tabla legal_parameters para obtener tasas actuales
    - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5_

  - [x] 6.2 Crear componente PayrollCalculator
    - Usar tabla payroll_calculations para mostrar cálculos detallados
    - Integrar con tabla payroll_items para desglose de conceptos SUNAT
    - Usar funciones calculate_basic_salary(), calculate_overtime_amount(), etc.
    - Mostrar contribuciones usando calculate_employer_contributions()
    - Usar función get_legal_parameter() para obtener tasas vigentes
    - _Requirements: 5.1, 5.2, 5.3, 5.4, 5.5_

  - [x] 6.3 Crear vista de planillas (PayrollView.vue)
    - Implementar lista de planillas por período
    - Mostrar totales y resúmenes con gráficos usando ApexCharts
    - Agregar opciones para calcular, aprobar y marcar como pagada
    - Implementar exportación a Excel y PDF
    - _Requirements: 5.1, 5.5, 7.4_

- [-] 7. Implementar gestión de beneficios sociales
  - [x] 7.1 Crear componente CTSCalculator para cálculo de CTS
    - Usar tabla cts_calculations para almacenar cálculos de CTS
    - Integrar con campo cts_months de labor_regimes para diferentes regímenes
    - Usar función calculate_cts_amount() existente en migraciones
    - Manejar tipos REGULAR y TRUNCATED según calculation_type
    - Integrar con tabla cts_deposits para registro de depósitos
    - _Requirements: 8.1, 8.2, 8.3, 8.4, 8.5_

  - [x] 7.2 Crear componente GratificationCalculator para gratificaciones
    - Usar tabla gratification_calculations para almacenar cálculos
    - Usar campo gratification_months de labor_regimes (1.0 general, 0.5 pequeña empresa)
    - Integrar con función calculate_gratification_amount() existente
    - Manejar tipos JULY y DECEMBER según gratification_type
    - Usar calculation_type FULL o PROPORTIONAL según meses trabajados
    - _Requirements: 9.1, 9.2, 9.3, 9.4, 9.5_

  - [x] 7.3 Crear componente VacationManager para gestión de vacaciones
    - Usar tabla vacation_records para gestionar períodos vacacionales
    - Usar campo vacation_days de labor_regimes (30 general, 15 REMYPE)
    - Integrar con función calculate_vacation_pay() existente
    - Manejar estados PENDING, TAKEN, COMPENSATED según status
    - Usar función calculate_vacation_compensation() para compensaciones
    - _Requirements: 10.1, 10.2, 10.3, 10.4, 10.5_

  - [x] 7.4 Crear componente LiquidationCalculator para liquidaciones
    - Usar tabla liquidation_calculations para cálculos de liquidación
    - Integrar con función calculate_liquidation_benefits() existente
    - Usar tabla liquidation_items para desglose de conceptos
    - Aplicar indemnizaciones usando indemnification_days de labor_regimes
    - Generar liquidation_documents para reportes detallados
    - _Requirements: 11.1, 11.2, 11.3, 11.4, 11.5_

- [ ] 8. Implementar reportes y exportaciones legales
  - [ ] 8.1 Crear componente PLAMEExporter para archivos SUNAT
    - Usar tabla sunat_plame_exports para generar archivos
    - Integrar con tabla payroll_items usando concept_code (Tabla 22)
    - Usar función generate_plame_file() existente en migraciones
    - Validar usando tabla sunat_concepts para códigos válidos
    - Generar archivo con formato ffffaaaamm###########.rem
    - _Requirements: 6.1, 6.2, 6.3_

  - [ ] 8.2 Crear componente TRegistroExporter para archivos MTPE
    - Usar función get_employee_t_registro_data() para obtener datos formateados
    - Integrar con tabla t_registro_exports para tracking de exportaciones
    - Usar todos los campos de employees mapeados a estructura T-Registro
    - Generar archivo RP\_###########.tra con separador | (pipe)
    - Validar usando constraints existentes en tabla employees
    - _Requirements: 6.2, 6.4_

  - [ ] 8.3 Crear vista de reportes (ReportsView.vue)
    - Implementar interfaz para seleccionar tipo de reporte
    - Mostrar opciones de filtrado por período y empleados
    - Agregar vista previa de datos antes de exportar
    - Implementar descarga de múltiples formatos
    - _Requirements: 6.1, 6.2, 6.4, 6.5_

- [ ] 9. Implementar gestión de parámetros legales
  - [ ] 9.1 Crear store de parámetros legales (legal.ts)
    - Usar tabla legal_parameters con todos los parámetros precargados
    - Integrar con función get_legal_parameter() para obtener valores vigentes
    - Manejar effective_date y end_date para vigencias
    - Calcular límites REMYPE usando UIT \* remype_max_uit de labor_regimes
    - Usar parameter_unit (PERCENTAGE, AMOUNT, DAYS, MULTIPLIER) para validaciones
    - _Requirements: 12.1, 12.2, 12.3, 12.4, 12.5_

  - [ ] 9.2 Crear componente LegalParametersManager
    - Implementar interfaz para actualizar RMV, UIT, etc.
    - Mostrar valores actuales y histórico de cambios
    - Validar impacto de cambios en cálculos existentes
    - Implementar confirmación para cambios críticos
    - _Requirements: 12.1, 12.2, 12.3, 12.4, 12.5_

- [ ] 10. Implementar dashboard principal
  - [ ] 10.1 Crear componente DashboardStats con métricas clave
    - Usar vistas dashboard_employee_stats y dashboard_payroll_stats existentes
    - Integrar con tabla payrolls para totales de nómina
    - Usar tabla benefit_alerts para mostrar vencimientos de CTS y gratificaciones
    - Mostrar gráficos usando datos de payroll_calculations agrupados
    - Usar función get_company_dashboard_data() para métricas consolidadas
    - _Requirements: 7.4_

  - [ ] 10.2 Crear vista de dashboard (DashboardView.vue)
    - Integrar componentes de estadísticas y gráficos
    - Implementar diseño responsive con grid de Tailwind
    - Agregar accesos rápidos a funciones principales
    - Mostrar notificaciones y tareas pendientes
    - _Requirements: 7.1, 7.4_

- [ ] 11. Implementar funcionalidades adicionales de UI
  - [ ] 11.1 Crear componentes UI base reutilizables
    - Implementar Button, Input, Select, Modal usando Tailwind
    - Crear Toast notifications para feedback de usuario
    - Implementar Loading states y Skeleton loaders
    - Crear Table component con paginación y ordenamiento
    - _Requirements: 7.1, 7.2_

  - [ ] 11.2 Implementar manejo de fechas con Day.js
    - Crear utilidades para formateo de fechas laborales
    - Implementar cálculos de períodos y rangos de fechas
    - Manejar fechas de vencimiento de beneficios
    - Integrar con componentes de fecha del sistema
    - _Requirements: 7.5_

- [ ] 12. Implementar validaciones y manejo de errores
  - [ ] 12.1 Crear sistema de validación de formularios
    - Implementar validaciones específicas para datos peruanos
    - Crear mensajes de error contextuales
    - Validar RUC, DNI y otros documentos peruanos
    - Implementar validaciones de negocio (límites REMYPE, etc.)
    - _Requirements: 3.2, 4.2, 4.4_

  - [ ] 12.2 Implementar manejo global de errores
    - Crear interceptor para errores de API
    - Implementar toast notifications para errores
    - Manejar errores de autenticación y permisos
    - Crear páginas de error amigables
    - _Requirements: 1.3, 6.4_

- [ ] 13. Implementar gestión de asistencias y suspensiones
  - [ ] 13.1 Crear store de asistencias (attendance.ts)
    - Usar tabla attendance_records para registros diarios
    - Integrar con tabla suspension_types (35 tipos SUNAT)
    - Usar función generate_attendance_summary() para resúmenes mensuales
    - Integrar con tabla attendance_summaries para cálculos
    - Usar función calculate_worked_hours() para cálculo automático de horas
    - _Requirements: 5.1, 5.2_

  - [ ] 13.2 Crear componente AttendanceCalendar para registro diario
    - Implementar calendario mensual con estados de asistencia
    - Usar enum attendance_status (PRESENT, ABSENT, LATE, etc.)
    - Integrar con tabla suspension_types para suspensiones
    - Calcular horas trabajadas automáticamente con check-in/check-out
    - Mostrar resumen de horas ordinarias y extras
    - _Requirements: 5.1, 5.2_

  - [ ] 13.3 Crear componente AttendanceSummary para reportes mensuales
    - Usar tabla attendance_summaries para mostrar totales
    - Mostrar desglose de días (presentes, ausentes, tardanzas, etc.)
    - Calcular deducciones por faltas usando calculate_absence_deductions()
    - Generar working_day_records para exportación PLAME
    - _Requirements: 5.1, 5.2_

- [ ] 14. Implementar importación y exportación de datos
  - [ ] 14.1 Crear store de importación (import.ts)
    - Usar tabla import_templates para plantillas predefinidas
    - Integrar con tabla import_logs para historial de importaciones
    - Usar tabla data_validation_rules para validaciones personalizadas
    - Manejar import_export_queue para procesamiento asíncrono
    - _Requirements: 6.1, 6.2_

  - [ ] 14.2 Crear componente ImportWizard para carga de archivos Excel
    - Usar plantillas de import_templates (empleados, asistencias)
    - Implementar validación usando data_validation_rules
    - Mostrar preview_data antes de confirmar importación
    - Registrar en import_logs con estadísticas detalladas
    - _Requirements: 6.1, 6.2_

  - [ ] 14.3 Crear componente ExportManager para generación de archivos
    - Usar tabla export_logs para historial de exportaciones
    - Implementar exportación a Excel, PDF y formatos SUNAT
    - Generar archivos con cleanup_expired_exports() automático
    - Usar función get_import_export_stats() para estadísticas
    - _Requirements: 6.1, 6.2, 6.5_

- [ ] 15. Implementar auditoría y documentos del sistema
  - [ ] 15.1 Crear store de auditoría (audit.ts)
    - Usar tabla audit_logs para tracking de operaciones
    - Integrar con tabla user_activity_logs para actividad de usuarios
    - Usar función log_audit_event() para registrar cambios
    - Mostrar calculation_audit para trazabilidad de cálculos
    - _Requirements: 6.4_

  - [ ] 15.2 Crear componente DocumentManager para gestión de documentos
    - Usar tabla generated_documents extendida con nuevos campos
    - Integrar con tabla document_access_logs para control de acceso
    - Implementar diferentes access_level (EMPLOYEE, MANAGER, HR, etc.)
    - Manejar document_hash para integridad de archivos
    - _Requirements: 6.1, 6.5_

  - [ ] 15.3 Crear componente AuditTrail para seguimiento de cambios
    - Mostrar audit_logs filtrados por entidad y operación
    - Usar user_activity_logs para análisis de comportamiento
    - Implementar búsqueda por operation_type y entity_type
    - Mostrar old_values y new_values para cambios detallados
    - _Requirements: 6.4_

- [ ] 16. Implementar notificaciones y alertas del sistema
  - [ ] 16.1 Crear store de notificaciones (notifications.ts)
    - Usar tabla system_notifications para alertas del sistema
    - Filtrar por target_companies, target_users y target_roles
    - Manejar diferentes notification_type y severity
    - Implementar expires_at para notificaciones temporales
    - _Requirements: 12.5_

  - [ ] 16.2 Crear componente NotificationCenter
    - Mostrar notificaciones activas usando system_notifications
    - Implementar diferentes tipos: LEGAL_PARAMETER_UPDATE, COMPLIANCE_ALERT, etc.
    - Usar severity para priorizar notificaciones (INFO, WARNING, ERROR, CRITICAL)
    - Permitir marcar como leídas y gestionar action_required
    - _Requirements: 12.5_

- [ ] 17. Implementar métricas y monitoreo del sistema
  - [ ] 17.1 Crear store de métricas (metrics.ts)
    - Usar tabla system_performance_logs para métricas de rendimiento
    - Registrar DATABASE_QUERY, API_REQUEST, CALCULATION_PERFORMANCE
    - Usar tabla import_export_statistics para estadísticas de operaciones
    - Implementar tracking de metric_value por metric_type
    - _Requirements: 7.4_

  - [ ] 17.2 Crear componente SystemMetrics para monitoreo
    - Mostrar gráficos de rendimiento usando ApexCharts
    - Usar system_performance_logs para métricas en tiempo real
    - Implementar alertas cuando metric_value excede límites
    - Mostrar estadísticas de import_export_statistics por período
    - _Requirements: 7.4_

- [ ] 18. Optimización y testing
  - [ ] 18.1 Implementar lazy loading y optimizaciones
    - Configurar lazy loading para rutas principales
    - Optimizar carga de catálogos SUNAT (30+ tablas)
    - Implementar caching de legal_parameters y validation_rules
    - Optimizar rendimiento de tablas con paginación virtual
    - _Requirements: 7.1_

  - [ ] 18.2 Crear tests unitarios para componentes críticos
    - Escribir tests para funciones de cálculo (calculate_cts, calculate_gratification)
    - Probar validaciones usando validation_rules y data_validation_rules
    - Testear composables de autenticación con company_users
    - Crear tests para utilidades de formateo T-Registro y PLAME
    - _Requirements: Todos los requirements_
