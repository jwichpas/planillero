<template>
  <div class="px-4 sm:px-6 lg:px-8">
    <!-- Loading State -->
    <div v-if="loading" class="flex justify-center items-center h-64">
      <div class="animate-spin rounded-full h-8 w-8 border-b-2 border-indigo-600 dark:border-indigo-400"></div>
    </div>

    <!-- Error State -->
    <div v-else-if="error" class="bg-red-50 dark:bg-red-900/20 border border-red-200 dark:border-red-800 rounded-md p-4">
      <div class="flex">
        <AlertCircle class="h-5 w-5 text-red-400" />
        <div class="ml-3">
          <h3 class="text-sm font-medium text-red-800 dark:text-red-200">Error al cargar empleado</h3>
          <p class="mt-1 text-sm text-red-700 dark:text-red-300">{{ error }}</p>
        </div>
      </div>
    </div>

    <!-- Employee Detail Content -->
    <div v-else-if="employee" class="space-y-6">
      <!-- Header -->
      <div class="bg-white dark:bg-gray-800 shadow rounded-lg">
        <div class="px-4 py-5 sm:p-6">
          <div class="flex items-center justify-between">
            <div class="flex items-center">
              <button
                @click="goBack"
                class="mr-4 p-2 text-gray-400 hover:text-gray-600 dark:text-gray-500 dark:hover:text-gray-300 rounded-md hover:bg-gray-100 dark:hover:bg-gray-700"
              >
                <ArrowLeft class="h-5 w-5" />
              </button>
              <div class="flex items-center">
                <div class="h-16 w-16 flex-shrink-0">
                  <div class="h-16 w-16 rounded-full bg-indigo-100 dark:bg-indigo-900 flex items-center justify-center">
                    <span class="text-xl font-medium text-indigo-700 dark:text-indigo-300">
                      {{ getInitials(employee.full_name) }}
                    </span>
                  </div>
                </div>
                <div class="ml-4">
                  <h1 class="text-2xl font-bold text-gray-900 dark:text-white">{{ employee.full_name }}</h1>
                  <div class="flex items-center space-x-4 text-sm text-gray-500 dark:text-gray-400">
                    <span>{{ employee.document_types?.description }}: {{ employee.document_number }}</span>
                    <span>•</span>
                    <span>{{ employee.labor_regimes?.abbreviated_name }}</span>
                    <span>•</span>
                    <span :class="getStatusBadgeClass(employee.status)" class="inline-flex px-2 py-1 text-xs font-semibold rounded-full">
                      {{ getStatusText(employee.status) }}
                    </span>
                  </div>
                </div>
              </div>
            </div>
            <div class="flex space-x-3">
              <button
                @click="editEmployee"
                class="inline-flex items-center px-4 py-2 border border-gray-300 dark:border-gray-600 shadow-sm text-sm font-medium rounded-md text-gray-700 dark:text-gray-200 bg-white dark:bg-gray-700 hover:bg-gray-50 dark:hover:bg-gray-600 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500 dark:focus:ring-offset-gray-800"
              >
                <Edit class="h-4 w-4 mr-2" />
                Editar
              </button>
              <Menu as="div" class="relative inline-block text-left">
                <MenuButton
                  class="inline-flex items-center px-4 py-2 border border-gray-300 shadow-sm text-sm font-medium rounded-md text-gray-700 bg-white hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
                >
                  <MoreVertical class="h-4 w-4 mr-2" />
                  Acciones
                  <ChevronDown class="h-4 w-4 ml-2" />
                </MenuButton>
                <MenuItems
                  class="absolute right-0 z-10 mt-2 w-56 origin-top-right bg-white dark:bg-gray-800 shadow-lg ring-1 ring-black dark:ring-gray-600 ring-opacity-5 focus:outline-none rounded-md"
                >
                  <div class="py-1">
                    <MenuItem v-slot="{ active }">
                      <button
                        @click="calculateBenefits"
                        :class="[active ? 'bg-gray-100 dark:bg-gray-700 text-gray-900 dark:text-white' : 'text-gray-700 dark:text-gray-300', 'group flex items-center px-4 py-2 text-sm w-full text-left']"
                      >
                        <Calculator class="mr-3 h-4 w-4" />
                        Calcular Beneficios
                      </button>
                    </MenuItem>
                    <MenuItem v-slot="{ active }">
                      <button
                        @click="changeLaborRegime"
                        :class="[active ? 'bg-gray-100 dark:bg-gray-700 text-gray-900 dark:text-white' : 'text-gray-700 dark:text-gray-300', 'group flex items-center px-4 py-2 text-sm w-full text-left']"
                      >
                        <RefreshCw class="mr-3 h-4 w-4" />
                        Cambiar Régimen
                      </button>
                    </MenuItem>
                    <MenuItem v-slot="{ active }">
                      <button
                        @click="generateTRegistro"
                        :class="[active ? 'bg-gray-100 dark:bg-gray-700 text-gray-900 dark:text-white' : 'text-gray-700 dark:text-gray-300', 'group flex items-center px-4 py-2 text-sm w-full text-left']"
                      >
                        <FileText class="mr-3 h-4 w-4" />
                        Exportar T-Registro
                      </button>
                    </MenuItem>
                  </div>
                </MenuItems>
              </Menu>
            </div>
          </div>
        </div>
      </div>

      <!-- Tabs -->
      <div class="bg-white shadow rounded-lg">
        <div class="border-b border-gray-200">
          <nav class="-mb-px flex space-x-8 px-6" aria-label="Tabs">
            <button
              v-for="tab in tabs"
              :key="tab.id"
              @click="activeTab = tab.id"
              :class="[
                activeTab === tab.id
                  ? 'border-indigo-500 text-indigo-600 dark:text-indigo-400'
                  : 'border-transparent text-gray-500 dark:text-gray-400 hover:text-gray-700 dark:hover:text-gray-300 hover:border-gray-300 dark:hover:border-gray-600',
                'whitespace-nowrap py-4 px-1 border-b-2 font-medium text-sm flex items-center'
              ]"
            >
              <component :is="tab.icon" class="h-5 w-5 mr-2" />
              {{ tab.name }}
            </button>
          </nav>
        </div>

        <!-- Tab Content -->
        <div class="p-6">
          <!-- Personal Information Tab -->
          <div v-if="activeTab === 'personal'" class="space-y-6">
            <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500 dark:text-gray-400">Tipo de Documento</dt>
                <dd class="text-sm text-gray-900 dark:text-white">{{ employee.document_types?.description || 'N/A' }}</dd>
              </div>
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500 dark:text-gray-400">Número de Documento</dt>
                <dd class="text-sm text-gray-900 dark:text-white">{{ employee.document_number }}</dd>
              </div>
              <div v-if="employee.countries" class="space-y-1">
                <dt class="text-sm font-medium text-gray-500 dark:text-gray-400">País</dt>
                <dd class="text-sm text-gray-900 dark:text-white">{{ employee.countries.name }}</dd>
              </div>
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500 dark:text-gray-400">Nombres</dt>
                <dd class="text-sm text-gray-900 dark:text-white">{{ employee.first_name }}</dd>
              </div>
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500 dark:text-gray-400">Apellidos</dt>
                <dd class="text-sm text-gray-900 dark:text-white">{{ employee.last_name }}</dd>
              </div>
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500 dark:text-gray-400">Email</dt>
                <dd class="text-sm text-gray-900 dark:text-white">{{ employee.email || 'No registrado' }}</dd>
              </div>
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500 dark:text-gray-400">Teléfono</dt>
                <dd class="text-sm text-gray-900 dark:text-white">{{ employee.phone || 'No registrado' }}</dd>
              </div>
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500 dark:text-gray-400">Nivel Educativo</dt>
                <dd class="text-sm text-gray-900 dark:text-white">{{ getEducationLevelText(employee.education_level) }}</dd>
              </div>
            </div>
            <div v-if="employee.address" class="space-y-1">
              <dt class="text-sm font-medium text-gray-500 dark:text-gray-400">Dirección</dt>
              <dd class="text-sm text-gray-900 dark:text-white">{{ employee.address }}</dd>
            </div>
          </div>

          <!-- Employment Information Tab -->
          <div v-if="activeTab === 'employment'" class="space-y-6">
            <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500">Régimen Laboral</dt>
                <dd class="text-sm text-gray-900 flex items-center">
                  {{ employee.labor_regimes?.name || 'N/A' }}
                  <span v-if="employee.labor_regimes?.is_remype" class="ml-2 inline-flex px-2 py-1 text-xs font-semibold rounded-full bg-blue-100 text-blue-800">
                    REMYPE
                  </span>
                </dd>
              </div>
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500">Tipo de Trabajador</dt>
                <dd class="text-sm text-gray-900">{{ getWorkerTypeText(employee.worker_type) }}</dd>
              </div>
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500">Tipo de Contrato</dt>
                <dd class="text-sm text-gray-900">{{ getContractTypeText(employee.contract_type) }}</dd>
              </div>
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500">Sistema de Pensiones</dt>
                <dd class="text-sm text-gray-900">{{ employee.pension_systems?.name || 'N/A' }}</dd>
              </div>
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500">Sistema de Salud</dt>
                <dd class="text-sm text-gray-900">{{ employee.health_systems?.name || 'N/A' }}</dd>
              </div>
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500">Fecha de Ingreso</dt>
                <dd class="text-sm text-gray-900">{{ formatDate(employee.hire_date) }}</dd>
              </div>
              <div v-if="employee.termination_date" class="space-y-1">
                <dt class="text-sm font-medium text-gray-500">Fecha de Cese</dt>
                <dd class="text-sm text-gray-900">{{ formatDate(employee.termination_date) }}</dd>
              </div>
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500">Salario Básico</dt>
                <dd class="text-sm text-gray-900">S/ {{ formatCurrency(employee.basic_salary) }}</dd>
              </div>
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500">Horas Semanales</dt>
                <dd class="text-sm text-gray-900">{{ employee.weekly_hours }} horas</dd>
              </div>
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500">Tipo de Jornada</dt>
                <dd class="text-sm text-gray-900">{{ getWorkdayTypeText(employee.workday_type) }}</dd>
              </div>
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500">Zona de Trabajo</dt>
                <dd class="text-sm text-gray-900">{{ getWorkZoneText(employee.work_zone) }}</dd>
              </div>
              <div class="space-y-1">
                <dt class="text-sm font-medium text-gray-500">Periodicidad de Pago</dt>
                <dd class="text-sm text-gray-900">{{ getPayrollPeriodicityText(employee.payroll_periodicity) }}</dd>
              </div>
            </div>

            <!-- Special Conditions -->
            <div class="border-t pt-6">
              <h4 class="text-lg font-medium text-gray-900 mb-4">Condiciones Especiales</h4>
              <div class="grid grid-cols-2 md:grid-cols-3 lg:grid-cols-4 gap-4">
                <div class="flex items-center">
                  <div :class="employee.is_night_shift ? 'bg-green-100 text-green-800' : 'bg-gray-100 text-gray-800'" class="inline-flex px-2 py-1 text-xs font-semibold rounded-full">
                    {{ employee.is_night_shift ? 'Sí' : 'No' }}
                  </div>
                  <span class="ml-2 text-sm text-gray-600">Trabajo nocturno</span>
                </div>
                <div class="flex items-center">
                  <div :class="employee.is_unionized ? 'bg-green-100 text-green-800' : 'bg-gray-100 text-gray-800'" class="inline-flex px-2 py-1 text-xs font-semibold rounded-full">
                    {{ employee.is_unionized ? 'Sí' : 'No' }}
                  </div>
                  <span class="ml-2 text-sm text-gray-600">Sindicalizado</span>
                </div>
                <div class="flex items-center">
                  <div :class="employee.has_transport_subsidy ? 'bg-green-100 text-green-800' : 'bg-gray-100 text-gray-800'" class="inline-flex px-2 py-1 text-xs font-semibold rounded-full">
                    {{ employee.has_transport_subsidy ? 'Sí' : 'No' }}
                  </div>
                  <span class="ml-2 text-sm text-gray-600">Subsidio de transporte</span>
                </div>
                <div class="flex items-center">
                  <div :class="employee.has_family_allowance ? 'bg-green-100 text-green-800' : 'bg-gray-100 text-gray-800'" class="inline-flex px-2 py-1 text-xs font-semibold rounded-full">
                    {{ employee.has_family_allowance ? 'Sí' : 'No' }}
                  </div>
                  <span class="ml-2 text-sm text-gray-600">Asignación familiar</span>
                </div>
              </div>
              <div v-if="employee.has_family_allowance" class="mt-4">
                <div class="space-y-1">
                  <dt class="text-sm font-medium text-gray-500">Número de Hijos</dt>
                  <dd class="text-sm text-gray-900">{{ employee.family_allowance_children || 0 }}</dd>
                </div>
              </div>
            </div>

            <!-- Payment Information -->
            <div v-if="employee.payment_type === '02'" class="border-t pt-6">
              <h4 class="text-lg font-medium text-gray-900 mb-4">Información Bancaria</h4>
              <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
                <div class="space-y-1">
                  <dt class="text-sm font-medium text-gray-500">Entidad Financiera</dt>
                  <dd class="text-sm text-gray-900">{{ employee.financial_entities?.name || 'N/A' }}</dd>
                </div>
                <div class="space-y-1">
                  <dt class="text-sm font-medium text-gray-500">Tipo de Cuenta</dt>
                  <dd class="text-sm text-gray-900">{{ employee.account_types?.name || 'N/A' }}</dd>
                </div>
                <div class="space-y-1">
                  <dt class="text-sm font-medium text-gray-500">CCI</dt>
                  <dd class="text-sm text-gray-900">{{ employee.bank_account_cci || 'No registrado' }}</dd>
                </div>
              </div>
            </div>
          </div>

          <!-- Benefits Tab -->
          <div v-if="activeTab === 'benefits'" class="space-y-6">
            <!-- Benefits Summary -->
            <div class="grid grid-cols-1 md:grid-cols-3 gap-6">
              <div class="bg-blue-50 rounded-lg p-4">
                <div class="flex items-center">
                  <div class="flex-shrink-0">
                    <Calendar class="h-8 w-8 text-blue-600" />
                  </div>
                  <div class="ml-4">
                    <h4 class="text-lg font-medium text-gray-900">Vacaciones</h4>
                    <p class="text-sm text-gray-600">{{ employee.labor_regimes?.vacation_days || 0 }} días anuales</p>
                  </div>
                </div>
              </div>
              <div class="bg-green-50 rounded-lg p-4">
                <div class="flex items-center">
                  <div class="flex-shrink-0">
                    <Gift class="h-8 w-8 text-green-600" />
                  </div>
                  <div class="ml-4">
                    <h4 class="text-lg font-medium text-gray-900">Gratificaciones</h4>
                    <p class="text-sm text-gray-600">{{ employee.labor_regimes?.gratification_months || 0 }} sueldos</p>
                  </div>
                </div>
              </div>
              <div class="bg-yellow-50 rounded-lg p-4">
                <div class="flex items-center">
                  <div class="flex-shrink-0">
                    <Coins class="h-8 w-8 text-yellow-600" />
                  </div>
                  <div class="ml-4">
                    <h4 class="text-lg font-medium text-gray-900">CTS</h4>
                    <p class="text-sm text-gray-600">{{ employee.labor_regimes?.cts_months || 0 }} meses</p>
                  </div>
                </div>
              </div>
            </div>

            <!-- Benefits Actions -->
            <div class="border-t pt-6">
              <h4 class="text-lg font-medium text-gray-900 mb-4">Gestión de Beneficios</h4>
              <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
                <button
                  @click="calculateCTS"
                  class="flex items-center justify-center px-4 py-3 border border-gray-300 rounded-md shadow-sm bg-white text-sm font-medium text-gray-700 hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
                >
                  <Calculator class="h-5 w-5 mr-2 text-gray-400" />
                  Calcular CTS
                </button>
                <button
                  @click="calculateGratification"
                  class="flex items-center justify-center px-4 py-3 border border-gray-300 rounded-md shadow-sm bg-white text-sm font-medium text-gray-700 hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
                >
                  <Gift class="h-5 w-5 mr-2 text-gray-400" />
                  Calcular Gratificación
                </button>
                <button
                  @click="manageVacations"
                  class="flex items-center justify-center px-4 py-3 border border-gray-300 rounded-md shadow-sm bg-white text-sm font-medium text-gray-700 hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
                >
                  <Calendar class="h-5 w-5 mr-2 text-gray-400" />
                  Gestionar Vacaciones
                </button>
                <button
                  @click="calculateLiquidation"
                  class="flex items-center justify-center px-4 py-3 border border-gray-300 rounded-md shadow-sm bg-white text-sm font-medium text-gray-700 hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
                >
                  <FileText class="h-5 w-5 mr-2 text-gray-400" />
                  Calcular Liquidación
                </button>
              </div>
            </div>

            <!-- Family Allowance Calculation -->
            <div v-if="employee.has_family_allowance" class="border-t pt-6">
              <h4 class="text-lg font-medium text-gray-900 mb-4">Asignación Familiar</h4>
              <div class="bg-gray-50 rounded-lg p-4">
                <div class="flex items-center justify-between">
                  <div>
                    <p class="text-sm font-medium text-gray-900">Monto mensual calculado</p>
                    <p class="text-sm text-gray-600">{{ employee.family_allowance_children || 0 }} hijo(s)</p>
                  </div>
                  <div class="text-right">
                    <p class="text-lg font-semibold text-gray-900">S/ {{ formatCurrency(familyAllowanceAmount) }}</p>
                    <button
                      @click="recalculateFamilyAllowance"
                      class="text-sm text-indigo-600 hover:text-indigo-500"
                    >
                      Recalcular
                    </button>
                  </div>
                </div>
              </div>
            </div>
          </div>

          <!-- Labor History Tab -->
          <div v-if="activeTab === 'history'" class="space-y-6">
            <div class="flex items-center justify-between">
              <h4 class="text-lg font-medium text-gray-900">Historial de Cambios de Régimen</h4>
              <button
                @click="changeLaborRegime"
                class="inline-flex items-center px-4 py-2 border border-transparent text-sm font-medium rounded-md text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
              >
                <RefreshCw class="h-4 w-4 mr-2" />
                Cambiar Régimen
              </button>
            </div>

            <!-- Labor History Loading -->
            <div v-if="laborHistoryLoading" class="flex justify-center py-8">
              <div class="animate-spin rounded-full h-6 w-6 border-b-2 border-indigo-600"></div>
            </div>

            <!-- Labor History List -->
            <div v-else-if="laborHistory.length > 0" class="flow-root">
              <ul role="list" class="-mb-8">
                <li v-for="(historyItem, historyIdx) in laborHistory" :key="historyItem.id">
                  <div class="relative pb-8">
                    <span
                      v-if="historyIdx !== laborHistory.length - 1"
                      class="absolute top-4 left-4 -ml-px h-full w-0.5 bg-gray-200"
                      aria-hidden="true"
                    />
                    <div class="relative flex space-x-3">
                      <div>
                        <span class="h-8 w-8 rounded-full bg-indigo-500 flex items-center justify-center ring-8 ring-white">
                          <RefreshCw class="h-4 w-4 text-white" />
                        </span>
                      </div>
                      <div class="min-w-0 flex-1 pt-1.5 flex justify-between space-x-4">
                        <div>
                          <p class="text-sm text-gray-500">
                            Cambio a régimen
                            <span class="font-medium text-gray-900">{{ historyItem.labor_regimes?.name }}</span>
                          </p>
                          <p v-if="historyItem.reason" class="mt-1 text-sm text-gray-500">{{ historyItem.reason }}</p>
                        </div>
                        <div class="text-right text-sm whitespace-nowrap text-gray-500">
                          <time :datetime="historyItem.effective_date">{{ formatDate(historyItem.effective_date) }}</time>
                        </div>
                      </div>
                    </div>
                  </div>
                </li>
              </ul>
            </div>

            <!-- No History -->
            <div v-else class="text-center py-8">
              <RefreshCw class="mx-auto h-12 w-12 text-gray-400" />
              <h3 class="mt-2 text-sm font-medium text-gray-900">Sin historial de cambios</h3>
              <p class="mt-1 text-sm text-gray-500">
                Este empleado no ha tenido cambios de régimen laboral.
              </p>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Edit Employee Modal -->
    <TransitionRoot as="template" :show="showEditModal">
      <Dialog as="div" class="relative z-10" @close="closeEditModal">
        <TransitionChild
          as="template"
          enter="ease-out duration-300"
          enter-from="opacity-0"
          enter-to="opacity-100"
          leave="ease-in duration-200"
          leave-from="opacity-100"
          leave-to="opacity-0"
        >
          <div class="fixed inset-0 bg-gray-500 bg-opacity-75 transition-opacity" />
        </TransitionChild>

        <div class="fixed inset-0 z-10 overflow-y-auto">
          <div class="flex min-h-full items-end justify-center p-4 text-center sm:items-center sm:p-0">
            <TransitionChild
              as="template"
              enter="ease-out duration-300"
              enter-from="opacity-0 translate-y-4 sm:translate-y-0 sm:scale-95"
              enter-to="opacity-100 translate-y-0 sm:scale-100"
              leave="ease-in duration-200"
              leave-from="opacity-100 translate-y-0 sm:scale-100"
              leave-to="opacity-0 translate-y-4 sm:translate-y-0 sm:scale-95"
            >
              <DialogPanel class="relative transform overflow-hidden rounded-lg bg-white px-4 pb-4 pt-5 text-left shadow-xl transition-all sm:my-8 sm:w-full sm:max-w-4xl sm:p-6">
                <div class="absolute right-0 top-0 pr-4 pt-4">
                  <button
                    type="button"
                    class="rounded-md bg-white text-gray-400 hover:text-gray-500 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:ring-offset-2"
                    @click="closeEditModal"
                  >
                    <X class="h-6 w-6" />
                  </button>
                </div>
                <div class="sm:flex sm:items-start">
                  <div class="w-full mt-3 text-center sm:ml-4 sm:mt-0 sm:text-left">
                    <DialogTitle as="h3" class="text-lg font-medium leading-6 text-gray-900">
                      Editar Empleado
                    </DialogTitle>
                    <div class="mt-6">
                      <EmployeeForm
                        :employee="employee"
                        :is-editing="true"
                        @submit="handleEmployeeUpdate"
                        @cancel="closeEditModal"
                      />
                    </div>
                  </div>
                </div>
              </DialogPanel>
            </TransitionChild>
          </div>
        </div>
      </Dialog>
    </TransitionRoot>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useEmployeesStore } from '@/stores/employees'
