<template>
  <div class="fixed inset-0 bg-gray-600 bg-opacity-50 overflow-y-auto h-full w-full z-50">
    <div class="relative top-20 mx-auto p-5 border w-11/12 md:w-3/4 lg:w-1/2 shadow-lg rounded-md bg-white">
      <!-- Header -->
      <div class="flex items-center justify-between pb-4 border-b border-gray-200">
        <h3 class="text-lg font-medium text-gray-900">Nuevo Cálculo de CTS</h3>
        <button
          @click="$emit('close')"
          class="text-gray-400 hover:text-gray-600"
        >
          <X class="h-6 w-6" />
        </button>
      </div>

      <!-- Form -->
      <form @submit.prevent="handleSubmit" class="mt-6 space-y-6">
        <!-- Employee Selection -->
        <div class="grid grid-cols-1 md:grid-cols-2 gap-6">
          <div>
            <label class="block text-sm font-medium text-gray-700">
              Empleado <span class="text-red-500">*</span>
            </label>
            <select
              v-model="form.employeeId"
              required
              class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
            >
              <option value="">Seleccionar empleado...</option>
              <option v-for="employee in employees" :key="employee.id" :value="employee.id">
                {{ employee.full_name || 'Sin nombre' }} - {{ employee.document_number || 'Sin documento' }}
              </option>
            </select>
            <p v-if="selectedEmployee" class="mt-1 text-xs text-gray-500">
              Régimen: {{ selectedEmployee.labor_regimes?.name }} |
              Salario: S/ {{ formatCurrency(selectedEmployee.basic_salary || 0) }}
            </p>
          </div>

          <div>
            <label class="block text-sm font-medium text-gray-700">
              Año <span class="text-red-500">*</span>
            </label>
            <select
              v-model="form.year"
              required
              class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
            >
              <option value="">Seleccionar año...</option>
              <option v-for="year in availableYears" :key="year" :value="year">
                {{ year }}
              </option>
            </select>
          </div>
        </div>

        <!-- Period Selection -->
        <div>
          <label class="block text-sm font-medium text-gray-700">
            Período <span class="text-red-500">*</span>
          </label>
          <div class="mt-2 space-y-2">
            <label class="inline-flex items-center">
              <input
                v-model="form.period"
                type="radio"
                value="MAY"
                class="form-radio h-4 w-4 text-indigo-600"
              />
              <span class="ml-2 text-sm text-gray-700">
                Mayo {{ form.year }} (Nov {{ (form.year || 0) - 1 }} - Abr {{ form.year }})
              </span>
            </label>
            <label class="inline-flex items-center">
              <input
                v-model="form.period"
                type="radio"
                value="NOVEMBER"
                class="form-radio h-4 w-4 text-indigo-600"
              />
              <span class="ml-2 text-sm text-gray-700">
                Noviembre {{ form.year }} (May {{ form.year }} - Oct {{ form.year }})
              </span>
            </label>
          </div>
        </div>

        <!-- Calculation Type -->
        <div>
          <label class="block text-sm font-medium text-gray-700">
            Tipo de Cálculo
          </label>
          <div class="mt-2 space-y-2">
            <label class="inline-flex items-center">
              <input
                v-model="form.calculationType"
                type="radio"
                value="REGULAR"
                class="form-radio h-4 w-4 text-indigo-600"
              />
              <span class="ml-2 text-sm text-gray-700">
                Regular (período completo)
              </span>
            </label>
            <label class="inline-flex items-center">
              <input
                v-model="form.calculationType"
                type="radio"
                value="TRUNCATED"
                class="form-radio h-4 w-4 text-indigo-600"
              />
              <span class="ml-2 text-sm text-gray-700">
                Trunca (por cese o ingreso en el período)
              </span>
            </label>
          </div>
        </div>

        <!-- Preview Information -->
        <div v-if="selectedEmployee && form.year && form.period" class="bg-blue-50 border border-blue-200 rounded-md p-4">
          <h4 class="text-sm font-medium text-blue-900 mb-2">Vista Previa del Cálculo</h4>
          <div class="grid grid-cols-2 gap-4 text-sm">
            <div>
              <span class="text-blue-700">Empleado:</span>
              <span class="ml-2 font-medium">{{ selectedEmployee.full_name }}</span>
            </div>
            <div>
              <span class="text-blue-700">Régimen:</span>
              <span class="ml-2 font-medium">{{ selectedEmployee.labor_regimes?.name }}</span>
            </div>
            <div>
              <span class="text-blue-700">Salario Básico:</span>
              <span class="ml-2 font-medium">S/ {{ formatCurrency(selectedEmployee.basic_salary || 0) }}</span>
            </div>
            <div>
              <span class="text-blue-700">Tasa CTS:</span>
              <span class="ml-2 font-medium">{{ getCTSRate() }}%</span>
            </div>
            <div>
              <span class="text-blue-700">Período:</span>
              <span class="ml-2 font-medium">{{ formatPeriodDates() }}</span>
            </div>
            <div>
              <span class="text-blue-700">Fecha Depósito:</span>
              <span class="ml-2 font-medium">{{ formatDepositDate() }}</span>
            </div>
          </div>
        </div>

        <!-- Validation Messages -->
        <div v-if="validationErrors.length > 0" class="bg-red-50 border border-red-200 rounded-md p-4">
          <div class="flex">
            <AlertCircle class="h-5 w-5 text-red-400" />
            <div class="ml-3">
              <h3 class="text-sm font-medium text-red-800">Errores de Validación</h3>
              <ul class="mt-1 text-sm text-red-700 list-disc list-inside">
                <li v-for="error in validationErrors" :key="error">{{ error }}</li>
              </ul>
            </div>
          </div>
        </div>

        <!-- Actions -->
        <div class="flex justify-end space-x-3 pt-6 border-t border-gray-200">
          <button
            type="button"
            @click="$emit('close')"
            class="px-4 py-2 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
          >
            Cancelar
          </button>
          <button
            type="submit"
            :disabled="loading || !isFormValid"
            class="px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500 disabled:opacity-50 disabled:cursor-not-allowed"
          >
            <div v-if="loading" class="flex items-center">
              <div class="animate-spin rounded-full h-4 w-4 border-b-2 border-white mr-2"></div>
              Calculando...
            </div>
            <span v-else>Calcular CTS</span>
          </button>
        </div>
      </form>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, watch } from 'vue'
