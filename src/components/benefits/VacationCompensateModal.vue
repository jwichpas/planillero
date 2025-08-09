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
              class="relative transform overflow-hidden rounded-lg bg-white px-4 pb-4 pt-5 text-left shadow-xl transition-all sm:my-8 sm:w-full sm:max-w-lg sm:p-6"
            >
              <form @submit.prevent="handleSubmit">
                <div>
                  <div class="mx-auto flex h-12 w-12 items-center justify-center rounded-full bg-yellow-100">
                    <DollarSign class="h-6 w-6 text-yellow-600" />
                  </div>
                  <div class="mt-3 text-center sm:mt-5">
                    <DialogTitle as="h3" class="text-base font-semibold leading-6 text-gray-900">
                      Compensar Vacaciones
                    </DialogTitle>
                    <div class="mt-2">
                      <p class="text-sm text-gray-500">
                        Procesa la compensación económica por vacaciones no gozadas de
                        <strong>{{ vacationRecord?.employees?.full_name }}</strong>
                      </p>
                    </div>
                  </div>
                </div>

                <div v-if="vacationRecord" class="mt-6 space-y-4">
                  <!-- Vacation Info -->
                  <div class="bg-gray-50 rounded-lg p-4">
                    <div class="grid grid-cols-2 gap-4 text-sm">
                      <div>
                        <span class="font-medium text-gray-700">Año:</span>
                        <span class="ml-2">{{ vacationRecord.vacation_year }}</span>
                      </div>
                      <div>
                        <span class="font-medium text-gray-700">Días disponibles:</span>
                        <span class="ml-2">{{ vacationRecord.pending_days || vacationRecord.earned_days }}</span>
                      </div>
                    </div>
                  </div>

                  <!-- Warning Notice -->
                  <div class="bg-yellow-50 border border-yellow-200 rounded-lg p-4">
                    <div class="flex">
                      <AlertTriangle class="h-5 w-5 text-yellow-400 flex-shrink-0" />
                      <div class="ml-3">
                        <h3 class="text-sm font-medium text-yellow-800">Importante</h3>
                        <div class="mt-2 text-sm text-yellow-700">
                          <p>
                            La compensación vacacional equivale a <strong>triple remuneración</strong> por los días no gozados.
                            Esta acción es irreversible.
                          </p>
                        </div>
                      </div>
                    </div>
                  </div>

                  <!-- Days to Compensate -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">
                      Días a Compensar <span class="text-red-500">*</span>
                    </label>
                    <input
                      v-model.number="form.days_to_compensate"
                      type="number"
                      min="1"
                      :max="vacationRecord.pending_days || vacationRecord.earned_days"
                      required
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                    />
                    <p class="mt-1 text-xs text-gray-500">
                      Días calendario a compensar (máximo: {{ vacationRecord.pending_days || vacationRecord.earned_days }})
                    </p>
                  </div>

                  <!-- Calculate Compensation -->
                  <div class="bg-yellow-50 rounded-lg p-4">
                    <div class="flex items-center justify-between">
                      <div>
                        <h4 class="text-sm font-medium text-yellow-900">Cálculo de Compensación</h4>
                        <p class="text-xs text-yellow-700 mt-1">
                          Triple remuneración por días no gozados
                        </p>
                      </div>
                      <button
                        type="button"
                        @click="calculateCompensation"
                        :disabled="calculatingCompensation || !form.days_to_compensate"
                        class="inline-flex items-center px-3 py-1 border border-transparent text-xs font-medium rounded text-yellow-700 bg-yellow-100 hover:bg-yellow-200 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-yellow-500 disabled:opacity-50"
                      >
                        {{ calculatingCompensation ? 'Calculando...' : 'Calcular' }}
                      </button>
                    </div>
                    <div v-if="calculatedCompensation" class="mt-3 text-sm">
                      <div class="grid grid-cols-1 gap-2">
                        <div>
                          <span class="text-yellow-700">Remuneración diaria:</span>
                          <span class="ml-2 font-medium">S/ {{ calculatedCompensation.daily_wage?.toFixed(2) }}</span>
                        </div>
                        <div>
                          <span class="text-yellow-700">Días a compensar:</span>
                          <span class="ml-2 font-medium">{{ form.days_to_compensate }}</span>
                        </div>
                        <div>
                          <span class="text-yellow-700">Compensación (triple):</span>
                          <span class="ml-2 font-medium">S/ {{ calculatedCompensation.compensation_amount?.toFixed(2) }}</span>
                        </div>
                        <div class="pt-2 border-t border-yellow-200">
                          <span class="text-yellow-900 font-medium">Total a pagar:</span>
                          <span class="ml-2 font-bold text-lg">S/ {{ calculatedCompensation.total_compensation?.toFixed(2) }}</span>
                        </div>
                      </div>
                    </div>
                  </div>

                  <!-- Reason -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">
                      Motivo de Compensación <span class="text-red-500">*</span>
                    </label>
                    <select
                      v-model="form.compensation_reason"
                      required
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                    >
                      <option value="">Seleccionar motivo...</option>
                      <option value="EXPIRY">Vencimiento del período</option>
                      <option value="TERMINATION">Cese del empleado</option>
                      <option value="EMPLOYEE_REQUEST">Solicitud del empleado</option>
                      <option value="COMPANY_NEEDS">Necesidades de la empresa</option>
                    </select>
                  </div>

                  <!-- Notes -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">Notas</label>
                    <textarea
                      v-model="form.notes"
                      rows="3"
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                      placeholder="Observaciones sobre la compensación..."
                    ></textarea>
                  </div>
                </div>

                <div class="mt-6 sm:mt-6 sm:grid sm:grid-flow-row-dense sm:grid-cols-2 sm:gap-3">
                  <button
                    type="submit"
                    :disabled="loading || !calculatedCompensation"
                    class="inline-flex w-full justify-center rounded-md bg-yellow-600 px-3 py-2 text-sm font-semibold text-white shadow-sm hover:bg-yellow-500 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-yellow-600 disabled:opacity-50 sm:col-start-2"
                  >
                    {{ loading ? 'Procesando...' : 'Confirmar Compensación' }}
                  </button>
                  <button
                    type="button"
                    @click="$emit('close')"
                    class="mt-3 inline-flex w-full justify-center rounded-md bg-white px-3 py-2 text-sm font-semibold text-gray-900 shadow-sm ring-1 ring-inset ring-gray-300 hover:bg-gray-50 sm:col-start-1 sm:mt-0"
                  >
                    Cancelar
                  </button>
                </div>
              </form>
            </DialogPanel>
          </TransitionChild>
        </div>
      </div>
    </Dialog>
  </TransitionRoot>