import EmployeeForm from '@/components/forms/EmployeeForm.vue'
import type { Database } from '@/utils/supabase'

// Types
type EmployeeRow = Database['public']['Tables']['employees']['Row']
type EmployeeWithRelations = EmployeeRow & {
  labor_regimes?: Record<string, unknown>
  document_types?: Record<string, unknown>
  pension_systems?: Record<string, unknown>
  health_systems?: Record<string, unknown>
  countries?: Record<string, unknown>
  financial_entities?: Record<string, unknown>
  account_types?: Record<string, unknown>
  full_name?: string | null
}

type LaborHistory = {
  id: string
  effective_date: string
  end_date: string | null
  reason: string | null
  labor_regimes?: { name?: string }
}
import {
  Dialog,
  DialogPanel,
  DialogTitle,
  Menu,
  MenuButton,
  MenuItem,
  MenuItems,
  TransitionChild,
  TransitionRoot,
} from '@headlessui/vue'
import {
  ArrowLeft,
  Edit,
  MoreVertical,
  ChevronDown,
  Calculator,
  RefreshCw,
  FileText,
  AlertCircle,
  User,
  Briefcase,
  Gift,
  History,
  Calendar,
  Coins,
  X,
} from 'lucide-vue-next'

const route = useRoute()
const router = useRouter()
const employeesStore = useEmployeesStore()