import { useBenefitsStore } from '@/stores/benefits'
import { X, AlertCircle } from 'lucide-vue-next'

interface Props {
  employees: unknown[]
}

const props = defineProps<Props>()
const emit = defineEmits<{
  close: []
  calculated: []
}>()

const benefitsStore = useBenefitsStore()

// Form state
const form = ref({
  employeeId: '',
  year: null as number | null,
  period: '' as '' | 'MAY' | 'NOVEMBER',
  calculationType: 'REGULAR' as 'REGULAR' | 'TRUNCATED'
})

const loading = ref(false)
const validationErrors = ref<string[]>([])

// Computed properties
const selectedEmployee = computed(() => {
  return props.employees.find(emp => emp.id === form.value.employeeId)
})

const availableYears = computed(() => {
  const currentYear = new Date().getFullYear()
  const years = []
  for (let year = currentYear - 2; year <= currentYear + 1; year++) {
    years.push(year)
  }
  return years
})

const isFormValid = computed(() => {
  return form.value.employeeId &&
         form.value.year &&
         form.value.period &&
         validationErrors.value.length === 0
})

// Methods
const validateForm = () => {
  validationErrors.value = []

  if (!form.value.employeeId) {
    validationErrors.value.push('Debe seleccionar un empleado')
  }

  if (!form.value.year) {
    validationErrors.value.push('Debe seleccionar un año')
  }

  if (!form.value.period) {
    validationErrors.value.push('Debe seleccionar un período')
  }

  // Check if calculation already exists
  if (form.value.employeeId && form.value.year && form.value.period) {
    const existingCalculation = benefitsStore.getCTSCalculationByPeriod(
      form.value.employeeId,
      form.value.year,
      form.value.period
    )

    if (existingCalculation) {
      validationErrors.value.push('Ya existe un cálculo para este empleado en el período seleccionado')
    }
  }

  // Validate employee hire date vs period
  if (selectedEmployee.value && form.value.year && form.value.period) {
    const hireDate = new Date(selectedEmployee.value.hire_date)
    const periodEndDate = getPeriodEndDate()

    if (hireDate > periodEndDate) {
      validationErrors.value.push('El empleado fue contratado después del período seleccionado')
    }
  }
}

const getPeriodEndDate = () => {
  if (!form.value.year || !form.value.period) return new Date()

  if (form.value.period === 'MAY') {
    return new Date(form.value.year, 3, 30) // April 30
  } else {
    return new Date(form.value.year, 9, 31) // October 31
  }
}

const getCTSRate = () => {
  if (!selectedEmployee.value?.labor_regimes?.cts_months) return '100'
  return (selectedEmployee.value.labor_regimes.cts_months * 100).toFixed(0)
}

const formatPeriodDates = () => {
  if (!form.value.year || !form.value.period) return ''

  if (form.value.period === 'MAY') {
    return `Nov ${form.value.year - 1} - Abr ${form.value.year}`
  } else {
    return `May ${form.value.year} - Oct ${form.value.year}`
  }
}

const formatDepositDate = () => {
  if (!form.value.year || !form.value.period) return ''

  if (form.value.period === 'MAY') {
    return `15 May ${form.value.year}`
  } else {
    return `15 Nov ${form.value.year}`
  }
}

const formatCurrency = (amount: number) => {
  return new Intl.NumberFormat('es-PE', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2
  }).format(amount)
}

const handleSubmit = async () => {
  validateForm()

  if (!isFormValid.value) return

  loading.value = true

  try {
    await benefitsStore.calculateCTS(
      form.value.employeeId,
      form.value.year!,
      form.value.period as 'MAY' | 'NOVEMBER'
    )

    emit('calculated')
  } catch (error) {
    console.error('Error calculating CTS:', error)
    validationErrors.value = ['Error al calcular CTS. Por favor, intente nuevamente.']
  } finally {
    loading.value = false
  }
}

// Watchers
watch([() => form.value.employeeId, () => form.value.year, () => form.value.period], () => {
  if (form.value.employeeId && form.value.year && form.value.period) {
    validateForm()
  }
})
</script>