</template>

<script setup lang="ts">
import { ref, watch } from 'vue'
import { Dialog, DialogPanel, DialogTitle, TransitionChild, TransitionRoot } from '@headlessui/vue'
import { DollarSign, AlertTriangle } from 'lucide-vue-next'
import { useBenefitsStore } from '@/stores/benefits'

interface Props {
  show: boolean
  vacationRecord: unknown
}

interface Emits {
  (e: 'close'): void
  (e: 'compensated'): void
}

const props = defineProps<Props>()
const emit = defineEmits<Emits>()

const benefitsStore = useBenefitsStore()

// Form state
const form = ref({
  days_to_compensate: null as number | null,
  compensation_reason: '',
  notes: '',
})

const loading = ref(false)
const calculatingCompensation = ref(false)
const calculatedCompensation = ref(null)

// Methods
const resetForm = () => {
  form.value = {
    days_to_compensate: null,
    compensation_reason: '',
    notes: '',
  }
  calculatedCompensation.value = null
}

const calculateCompensation = async () => {
  if (!props.vacationRecord || !form.value.days_to_compensate) return

  calculatingCompensation.value = true

  try {
    const result = await benefitsStore.calculateVacationCompensation(
      props.vacationRecord.employee_id,
      props.vacationRecord.vacation_year,
    )

    // Calculate based on days to compensate
    if (result) {
      calculatedCompensation.value = {
        ...result,
        compensation_amount: result.daily_wage * form.value.days_to_compensate * 3, // Triple pay
        total_compensation: result.daily_wage * form.value.days_to_compensate * 3,
      }
    }
  } catch (error) {
    console.error('Error calculating vacation compensation:', error)
  } finally {
    calculatingCompensation.value = false
  }
}

const handleSubmit = async () => {
  if (
    !props.vacationRecord ||
    !form.value.days_to_compensate ||
    !form.value.compensation_reason ||
    !calculatedCompensation.value
  ) {
    return
  }

  loading.value = true

  try {
    await benefitsStore.compensateVacation(
      props.vacationRecord.id,
      calculatedCompensation.value.total_compensation,
    )

    // Update with additional details
    await benefitsStore.updateVacationRecord(props.vacationRecord.id, {
      compensation_reason: form.value.compensation_reason,
      compensated_days: form.value.days_to_compensate,
      notes: form.value.notes || null,
    })

    emit('compensated')
    resetForm()
  } catch (error) {
    console.error('Error compensating vacation:', error)
  } finally {
    loading.value = false
  }
}

// Watch for modal close to reset form
watch(
  () => props.show,
  (newValue) => {
    if (!newValue) {
      resetForm()
    }
  },
)

// Watch for days change to recalculate
watch(
  () => form.value.days_to_compensate,
  () => {
    calculatedCompensation.value = null
  },
)
</script>