// Reactive state
const employee = ref<EmployeeWithRelations | null>(null)
const loading = ref(true)
const error = ref<string | null>(null)
const activeTab = ref('personal')
const showEditModal = ref(false)
const laborHistory = ref<LaborHistory[]>([])
const laborHistoryLoading = ref(false)
const familyAllowanceAmount = ref(0)

// Tab configuration
const tabs = [
  { id: 'personal', name: 'Datos Personales', icon: User },
  { id: 'employment', name: 'Información Laboral', icon: Briefcase },
  { id: 'benefits', name: 'Beneficios', icon: Gift },
  { id: 'history', name: 'Historial', icon: History },
]

// Computed properties
const employeeId = computed(() => route.params.id as string)

// Methods
const goBack = () => {
  router.push('/employees')
}

const editEmployee = () => {
  showEditModal.value = true
}

const closeEditModal = () => {
  showEditModal.value = false
}

const handleEmployeeUpdate = async (employeeData: Partial<EmployeeWithRelations>) => {
  if (!employee.value?.id) return

  try {
    await employeesStore.updateEmployee(employee.value.id, employeeData)
    closeEditModal()
    // Refresh employee data
    await loadEmployee()
  } catch (error) {
    console.error('Error updating employee:', error)
  }
}

const loadEmployee = async () => {
  if (!employeeId.value) return

  loading.value = true
  error.value = null

  try {
    const employeeData = await employeesStore.getEmployeeById(employeeId.value)
    if (employeeData) {
      employee.value = employeeData
      // Load family allowance if applicable
      if (employeeData.has_family_allowance) {
        await loadFamilyAllowance()
      }
    } else {
      error.value = 'Empleado no encontrado'
    }
  } catch (err) {
    error.value = err instanceof Error ? err.message : 'Error al cargar empleado'
    console.error('Error loading employee:', err)
  } finally {
    loading.value = false
  }
}

