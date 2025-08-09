<template>
  <div class="fixed inset-0 bg-gray-600 bg-opacity-50 overflow-y-auto h-full w-full z-50">
    <div class="relative top-20 mx-auto p-5 border w-11/12 md:w-3/4 lg:w-1/2 shadow-lg rounded-md bg-white">
      <!-- Header -->
      <div class="flex items-center justify-between pb-4 border-b border-gray-200">
        <h3 class="text-lg font-medium text-gray-900">Nuevo Cálculo de Gratificación</h3>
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
          <label class="block text-sm font-medium text-gray-700 mb-3">
            Período de Gratificación <span class="text-red-500">*</span>
          </label>
          <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div class="relative">
              <input
                id="july"
                v-model="form.period"
                type="radio"
                value="JULY"
                class="sr-only"
              />
              <label
                for="july"
                class="flex items-center justify-center p-4 border-2 rounded-lg cursor-pointer transition-colors"
                :class="form.period === 'JULY'
                  ? 'border-indigo-500 bg-indigo-50 text-indigo-700'
                  : 'border-gray-300 hover:border-gray-400'"
              >
                <div class="text-center">
                  <div class="font-medium">Julio - Fiestas Patrias</div>
                  <div class="text-sm text-gray-500">Enero - Junio</div>
                  <div class="text-xs text-gray-400 mt-1">Pago hasta 15 de Julio</div>
                </div>
              </label>
            </div>

            <div class="relative">
              <input
                id="december"
                v-model="form.period"
                type="radio"
                value="DECEMBER"
                class="sr-only"
              />
              <label
                for="december"
                class="flex items-center justify-center p-4 border-2 rounded-lg cursor-pointer transition-colors"
                :class="form.period === 'DECEMBER'
                  ? 'border-indigo-500 bg-indigo-50 text-indigo-700'
                  : 'border-gray-300 hover:border-gray-400'"
              >
                <div class="text-center">
                  <div class="font-medium">Diciembre - Navidad</div>
                  <div class="text-sm text-gray-500">Julio - Diciembre</div>
                  <div class="text-xs text-gray-400 mt-1">Pago hasta 15 de Diciembre</div>
                </div>
              </label>
            </div>
          </div>
        </div>

        <!-- Employee Info Preview -->
        <div v-if="selectedEmployee" class="bg-gray-50 rounded-lg p-4">
          <h4 class="text-sm font-medium text-gray-900 mb-3">Información del Empleado</h4>
          <div class="grid grid-cols-1 md:grid-cols-3 gap-4 text-sm">
            <div>
              <span class="text-gray-500">Salario Básico:</span>
              <div class="font-medium">S/ {{ formatCurrency(selectedEmployee.basic_salary || 0) }}</div>
            </div>
            <div>
              <span class="text-gray-500">Fecha de Ingreso:</span>
              <div class="font-medium">{{ formatDate(selectedEmployee.hire_date) }}</div>
            </div>
            <div>
              <span class="text-gray-500">Régimen Laboral:</span>
              <div class="font-medium">{{ selectedEmployee.labor_regimes?.name || 'N/A' }}</div>
            </div>
          </div>

          <!-- Calculation Type Info -->
          <div v-if="calculationType" class="mt-4 p-3 bg-blue-50 border border-blue-200 rounded-md">
            <div class="flex items-start">
              <Info class="h-5 w-5 text-blue-400 mt-0.5 mr-2" />
              <div class="text-sm">
                <div class="font-medium text-blue-800">{{ calculationType.title }}</div>
                <div class="text-blue-700 mt-1">{{ calculationType.description }}</div>
                <div class="text-blue-600 mt-1 text-xs">{{ calculationType.formula }}</div>
              </div>
            </div>
          </div>
        </div>

        <!-- Warning for existing calculation -->
        <div v-if="existingCalculation" class="bg-yellow-50 border border-yellow-200 rounded-md p-4">
          <div class="flex">
            <AlertTriangle class="h-5 w-5 text-yellow-400" />
            <div class="ml-3">
              <h3 class="text-sm font-medium text-yellow-800">
                Ya existe un cálculo para este período
              </h3>
              <p class="mt-1 text-sm text-yellow-700">
                Se actualizará el cálculo existente con los datos actuales del empleado.
              </p>
            </div>
          </div>
        </div>

        <!-- Action Buttons -->
        <div class="flex justify-end space-x-3 pt-6 border-t border-gray-200">
          <button
            type="button"
            @click="$emit('close')"
            class="px-4 py-2 border border-gray-300 rounded-md text-sm font-medium text-gray-700 hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
          >
            Cancelar
          </button>
          <button
            type="submit"
            :disabled="loading || !form.employeeId || !form.year || !form.period"
            class="px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500 disabled:opacity-50 disabled:cursor-not-allowed"
          >
            <span v-if="loading" class="flex items-center">
              <div class="animate-spin rounded-full h-4 w-4 border-b-2 border-white mr-2"></div>
              Calculando...
            </span>
            <span v-else>Calcular Gratificación</span>
          </button>
        </div>
      </form>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, watch } from 'vue'
