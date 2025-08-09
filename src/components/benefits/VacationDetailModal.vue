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
              class="relative transform overflow-hidden rounded-lg bg-white px-4 pb-4 pt-5 text-left shadow-xl transition-all sm:my-8 sm:w-full sm:max-w-2xl sm:p-6"
            >
              <div>
                <div class="mx-auto flex h-12 w-12 items-center justify-center rounded-full bg-blue-100">
                  <Calendar class="h-6 w-6 text-blue-600" />
                </div>
                <div class="mt-3 text-center sm:mt-5">
                  <DialogTitle as="h3" class="text-base font-semibold leading-6 text-gray-900">
                    Detalle de Vacaciones
                  </DialogTitle>
                  <div class="mt-2">
                    <p class="text-sm text-gray-500">
                      Información completa del período vacacional
                    </p>
                  </div>
                </div>
              </div>

              <div v-if="vacationRecord" class="mt-6">
                <!-- Employee Info -->
                <div class="bg-gray-50 rounded-lg p-4 mb-6">
                  <h4 class="text-sm font-medium text-gray-900 mb-3">Información del Empleado</h4>
                  <div class="grid grid-cols-2 gap-4 text-sm">
                    <div>
                      <span class="font-medium text-gray-700">Nombre:</span>
                      <span class="ml-2">{{ vacationRecord.employees?.full_name }}</span>
                    </div>
                    <div>
                      <span class="font-medium text-gray-700">Documento:</span>
                      <span class="ml-2">{{ vacationRecord.employees?.document_number }}</span>
                    </div>
                    <div>
                      <span class="font-medium text-gray-700">Fecha de ingreso:</span>
                      <span class="ml-2">{{ formatDate(vacationRecord.employees?.hire_date) }}</span>
                    </div>
                    <div>
                      <span class="font-medium text-gray-700">Régimen laboral:</span>
                      <span class="ml-2">{{ vacationRecord.labor_regimes?.name }}</span>
                    </div>
                  </div>
                </div>

                <!-- Vacation Details -->
                <div class="grid grid-cols-1 md:grid-cols-2 gap-6">
                  <!-- Basic Info -->
                  <div class="space-y-4">
                    <h4 class="text-sm font-medium text-gray-900">Información Básica</h4>

                    <div class="space-y-3">
                      <div class="flex justify-between">
                        <span class="text-sm text-gray-600">Año vacacional:</span>
                        <span class="text-sm font-medium">{{ vacationRecord.vacation_year }}</span>
                      </div>

                      <div class="flex justify-between">
                        <span class="text-sm text-gray-600">Estado:</span>
                        <span
                          class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium"
                          :class="getStatusBadgeColor(vacationRecord.status)"
                        >
                          {{ getStatusText(vacationRecord.status) }}
                        </span>
                      </div>

                      <div class="flex justify-between">
                        <span class="text-sm text-gray-600">Días ganados:</span>
                        <span class="text-sm font-medium">{{ vacationRecord.earned_days }}</span>
                      </div>

                      <div class="flex justify-between">
                        <span class="text-sm text-gray-600">Días pendientes:</span>
                        <span class="text-sm font-medium">{{ vacationRecord.pending_days || vacationRecord.earned_days }}</span>
                      </div>

                      <div class="flex justify-between">
                        <span class="text-sm text-gray-600">Días tomados:</span>
                        <span class="text-sm font-medium">{{ vacationRecord.taken_days || 0 }}</span>
                      </div>

                      <div v-if="vacationRecord.expiry_date" class="flex justify-between">
                        <span class="text-sm text-gray-600">Fecha de vencimiento:</span>
                        <span class="text-sm font-medium">{{ formatDate(vacationRecord.expiry_date) }}</span>
                      </div>
                    </div>
                  </div>

                  <!-- Dates and Payments -->
                  <div class="space-y-4">
                    <h4 class="text-sm font-medium text-gray-900">Fechas y Pagos</h4>

                    <div class="space-y-3">
                      <div v-if="vacationRecord.start_date" class="flex justify-between">
                        <span class="text-sm text-gray-600">Fecha de inicio:</span>
                        <span class="text-sm font-medium">{{ formatDate(vacationRecord.start_date) }}</span>
                      </div>

                      <div v-if="vacationRecord.end_date" class="flex justify-between">
                        <span class="text-sm text-gray-600">Fecha de fin:</span>
                        <span class="text-sm font-medium">{{ formatDate(vacationRecord.end_date) }}</span>
                      </div>

                      <div v-if="vacationRecord.vacation_pay" class="flex justify-between">
                        <span class="text-sm text-gray-600">Pago vacacional:</span>
                        <span class="text-sm font-medium">S/ {{ vacationRecord.vacation_pay.toFixed(2) }}</span>
                      </div>

                      <div v-if="vacationRecord.additional_third" class="flex justify-between">
                        <span class="text-sm text-gray-600">Tercio adicional:</span>
                        <span class="text-sm font-medium">S/ {{ vacationRecord.additional_third.toFixed(2) }}</span>
                      </div>

                      <div v-if="vacationRecord.compensation_pay" class="flex justify-between">
                        <span class="text-sm text-gray-600">Compensación:</span>
                        <span class="text-sm font-medium">S/ {{ vacationRecord.compensation_pay.toFixed(2) }}</span>
                      </div>

                      <div v-if="vacationRecord.compensation_reason" class="flex justify-between">
                        <span class="text-sm text-gray-600">Motivo compensación:</span>
                        <span class="text-sm font-medium">{{ getCompensationReasonText(vacationRecord.compensation_reason) }}</span>
                      </div>
                    </div>
                  </div>
                </div>

                <!-- Notes -->
                <div v-if="vacationRecord.notes" class="mt-6">
                  <h4 class="text-sm font-medium text-gray-900 mb-2">Notas</h4>
                  <div class="bg-gray-50 rounded-lg p-3">
                    <p class="text-sm text-gray-700">{{ vacationRecord.notes }}</p>
                  </div>
                </div>

                <!-- Audit Info -->
                <div class="mt-6 pt-4 border-t border-gray-200">
                  <h4 class="text-sm font-medium text-gray-900 mb-3">Información de Auditoría</h4>
                  <div class="grid grid-cols-2 gap-4 text-xs text-gray-500">
                    <div>
                      <span class="font-medium">Creado:</span>
                      <span class="ml-2">{{ formatDateTime(vacationRecord.created_at) }}</span>
                    </div>
                    <div v-if="vacationRecord.updated_at">
                      <span class="font-medium">Actualizado:</span>
                      <span class="ml-2">{{ formatDateTime(vacationRecord.updated_at) }}</span>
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
  </TransitionRoot>