const loadLaborHistory = async () => {
  if (!employeeId.value) return

  laborHistoryLoading.value = true
  try {
    const history = await employeesStore.getEmployeeLaborHistory(employeeId.value)
    laborHistory.value = history
  } catch (err) {
    console.error('Error loading labor history:', err)
  } finally {
    laborHistoryLoading.value = false
  }
}

const loadFamilyAllowance = async () => {
  if (!employeeId.value) return

  try {
    const amount = await employeesStore.calculateFamilyAllowance(employeeId.value)
    familyAllowanceAmount.value = amount
  } catch (err) {
    console.error('Error calculating family allowance:', err)
  }
}

const recalculateFamilyAllowance = async () => {
  await loadFamilyAllowance()
}

// Action methods (placeholders for future implementation)
const calculateBenefits = () => {
  // TODO: Implement benefits calculation modal
  console.log('Calculate benefits for employee:', employee.value?.id)
}

const changeLaborRegime = () => {
  // TODO: Implement labor regime change modal
  console.log('Change labor regime for employee:', employee.value?.id)
}

const generateTRegistro = async () => {
  if (!employeeId.value) return

  try {
    const tRegistroData = await employeesStore.getEmployeeTRegistroData(employeeId.value)
    console.log('T-Registro data:', tRegistroData)
    // TODO: Generate and download T-Registro file
  } catch (err) {
    console.error('Error generating T-Registro:', err)
  }
}

