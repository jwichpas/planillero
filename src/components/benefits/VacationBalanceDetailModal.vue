<template>
  <TransitionRoot as="template" :show="show">
    <Dialog as="div" class="relative z-10" @close="$emit('close')">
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
            <DialogPanel
              class="relative transform overflow-hidden rounded-lg bg-white px-4 pb-4 pt-5 text-left shadow-xl transition-all sm:my-8 sm:w-full sm:max-w-4xl sm:p-6"
            >
              <div>
                <div class="mx-auto flex h-12 w-12 items-center justify-center rounded-full bg-blue-100">
                  <Calendar class="h-6 w-6 text-blue-600" />
                </div>
                <div class="mt-3 text-center sm:mt-5">
                  <DialogTitle as="h3" class="text-base font-semibold leading-6 text-gray-900">
                    Balance de Vacaciones
                  </DialogTitle>
                  <div class="mt-2">
                    <p class="text-sm text-gray-500">
                      Detalle completo del balance vacacional y uso de vacaciones
                    </p>
                  </div>
                </div>
              </div>

              <div v-if="vacationBalance" class="mt-6">
                <!-- Employee Info -->
                <div class="bg-gray-50 rounded-lg p-4 mb-6">
                  <h4 class="text-sm font-medium text-gray-900 mb-3">Información del Empleado</h4>
                  <div class="grid grid-cols-2 gap-4 text-sm">
                    <div>
                      <span class="font-medium text-gray-700">Nombre:</span>
                      <span class="ml-2">{{ vacationBalance.employees?.full_name }}</span>
                    </div>
                    <div>
                      <span class="font-medium text-gray-700">Documento:</span>
                      <span class="ml-2">{{ vacationBalance.employees?.document_number }}</span>
                    </div>
                    <div>
                      <span class="font-medium text-gray-700">Fecha de ingreso:</span>
                      <span class="ml-2">{{ formatDate(vacationBalance.employees?.hire_date) }}</span>
                    </div>
                    <div>
                      <span class="font-medium text-gray-700">Régimen laboral:</span>
                      <span class="ml-2">{{ vacationBalance.labor_regimes?.name }}</span>
                    </div>
                  </div>
                </div>

                <!-- Balance Summary -->
                <div class="grid grid-cols-1 md:grid-cols-3 gap-6 mb-6">
                  <div class="bg-blue-50 rounded-lg p-4">
                    <div class="flex items-center">
                      <Calendar class="h-8 w-8 text-blue-600" />
                      <div class="ml-3">
                        <p class="text-sm font-medium text-blue-900">Días Ganados</p>
                        <p class="text-2xl font-bold text-blue-600">{{ vacationBalance.earned_days }}</p>
                      </div>
                    </div>
                  </div>

                  <div class="bg-green-50 rounded-lg p-4">
                    <div class="flex items-center">
                      <CheckCircle class="h-8 w-8 text-green-600" />
                      <div class="ml-3">
                        <p class="text-sm font-medium text-green-900">Días Usados</p>
                        <p class="text-2xl font-bold text-green-600">{{ vacationBalance.used_days }}</p>
                      </div>
                    </div>
                  </div>

                  <div class="bg-yellow-50 rounded-lg p-4">
                    <div class="flex items-center">
                      <Clock class="h-8 w-8 text-yellow-600" />
                      <div class="ml-3">
                        <p class="text-sm font-medium text-yellow-900">Días Pendientes</p>
                        <p class="text-2xl font-bold text-yellow-600">{{ vacationBalance.remaining_days }}</p>
                      </div>
                    </div>
                  </div>
                </div>

                <!-- Balance Details -->
                <div class="grid grid-cols-1 md:grid-cols-2 gap-6 mb-6">
                  <!-- Basic Info -->
                  <div class="space-y-4">
                    <h4 class="text-sm font-medium text-gray-900">Información del Balance</h4>

                    <div class="space-y-3">
                      <div class="flex justify-between">
                        <span class="text-sm text-gray-600">Año vacacional:</span>
                        <span class="text-sm font-medium">{{ vacationBalance.vacation_year }}</span>
                      </div>

                      <div class="flex justify-between">
                        <span class="text-sm text-gray-600">Período:</span>
                        <span class="text-sm font-medium">
                          {{ formatDate(vacationBalance.year_start_date) }} -
                          {{ formatDate(vacationBalance.year_end_date) }}
                        </span>
                      </div>

                      <div class="flex justify-between">
                        <span class="text-sm text-gray-600">Estado:</span>
                        <span
                          class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium"
                          :class="vacationBalance.is_current ? 'bg-green-100 text-green-800' : 'bg-gray-100 text-gray-800'"
                        >
                          {{ vacationBalance.is_current ? 'Activo' : 'Histórico' }}
                        </span>
                      </div>

                      <div class="flex justify-between">
                        <span class="text-sm text-gray-600">Días totales:</span>
                        <span class="text-sm font-medium">{{ vacationBalance.total_vacation_days }}</span>
                      </div>

                      <div class="flex justify-between">
                        <span class="text-sm text-gray-600">Salario básico:</span>
                        <span class="text-sm font-medium">S/ {{ vacationBalance.employee_basic_salary?.toFixed(2) }}</span>
                      </div>
                    </div>
                  </div>

                  <!-- Monetary Values -->
                  <div class="space-y-4">
                    <h4 class="text-sm font-medium text-gray-900">Valores Monetarios</h4>

                    <div class="space-y-3">
                      <div class="flex justify-between">
                        <span class="text-sm text-gray-600">Tarifa diaria:</span>
                        <span class="text-sm font-medium">S/ {{ vacationBalance.daily_vacation_rate?.toFixed(2) }}</span>
                      </div>

                      <div class="flex justify-between">
                        <span class="text-sm text-gray-600">Valor monetario:</span>
                        <span class="text-sm font-medium">S/ {{ vacationBalance.monetary_value?.toFixed(2) }}</span>
                      </div>

                      <div class="flex justify-between">
                        <span class="text-sm text-gray-600">Tasa de compensación:</span>
                        <span class="text-sm font-medium">{{ vacationBalance.compensation_rate }}x</span>
                      </div>

                      <div class="flex justify-between">
                        <span class="text-sm text-gray-600">Compensación total:</span>
                        <span class="text-sm font-medium">S/ {{ vacationBalance.total_compensation?.toFixed(2) }}</span>
                      </div>
                    </div>
                  </div>
                </div>

                <!-- Vacation Usage History -->
                <div class="mb-6">
                  <div class="flex items-center justify-between mb-4">
                    <h4 class="text-sm font-medium text-gray-900">Historial de Uso</h4>
                    <div class="flex space-x-2">
                      <button
                        @click="showTakeModal = true"
                        :disabled="vacationBalance.remaining_days <= 0"
                        class="inline-flex items-center px-3 py-1 border border-transparent text-xs font-medium rounded text-blue-700 bg-blue-100 hover:bg-blue-200 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 disabled:opacity-50"
                      >
                        <Calendar class="h-3 w-3 mr-1" />
                        Tomar Vacaciones
                      </button>
                      <button
                        @click="showCompensateModal = true"
                        :disabled="vacationBalance.remaining_days <= 0"
                        class="inline-flex items-center px-3 py-1 border border-transparent text-xs font-medium rounded text-yellow-700 bg-yellow-100 hover:bg-yellow-200 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-yellow-500 disabled:opacity-50"
                      >
                        <DollarSign class="h-3 w-3 mr-1" />
                        Compensar
                      </button>
                    </div>
                  </div>

                  <div v-if="vacationBalance.vacation_usage && vacationBalance.vacation_usage.length > 0" class="space-y-3">
                    <div
                      v-for="usage in vacationBalance.vacation_usage"
                      :key="usage.id"
                      class="bg-gray-50 rounded-lg p-3"
                    >
                      <div class="flex items-center justify-between">
                        <div class="flex items-center">
                          <div
                            class="h-8 w-8 rounded-full flex items-center justify-center"
                            :class="getUsageTypeColor(usage.usage_type)"
                          >
                            <component :is="getUsageTypeIcon(usage.usage_type)" class="h-4 w-4 text-white" />
                          </div>
                          <div class="ml-3">
                            <p class="text-sm font-medium text-gray-900">
                              {{ getUsageTypeText(usage.usage_type) }}
                            </p>
                            <p class="text-xs text-gray-500">
                              {{ formatDate(usage.start_date) }} - {{ formatDate(usage.end_date) }}
                            </p>
                          </div>
                        </div>
                        <div class="text-right">
                          <p class="text-sm font-medium text-gray-900">{{ usage.days_used }} días</p>
                          <p class="text-xs text-gray-500">S/ {{ usage.total_amount?.toFixed(2) }}</p>
                        </div>
                      </div>
                    </div>
                  </div>

                  <div v-else class="text-center py-6 text-gray-500">
                    <Calendar class="h-12 w-12 mx-auto text-gray-300 mb-2" />
                    <p class="text-sm">No hay registros de uso de vacaciones</p>
                  </div>
                </div>

                <!-- Audit Info -->
                <div class="pt-4 border-t border-gray-200">
                  <h4 class="text-sm font-medium text-gray-900 mb-3">Información de Auditoría</h4>
                  <div class="grid grid-cols-2 gap-4 text-xs text-gray-500">
                    <div>
                      <span class="font-medium">Creado:</span>
                      <span class="ml-2">{{ formatDateTime(vacationBalance.created_at) }}</span>
                    </div>
                    <div v-if="vacationBalance.updated_at">
                      <span class="font-medium">Actualizado:</span>
                      <span class="ml-2">{{ formatDateTime(vacationBalance.updated_at) }}</span>
                    </div>
                    <div v-if="vacationBalance.last_calculation_date">
                      <span class="font-medium">Último cálculo:</span>
                      <span class="ml-2">{{ formatDateTime(vacationBalance.last_calculation_date) }}</span>
                    </div>
                  </div>
                </div>
              </div>

              <div class="mt-6 sm:mt-6">
                <button
                  type="button"
                  @click="$emit('close')"
                  class="inline-flex w-full justify-center rounded-md bg-white px-3 py-2 text-sm font-semibold text-gray-900 shadow-sm ring-1 ring-inset ring-gray-300 hover:bg-gray-50"
                >
                  Cerrar
                </button>
              </div>
            </DialogPanel>
          </TransitionChild>
        </div>
      </div>
    </Dialog>

    <!-- Take Vacation Modal -->
    <VacationTakeUsageModal
      :show="showTakeModal"
      :vacation-balance="vacationBalance"
      @close="showTakeModal = false"
      @taken="handleVacationTaken"
    />

    <!-- Compensate Vacation Modal -->
    <VacationCompensateUsageModal
      :show="showCompensateModal"
      :vacation-balance="vacationBalance"
      @close="showCompensateModal = false"
      @compensated="handleVacationCompensated"
    />
  </TransitionRoot>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { Dialog, DialogPanel, DialogTitle, TransitionChild, TransitionRoot } from '@headlessui/vue'