</template>

<script setup lang="ts">
import { Dialog, DialogPanel, DialogTitle, TransitionChild, TransitionRoot } from '@headlessui/vue'
import { Calendar } from 'lucide-vue-next'

interface Props {
  show: boolean
  vacationRecord: unknown
}

interface Emits {
  (e: 'close'): void
}

defineProps<Props>()
defineEmits<Emits>()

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

const getStatusBadgeColor = (status: string) => {
  switch (status) {
    case 'PENDING':
      return 'bg-yellow-100 text-yellow-800'
    case 'TAKEN':
      return 'bg-green-100 text-green-800'
    case 'COMPENSATED':
      return 'bg-blue-100 text-blue-800'
    default:
      return 'bg-gray-100 text-gray-800'
  }
}

const getStatusText = (status: string) => {
  switch (status) {
    case 'PENDING':
      return 'Pendiente'
    case 'TAKEN':
      return 'Tomadas'
    case 'COMPENSATED':
      return 'Compensadas'
    default:
      return 'Desconocido'
  }
}

const getCompensationReasonText = (reason: string) => {
  switch (reason) {
    case 'EXPIRY':
      return 'Vencimiento del período'
    case 'TERMINATION':
      return 'Cese del empleado'
    case 'EMPLOYEE_REQUEST':
      return 'Solicitud del empleado'
    case 'COMPANY_NEEDS':
      return 'Necesidades de la empresa'
    default:
      return reason
  }
}
</script>
