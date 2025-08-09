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
                  <div class="mx-auto flex h-12 w-12 items-center justify-center rounded-full bg-blue-100">
                    <Calendar class="h-6 w-6 text-blue-600" />
                  </div>
                  <div class="mt-3 text-center sm:mt-5">
                    <DialogTitle as="h3" class="text-base font-semibold leading-6 text-gray-900">
                      Tomar Vacaciones
                    </DialogTitle>
                    <div class="mt-2">
                      <p class="text-sm text-gray-500">
                        Registra el período de vacaciones tomadas por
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

                  <!-- Start Date -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">
                      Fecha de Inicio <span class="text-red-500">*</span>
                    </label>
                    <input
                      v-model="form.start_date"
                      type="date"
                      required
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                    />
                  </div>

                  <!-- End Date -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">
                      Fecha de Fin <span class="text-red-500">*</span>
                    </label>
                    <input
                      v-model="form.end_date"
                      type="date"
                      required
                      :min="form.start_date"
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                    />
                  </div>

                  <!-- Days Taken -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">
                      Días Tomados <span class="text-red-500">*</span>
                    </label>
                    <input
                      v-model.number="form.days_taken"
                      type="number"
                      min="1"
                      :max="vacationRecord.pending_days || vacationRecord.earned_days"
                      required
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                    />
                    <p class="mt-1 text-xs text-gray-500">
                      Días calendario de vacaciones (máximo: {{ vacationRecord.pending_days || vacationRecord.earned_days }})
                    </p>
                  </div>

                  <!-- Calculate Vacation Pay -->
                  <div class="bg-blue-50 rounded-lg p-4">
                    <div class="flex items-center justify-between">
                      <div>
                        <h4 class="text-sm font-medium text-blue-900">Cálculo de Pago Vacacional</h4>
                        <p class="text-xs text-blue-700 mt-1">
                          Se calculará automáticamente el pago vacacional + 1/3 adicional
                        </p>
                      </div>
                      <button
                        type="button"
                        @click="calculatePay"
                        :disabled="calculatingPay"
                        class="inline-flex items-center px-3 py-1 border border-transparent text-xs font-medium rounded text-blue-700 bg-blue-100 hover:bg-blue-200 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 disabled:opacity-50"
                      >
                        {{ calculatingPay ? 'Calculando...' : 'Calcular' }}
                      </button>
                    </div>
                    <div v-if="calculatedPay" class="mt-3 text-sm">
                      <div class="grid grid-cols-2 gap-2">
                        <div>
                          <span class="text-blue-700">Pago vacacional:</span>
                          <span class="ml-2 font-medium">S/ {{ calculatedPay.vacation_pay?.toFixed(2) }}</span>
                        </div>
                        <div>
                          <span class="text-blue-700">Tercio adicional:</span>
                          <span class="ml-2 font-medium">S/ {{ calculatedPay.additional_third?.toFixed(2) }}</span>
                        </div>
                        <div class="col-span-2 pt-2 border-t border-blue-200">
                          <span class="text-blue-900 font-medium">Total:</span>
                          <span class="ml-2 font-bold">S/ {{ calculatedPay.total_pay?.toFixed(2) }}</span>
                        </div>
                      </div>
                    </div>
                  </div>

                  <!-- Notes -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">Notas</label>
                    <textarea
                      v-model="form.notes"
                      rows="3"
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                      placeholder="Observaciones sobre las vacaciones tomadas..."
                    ></textarea>
                  </div>
                </div>

                <div class="mt-6 sm:mt-6 sm:grid sm:grid-flow-row-dense sm:grid-cols-2 sm:gap-3">
                  <button
                    type="submit"
                    :disabled="loading"
                    class="inline-flex w-full justify-center rounded-md bg-blue-600 px-3 py-2 text-sm font-semibold text-white shadow-sm hover:bg-blue-500 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-blue-600 disabled:opacity-50 sm:col-start-2"
                  >
                    {{ loading ? 'Procesando...' : 'Confirmar Vacaciones' }}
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
import { Calendar } from 'lucide-vue-next'
import { useBenefitsStore } from '@/stores/benefits'

interface Props {
  show: boolean
  vacationRecord: unknown
}

interface Emits {
  (e: 'close'): void
  (e: 'taken'): void
}

const props = defineProps<Props>()
const emit = defineEmits<Emits>()

const benefitsStore = useBenefitsStore()

// Form state
const form = ref({
  start_date: '',
  end_date: '',
  days_taken: null as number | null,
  notes: '',
})

const loading = ref(false)
const calculatingPay = ref(false)
const calculatedPay = ref(null)

// Methods
const resetForm = () => {
  form.value = {
    start_date: '',
    end_date: '',
    days_taken: null,
    notes: '',
  }
  calculatedPay.value = null
}

const calculatePay = async () => {
  if (!props.vacationRecord || !form.value.days_taken) return

  calculatingPay.value = true

  try {
    const result = await benefitsStore.calculateVacationPay(
      props.vacationRecord.employee_id,
      props.vacationRecord.vacation_year,
    )
    calculatedPay.value = result
  } catch (error) {
    console.error('Error calculating vacation pay:', error)
  } finally {
    calculatingPay.value = false
  }
}

const handleSubmit = async () => {
  if (
    !props.vacationRecord ||
    !form.value.start_date ||
    !form.value.end_date ||
    !form.value.days_taken
  ) {
    return
  }

  loading.value = true

  try {
    await benefitsStore.takeVacation(
      props.vacationRecord.id,
      form.value.start_date,
      form.value.end_date,
      form.value.days_taken,
    )

    // Update with calculated pay if available
    if (calculatedPay.value) {
      await benefitsStore.updateVacationRecord(props.vacationRecord.id, {
        vacation_pay: calculatedPay.value.vacation_pay,
        additional_third: calculatedPay.value.additional_third,
        notes: form.value.notes || null,
      })
    }

    emit('taken')
    resetForm()
  } catch (error) {
    console.error('Error taking vacation:', error)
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
</script>