const calculateCTS = () => {
  // TODO: Implement CTS calculation modal
  console.log('Calculate CTS for employee:', employee.value?.id)
}

const calculateGratification = () => {
  // TODO: Implement gratification calculation modal
  console.log('Calculate gratification for employee:', employee.value?.id)
}

const manageVacations = () => {
  // TODO: Implement vacation management modal
  console.log('Manage vacations for employee:', employee.value?.id)
}

const calculateLiquidation = () => {
  // TODO: Implement liquidation calculation modal
  console.log('Calculate liquidation for employee:', employee.value?.id)
}

// Utility functions
const getInitials = (fullName: string | null | undefined): string => {
  if (!fullName) return 'NN'
  return fullName
    .split(' ')
    .map(name => name.charAt(0))
    .join('')
    .substring(0, 2)
    .toUpperCase()
}

const formatCurrency = (amount: number) => {
  return new Intl.NumberFormat('es-PE', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2
  }).format(amount)
}

const formatDate = (dateString: string) => {
  return new Date(dateString).toLocaleDateString('es-PE', {
    year: 'numeric',
    month: '2-digit',
    day: '2-digit'
  })
}

const getStatusText = (status: string | null): string => {
  if (!status) return 'Sin estado'
  const statusMap: Record<string, string> = {
    '01': 'Activo',
    '02': 'Inactivo',
    '03': 'Suspendido',
    '04': 'Cesado'
  }
  return statusMap[status] || 'Desconocido'
}