import { Calendar, CheckCircle, Clock, DollarSign, Plane, CreditCard } from 'lucide-vue-next'
import { useBenefitsStore } from '@/stores/benefits'
import VacationTakeUsageModal from './VacationTakeUsageModal.vue'
import VacationCompensateUsageModal from './VacationCompensateUsageModal.vue'

interface Props {
  show: boolean
  vacationBalance: unknown
}

interface Emits {
  (e: 'close'): void
}

defineProps<Props>()
defineEmits<Emits>()

const benefitsStore = useBenefitsStore()

// Modal state
const showTakeModal = ref(false)
const showCompensateModal = ref(false)

// Methods
const formatDate = (dateString: string | null) => {
  if (!dateString) return '-'
  return new Date(dateString).toLocaleDateString('es-PE', {
    year: 'numeric',
    month: 'long',
    day: 'numeric',
  })
}

const formatDateTime = (dateString: string | null) => {
  if (!dateString) return '-'
  return new Date(dateString).toLocaleString('es-PE', {
    year: 'numeric',
    month: 'short',
    day: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  })
}

const getUsageTypeColor = (type: string) => {
  switch (type) {
    case 'VACATION':
      return 'bg-blue-500'
    case 'COMPENSATION':
      return 'bg-yellow-500'
    case 'LIQUIDATION':
      return 'bg-red-500'
    default:
      return 'bg-gray-500'
  }
}

const getUsageTypeIcon = (type: string) => {
  switch (type) {
    case 'VACATION':
      return Plane
    case 'COMPENSATION':
      return DollarSign
    case 'LIQUIDATION':
      return CreditCard
    default:
      return Calendar
  }
}

const getUsageTypeText = (type: string) => {
  switch (type) {
    case 'VACATION':
      return 'Vacaciones Tomadas'
    case 'COMPENSATION':
      return 'Compensación'
    case 'LIQUIDATION':
      return 'Liquidación'
    default:
      return type
  }
}

const handleVacationTaken = () => {
  showTakeModal.value = false
  // Refresh the balance data
  benefitsStore.fetchVacationBalances()
}

const handleVacationCompensated = () => {
  showCompensateModal.value = false
  // Refresh the balance data
  benefitsStore.fetchVacationBalances()
}
</script>
