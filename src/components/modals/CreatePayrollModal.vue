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
            <DialogPanel class="relative transform overflow-hidden rounded-lg bg-white px-4 pb-4 pt-5 text-left shadow-xl transition-all sm:my-8 sm:w-full sm:max-w-lg sm:p-6">
              <div class="absolute right-0 top-0 pr-4 pt-4">
                <button
                  type="button"
                  class="rounded-md bg-white text-gray-400 hover:text-gray-500"
                  @click="$emit('close')"
                >
                  <X class="h-6 w-6" />
                </button>
              </div>

              <div class="sm:flex sm:items-start">
                <div class="w-full">
                  <DialogTitle as="h3" class="text-lg font-semibold leading-6 text-gray-900">
                    Crear Nueva Planilla
                  </DialogTitle>
                  <div class="mt-2">
                    <p class="text-sm text-gray-500">
                      Crea una nueva planilla para el período seleccionado.
                    </p>
                  </div>

                  <form @submit.prevent="handleSubmit" class="mt-6 space-y-4">
                    <div>
                      <label class="block text-sm font-medium text-gray-700">Número de Planilla</label>
                      <input
                        v-model="form.payroll_number"
                        type="text"
                        required
                        class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
                        placeholder="Ej: PLN-2024-01-001"
                      />
                    </div>

                    <div>
                      <label class="block text-sm font-medium text-gray-700">Descripción</label>
                      <textarea
                        v-model="form.description"
                        rows="3"
                        class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
                        placeholder="Descripción opcional de la planilla..."
                      />
                    </div>

                    <div class="bg-blue-50 rounded-lg p-4">
                      <h4 class="text-sm font-medium text-blue-800 mb-2">Información del Período</h4>
                      <div v-if="selectedPeriod" class="text-sm text-blue-700">
                        <p><strong>Período:</strong> {{ selectedPeriod.period_name }}</p>
                        <p><strong>Fechas:</strong> {{ formatDate(selectedPeriod.start_date) }} - {{ formatDate(selectedPeriod.end_date) }}</p>
                      </div>
                      <div v-else class="text-sm text-red-600">
                        No hay período seleccionado
                      </div>
                    </div>

                    <div class="mt-6 flex justify-end space-x-3">
                      <button
                        type="button"
                        @click="$emit('close')"
                        class="inline-flex justify-center rounded-md border border-gray-300 bg-white px-4 py-2 text-sm font-medium text-gray-700 shadow-sm hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:ring-offset-2"
                      >
                        Cancelar
                      </button>
                      <button
                        type="submit"
                        :disabled="loading || !periodId"
                        class="inline-flex justify-center rounded-md border border-transparent bg-indigo-600 px-4 py-2 text-sm font-medium text-white shadow-sm hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:ring-offset-2 disabled:opacity-50"
                      >
                        {{ loading ? 'Creando...' : 'Crear Planilla' }}
                      </button>
                    </div>
                  </form>
                </div>
              </div>
            </DialogPanel>
          </TransitionChild>
        </div>
      </div>
    </Dialog>
  </TransitionRoot>
</template>

<script setup lang="ts">
import { ref, computed, watch } from 'vue'
import { usePayrollStore } from '@/stores/payroll'
import { useAuth } from '@/composables/useAuth'
import { Dialog, DialogPanel, DialogTitle, TransitionChild, TransitionRoot } from '@headlessui/vue'
import { X } from 'lucide-vue-next'

// Props
interface Props {
  show: boolean
  periodId: string
}

const props = defineProps<Props>()

// Emits
const emit = defineEmits<{
  close: []
  created: [payroll: any]
}>()

// Store
const payrollStore = usePayrollStore()
const { currentCompanyId } = useAuth()

// State
const loading = ref(false)
const form = ref({
  payroll_number: '',
  description: ''
})

// Computed
const selectedPeriod = computed(() => {
  return payrollStore.payrollPeriods.find(period => period.id === props.periodId)
})

// Methods
function formatDate(dateString: string): string {
  return new Date(dateString).toLocaleDateString('es-PE', {
    year: 'numeric',
    month: 'short',
    day: 'numeric'
  })
}

async function handleSubmit() {
  if (!props.periodId || !currentCompanyId.value) return

  loading.value = true
  try {
    const payrollData = {
      company_id: currentCompanyId.value,
      payroll_period_id: props.periodId,
      payroll_number: form.value.payroll_number,
      description: form.value.description || null,
      status: 'DRAFT' as const,
      total_employees: 0,
      total_gross_amount: 0,
      total_net_amount: 0,
      total_deductions: 0,
      total_employer_contributions: 0
    }

    const newPayroll = await payrollStore.createPayroll(payrollData)
    if (newPayroll) {
      emit('created', newPayroll)
      resetForm()
    }
  } finally {
    loading.value = false
  }
}

function resetForm() {
  form.value = {
    payroll_number: '',
    description: ''
  }
}

function generatePayrollNumber() {
  if (selectedPeriod.value) {
    const year = selectedPeriod.value.year
    const month = selectedPeriod.value.month.toString().padStart(2, '0')
    const timestamp = Date.now().toString().slice(-3)
    form.value.payroll_number = `PLN-${year}-${month}-${timestamp}`
  }
}

// Auto-generate payroll number when period changes
watch(() => props.periodId, (newPeriodId) => {
  if (newPeriodId && selectedPeriod.value) {
    generatePayrollNumber()
    form.value.description = `Planilla ${selectedPeriod.value.period_name}`
  }
}, { immediate: true })

// Reset form when modal closes
watch(() => props.show, (show) => {
  if (!show) {
    resetForm()
  } else if (props.periodId) {
    generatePayrollNumber()
  }
})
</script>