const getStatusBadgeClass = (status: string | null): string => {
  if (!status) return 'bg-gray-100 text-gray-800'
  const classMap: Record<string, string> = {
    '01': 'bg-green-100 text-green-800',
    '02': 'bg-gray-100 text-gray-800',
    '03': 'bg-yellow-100 text-yellow-800',
    '04': 'bg-red-100 text-red-800'
  }
  return classMap[status] || 'bg-gray-100 text-gray-800'
}

const getEducationLevelText = (level: string | null): string => {
  if (!level) return 'No especificado'
  const levelMap: Record<string, string> = {
    '01': 'Sin nivel',
    '02': 'Educación inicial',
    '03': 'Primaria incompleta',
    '04': 'Primaria completa',
    '05': 'Secundaria incompleta',
    '06': 'Secundaria completa',
    '07': 'Superior no universitaria incompleta',
    '08': 'Superior no universitaria completa',
    '09': 'Superior universitaria incompleta',
    '10': 'Superior universitaria completa',
    '11': 'Grado de maestría',
    '12': 'Grado de doctor'
  }
  return levelMap[level] || 'No especificado'
}

const getWorkerTypeText = (type: string) => {
  const typeMap: Record<string, string> = {
    '01': 'Empleado',
    '02': 'Obrero',
    '03': 'Trabajador de construcción civil',
    '04': 'Trabajador del hogar',
    '05': 'Trabajador pesquero'
  }
  return typeMap[type] || 'No especificado'
}

