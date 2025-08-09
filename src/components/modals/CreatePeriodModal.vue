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
                    Crear Nuevo Período
                  </DialogTitle>
                  <div class="mt-2">
                    <p class="text-sm text-gray-500">
                      Crea un nuevo período de planilla para la empresa.
                    </p>
                  </div>

                  <form @submit.prevent="handleSubmit" class="mt-6 space-y-4">
                    <div class="grid grid-cols-2 gap-4">
                      <div>
                        <label class="block text-sm font-medium text-gray-700">Año</label>
                        <select
                          v-model="form.year"
                          required
                          class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
                        >
                          <option v-for="year in availableYears" :key="year" :value="year">
                            {{ year }}
                          </option>
                        </select>
                      </div>
                      <div>
                        <label class="block text-sm font-medium text-gray-700">Mes</label>
                        <select
                          v-model="form.month"
                          required
                          class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
                        >
                          <option v-for="(month, index) in months" :key="index + 1" :value="index + 1">
                            {{ month }}
                          </option>
                        </select>
                      </div>
                    </div>

                    <div>
                      <label class="block text-sm font-medium text-gray-700">Nombre del Período</label>
                      <input
                        v-model="form.period_name"
                        type="text"
                        required
                        class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
                        placeholder="Ej: Planilla Enero 2024"
                      />
                    </div>

                    <div class="grid grid-cols-2 gap-4">
                      <div>
                        <label class="block text-sm font-medium text-gray-700">Fecha Inicio</label>
                        <input
                          v-model="form.start_date"
                          type="date"
                          required
                          class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
                        />
                      </div>
                      <div>
                        <label class="block text-sm font-medium text-gray-700">Fecha Fin</label>
                        <input
                          v-model="form.end_date"
                          type="date"
                          required
                          class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
                        />
                      </div>
                    </div>

                    <div>
                      <label class="block text-sm font-medium text-gray-700">Fecha de Pago (Opcional)</label>
                      <input
                        v-model="form.payment_date"
                        type="date"
                        class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
                      />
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
                        :disabled="loading"
                        class="inline-flex justify-center rounded-md border border-transparent bg-indigo-600 px-4 py-2 text-sm font-medium text-white shadow-sm hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:ring-offset-2 disabled:opacity-50"
                      >
                        {{ loading ? 'Creando...' : 'Crear Período' }}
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
}

const props = defineProps<Props>()

// Emits
const emit = defineEmits<{
  close: []
  created: [period: any]
}>()

// Store
const payrollStore = usePayrollStore()
const { currentCompanyId } = useAuth()

// State
const loading = ref(false)
const form = ref({
  year: new Date().getFullYear(),
  month: new Date().getMonth() + 1,
  period_name: '',
  start_date: '',
  end_date: '',
  payment_date: ''
})

// Constants
const months = [
  'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
  'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
]

const availableYears = computed(() => {
  const currentYear = new Date().getFullYear()
  return [currentYear - 1, currentYear, currentYear + 1]
})

// Methods
async function handleSubmit() {
  if (!currentCompanyId.value) return

  loading.value = true
  try {
    const periodData = {
      company_id: currentCompanyId.value,
      year: form.value.year,
      month: form.value.month,
      period_name: form.value.period_name,
      start_date: form.value.start_date,
      end_date: form.value.end_date,
      payment_date: form.value.payment_date || undefined,
      is_closed: false
    }

    const newPeriod = await payrollStore.createPayrollPeriod(periodData)
    if (newPeriod) {
      emit('created', newPeriod)
      resetForm()
    }
  } finally {
    loading.value = false
  }
}

function resetForm() {
  form.value = {
    year: new Date().getFullYear(),
    month: new Date().getMonth() + 1,
    period_name: '',
    start_date: '',
    end_date: '',
    payment_date: ''
  }
}

// Auto-generate period name when year/month changes
watch([() => form.value.year, () => form.value.month], ([year, month]) => {
  if (year && month) {
    form.value.period_name = `Planilla ${months[month - 1]} ${year}`

    // Auto-generate dates
    const startDate = new Date(year, month - 1, 1)
    const endDate = new Date(year, month, 0) // Last day of month

    form.value.start_date = startDate.toISOString().split('T')[0]
    form.value.end_date = endDate.toISOString().split('T')[0]
  }
})

// Reset form when modal closes
watch(() => props.show, (show) => {
  if (!show) {
    resetForm()
  }
})
</script>
