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
                    <Plane class="h-6 w-6 text-blue-600" />
                  </div>
                  <div class="mt-3 text-center sm:mt-5">
                    <DialogTitle as="h3" class="text-base font-semibold leading-6 text-gray-900">
                      Tomar Vacaciones
                    </DialogTitle>
                    <div class="mt-2">
                      <p class="text-sm text-gray-500">
                        Registra el período de vacaciones tomadas por
                        <strong>{{ vacationBalance?.employees?.full_name }}</strong>
                      </p>
                    </div>
                  </div>
                </div>

                <div v-if="vacationBalance" class="mt-6 space-y-4">
                  <!-- Balance Info -->
                  <div class="bg-gray-50 rounded-lg p-4">
                    <div class="grid grid-cols-2 gap-4 text-sm">
                      <div>
                        <span class="font-medium text-gray-700">Año:</span>
                        <span class="ml-2">{{ vacationBalance.vacation_year }}</span>
                      </div>
                      <div>
                        <span class="font-medium text-gray-700">Días disponibles:</span>
                        <span class="ml-2">{{ vacationBalance.remaining_days }}</span>
                      </div>
                      <div>
                        <span class="font-medium text-gray-700">Tarifa diaria:</span>
                        <span class="ml-2">S/ {{ vacationBalance.daily_vacation_rate?.toFixed(2) }}</span>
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
                      v-model.number="form.days_used"
                      type="number"
                      min="1"
                      :max="vacationBalance.remaining_days"
                      required
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                    />
                    <p class="mt-1 text-xs text-gray-500">
                      Días calendario de vacaciones (máximo: {{ vacationBalance.remaining_days }})
                    </p>
                  </div>

                  <!-- Calculate Payment -->
                  <div class="bg-blue-50 rounded-lg p-4">
                    <div class="flex items-center justify-between">
                      <div>
                        <h4 class="text-sm font-medium text-blue-900">Cálculo de Pago</h4>
                        <p class="text-xs text-blue-700 mt-1">
                          Pago vacacional + 1/3 adicional
                        </p>
                      </div>
                      <button
                        type="button"
                        @click="calculatePayment"
                        :disabled="!form.days_used"
                        class="inline-flex items-center px-3 py-1 border border-transparent text-xs font-medium rounded text-blue-700 bg-blue-100 hover:bg-blue-200 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 disabled:opacity-50"
                      >
                        Calcular
                      </button>
                    </div>
                    <div v-if="calculatedPayment" class="mt-3 text-sm">
                      <div class="grid grid-cols-2 gap-2">
                        <div>
                          <span class="text-blue-700">Pago base:</span>
                          <span class="ml-2 font-medium">S/ {{ calculatedPayment.base_pay?.toFixed(2) }}</span>
                        </div>
                        <div>
                          <span class="text-blue-700">Tercio adicional:</span>
                          <span class="ml-2 font-medium">S/ {{ calculatedPayment.additional_third?.toFixed(2) }}</span>
                        </div>
                        <div class="col-span-2 pt-2 border-t border-blue-200">
                          <span class="text-blue-900 font-medium">Total:</span>
                          <span class="ml-2 font-bold">S/ {{ calculatedPayment.total_amount?.toFixed(2) }}</span>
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
                    :disabled="loading || !calculatedPayment"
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
import { Plane } from 'lucide-vue-next'
import { useBenefitsStore } from '@/stores/benefits'

interface Props {
  show: boolean
  vacationBalance: any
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
  days_used: null as number | null,
  notes: '',
})

const loading = ref(false)
const calculatedPayment = ref(null)

// Methods
const resetForm = () => {
  form.value = {
    start_date: '',
    end_date: '',
    days_used: null,
    notes: '',
  }
  calculatedPayment.value = null
}

const calculatePayment = () => {
  if (!props.vacationBalance || !form.value.days_used) return

  const dailyRate = props.vacationBalance.daily_vacation_rate
  const basePay = dailyRate * form.value.days_used
  const additionalThird = basePay / 3 // 1/3 additional
  const totalAmount = basePay + additionalThird

  calculatedPayment.value = {
    base_pay: basePay,
    additional_third: additionalThird,
    total_amount: totalAmount,
  }
}

const handleSubmit = async () => {
  if (
    !props.vacationBalance ||
    !form.value.start_date ||
    !form.value.end_date ||
    !form.value.days_used ||
    !calculatedPayment.value
  ) {
    return
  }

  loading.value = true

  try {
    await benefitsStore.createVacationUsage({
      vacation_balance_id: props.vacationBalance.id,
      employee_id: props.vacationBalance.employee_id,
      start_date: form.value.start_date,
      end_date: form.value.end_date,
      days_used: form.value.days_used,
      usage_type: 'VACATION',
      daily_rate: props.vacationBalance.daily_vacation_rate,
      total_amount: calculatedPayment.value.total_amount,
      status: 'CALCULATED',
      notes: form.value.notes || null,
    })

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

// Watch for days change to recalculate
watch(
  () => form.value.days_used,
  () => {
    calculatedPayment.value = null
  },
)
</script>