const getContractTypeText = (type: string) => {
  const typeMap: Record<string, string> = {
    '01': 'Contrato a plazo indeterminado',
    '02': 'Contrato a plazo fijo',
    '03': 'Contrato de obra o servicio',
    '04': 'Contrato intermitente',
    '05': 'Contrato de temporada'
  }
  return typeMap[type] || 'No especificado'
}

const getWorkdayTypeText = (type: string | null): string => {
  if (!type) return 'No especificado'
  const typeMap: Record<string, string> = {
    '01': 'Jornada ordinaria',
    '02': 'Jornada reducida',
    '03': 'Jornada atípica',
    '04': 'Jornada acumulativa'
  }
  return typeMap[type] || 'No especificado'
}

const getWorkZoneText = (zone: string | null): string => {
  if (!zone) return 'No especificado'
  const zoneMap: Record<string, string> = {
    '01': 'Zona urbana',
    '02': 'Zona rural',
    '03': 'Zona de frontera',
    '04': 'Zona de selva'
  }
  return zoneMap[zone] || 'No especificado'
}

const getPayrollPeriodicityText = (periodicity: string | null): string => {
  if (!periodicity) return 'No especificado'
  const periodicityMap: Record<string, string> = {
    '1': 'Mensual',
    '2': 'Quincenal',
    '3': 'Semanal',
    '4': 'Diario'
  }
  return periodicityMap[periodicity] || 'No especificado'
}

// Watch for tab changes to load data as needed
watch(activeTab, (newTab) => {
  if (newTab === 'history' && laborHistory.value.length === 0) {
    loadLaborHistory()
  }
})

// Lifecycle
onMounted(async () => {
  await employeesStore.loadCatalogs()
  await loadEmployee()
})
</script>
