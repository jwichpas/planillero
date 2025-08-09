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
                  <div class="mx-auto flex h-12 w-12 items-center justify-center rounded-full bg-green-100">
                    <Calculator class="h-6 w-6 text-green-600" />
                  </div>
                  <div class="mt-3 text-center sm:mt-5">
                    <DialogTitle as="h3" class="text-base font-semibold leading-6 text-gray-900">
                      Calcular Balance Vacacional
                    </DialogTitle>
                    <div class="mt-2">
                      <p class="text-sm text-gray-500">
                        Calcula automáticamente el balance vacacional para un empleado y año específico
                      </p>
                    </div>
                  </div>
                </div>

                <div class="mt-6 space-y-4">
                  <!-- Employee Selection -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">
                      Empleado <span class="text-red-500">*</span>
                    </label>
                    <select
                      v-model="form.employee_id"
                      required
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                    >
                      <option value="">Seleccionar empleado...</option>
                      <option v-for="employee in employees" :key="employee.id" :value="employee.id">
                        {{ employee.full_name }} - {{ employee.document_number }}
                      </option>
                    </select>
                  </div>

                  <!-- Vacation Year -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">
                      Año Vacacional <span class="text-red-500">*</span>
                    </label>
                    <select
                      v-model="form.vacation_year"
                      required
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                    >
                      <option value="">Seleccionar año...</option>
                      <option v-for="year in availableYears" :key="year" :value="year">
                        {{ year }}
                      </option>
                    </select>
                  </div>

                  <!-- Employee Info (if selected) -->
                  <div v-if="selectedEmployee" class="bg-blue-50 rounded-lg p-4">
                    <h4 class="text-sm font-medium text-blue-900 mb-2">Información del Empleado</h4>
                    <div class="grid grid-cols-2 gap-3 text-sm">
                      <div>
                        <span class="text-blue-700">Fecha de ingreso:</span>
                        <span class="ml-2 font-medium">{{ formatDate(selectedEmployee.hire_date) }}</span>
                      </div>
                      <div>
                        <span class="text-blue-700">Salario básico:</span>
                        <span class="ml-2 font-medium">S/ {{ selectedEmployee.basic_salary?.toFixed(2) }}</span>
                      </div>
                      <div>
                        <span class="text-blue-700">Régimen laboral:</span>
                        <span class="ml-2 font-medium">{{ getRegimeName(selectedEmployee.labor_regime_id) }}</span>
                      </div>
                      <div>
                        <span class="text-blue-700">Días de vacaciones:</span>
                        <span class="ml-2 font-medium">{{ getVacationDays(selectedEmployee.labor_regime_id) }} días</span>
                      </div>
                    </div>
                  </div>

                  <!-- Calculation Info -->
                  <div class="bg-gray-50 rounded-lg p-4">
                    <h4 class="text-sm font-medium text-gray-900 mb-2">¿Qué se calculará?</h4>
                    <ul class="text-sm text-gray-600 space-y-1">
                      <li>• Período vacacional basado en la fecha de ingreso</li>
                      <li>• Días ganados según el régimen laboral</li>
                      <li>• Tarifa diaria de vacaciones</li>
                      <li>• Valor monetario del balance</li>
                      <li>• Compensación por días no gozados</li>
                    </ul>
                  </div>
                </div>

                <div class="mt-6 sm:mt-6 sm:grid sm:grid-flow-row-dense sm:grid-cols-2 sm:gap-3">
                  <button
                    type="submit"
                    :disabled="loading"
                    class="inline-flex w-full justify-center rounded-md bg-indigo-600 px-3 py-2 text-sm font-semibold text-white shadow-sm hover:bg-indigo-500 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-indigo-600 disabled:opacity-50 sm:col-start-2"
                  >
                    {{ loading ? 'Calculando...' : 'Calcular Balance' }}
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
import { ref, computed, watch } from 'vue'
import { Dialog, DialogPanel, DialogTitle, TransitionChild, TransitionRoot } from '@headlessui/vue'
import { Calculator } from 'lucide-vue-next'
import { useBenefitsStore } from '@/stores/benefits'

interface Props {
  show: boolean
  employees: any[]
}

interface Emits {
  (e: 'close'): void
  (e: 'created'): void
}

const props = defineProps<Props>()
const emit = defineEmits<Emits>()

const benefitsStore = useBenefitsStore()

// Form state
const form = ref({
  employee_id: '',
  vacation_year: null as number | null,
})

const loading = ref(false)

// Computed
const availableYears = computed(() => {
  const currentYear = new Date().getFullYear()
  const years = []
  for (let i = currentYear - 2; i <= currentYear + 1; i++) {
    years.push(i)
  }
  return years
})

const selectedEmployee = computed(() => {
  if (!form.value.employee_id) return null
  return props.employees.find(emp => emp.id === form.value.employee_id)
})

// Methods
const resetForm = () => {
  form.value = {
    employee_id: '',
    vacation_year: null,
  }
}

const formatDate = (dateString: string | null) => {
  if (!dateString) return '-'
  return new Date(dateString).toLocaleDateString('es-PE', {
    year: 'numeric',
    month: 'long',
    day: 'numeric',
  })
}

const getRegimeName = (regimeId: string) => {
  // This would ideally come from a labor regimes store
  // For now, return a placeholder
  return 'Régimen General'
}

const getVacationDays = (regimeId: string) => {
  // This would ideally come from a labor regimes store
  // For now, return default values
  return 30 // Default for general regime
}

const handleSubmit = async () => {
  if (!form.value.employee_id || !form.value.vacation_year) {
    return
  }

  loading.value = true

  try {
    // Calculate vacation balance for the employee and year
    await benefitsStore.calculateVacationBalance(form.value.employee_id, form.value.vacation_year)

    emit('created')
    resetForm()
  } catch (error) {
    console.error('Error calculating vacation balance:', error)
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