import { useBenefitsStore } from '@/stores/benefits'
import { X, Info, AlertTriangle } from 'lucide-vue-next'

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
  year: new Date().getFullYear(),
  period: '' as '' | 'JULY' | 'DECEMBER'
})

const loading = ref(false)

// Computed properties
const availableYears = computed(() => {
  const currentYear = new Date().getFullYear()
  const years = []
  for (let year = currentYear - 1; year <= currentYear + 1; year++) {
    years.push(year)
  }
  return years
})

const selectedEmployee = computed(() => {
  return props.employees.find(emp => emp.id === form.value.employeeId)
})

const existingCalculation = computed(() => {
  if (!form.value.employeeId || !form.value.year || !form.value.period) return null

  return benefitsStore.getGratificationCalculationByPeriod(
    form.value.employeeId,
    form.value.year,
    form.value.period as 'JULY' | 'DECEMBER'
  )
})

const calculationType = computed(() => {
  if (!selectedEmployee.value) return null

  const gratificationRate = selectedEmployee.value.labor_regimes?.gratification_months || 1.0

  if (gratificationRate === 1.0) {
    return {
      title: 'Gratificación Completa (Régimen General)',
      description: 'Una remuneración completa más 9% de bonificación extraordinaria',
      formula: 'Remuneración Computable × 1.0 × (Meses Trabajados ÷ 6)'
    }
  } else if (gratificationRate === 0.5) {
    return {
      title: 'Media Gratificación (Pequeña Empresa REMYPE)',
      description: 'Media remuneración por período de gratificación',
      formula: 'Remuneración Computable × 0.5 × (Meses Trabajados ÷ 6)'
    }
  } else if (gratificationRate === 0.0) {
    return {
      title: 'Sin Gratificación (Microempresa REMYPE)',
      description: 'Las microempresas REMYPE no están obligadas al pago de gratificaciones',
      formula: 'No aplica'
    }
  }

  return {
    title: 'Gratificación Personalizada',
    description: `Tasa de gratificación: ${(gratificationRate * 100).toFixed(0)}%`,
    formula: `Remuneración Computable × ${gratificationRate} × (Meses Trabajados ÷ 6)`
  }
})

// Methods
const handleSubmit = async () => {
  if (!form.value.employeeId || !form.value.year || !form.value.period) return

  loading.value = true

  try {
    await benefitsStore.calculateGratification(
      form.value.employeeId,
      form.value.year,
      form.value.period as 'JULY' | 'DECEMBER'
    )

    emit('calculated')
  } catch (error) {
    console.error('Error calculating gratification:', error)
    // Error handling is done in the store
  } finally {
    loading.value = false
  }
}

// Utility functions
const formatCurrency = (amount: number) => {
  return new Intl.NumberFormat('es-PE', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2
  }).format(amount)
}

const formatDate = (dateString: string) => {
  return new Date(dateString).toLocaleDateString('es-PE', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric'
  })
}

// Set default period based on current month
const currentMonth = new Date().getMonth() + 1
if (currentMonth >= 1 && currentMonth <= 6) {
  form.value.period = 'JULY'
} else {
  form.value.period = 'DECEMBER'
}
</script>
