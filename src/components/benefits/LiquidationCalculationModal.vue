<template>
  <div class="fixed inset-0 bg-gray-600 bg-opacity-50 overflow-y-auto h-full w-full z-50">
    <div class="relative top-20 mx-auto p-5 border w-11/12 max-w-4xl shadow-lg rounded-md bg-white">
      <!-- Header -->
      <div class="flex items-center justify-between pb-4 border-b">
        <h3 class="text-lg font-medium text-gray-900">
          {{ isEditing ? 'Editar Liquidación' : 'Calcular Nueva Liquidación' }}
        </h3>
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
            <label class="block text-sm font-medium text-gray-700">Empleado *</label>
            <select
              v-model="form.employeeId"
              @change="onEmployeeChange"
              required
              :disabled="isEditing"
              class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 disabled:bg-gray-100"
            >
              <option value="">Seleccionar empleado...</option>
              <option v-for="employee in activeEmployees" :key="employee.id" :value="employee.id">
                {{ employee.full_name }} - {{ employee.document_number }}
              </option>
            </select>
          </div>

          <div>
            <label class="block text-sm font-medium text-gray-700">Fecha de Cese *</label>
            <input
              v-model="form.terminationDate"
              type="date"
              required
              :max="today"
              class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
            />
          </div>
        </div>

        <!-- Termination Details -->
        <div class="grid grid-cols-1 md:grid-cols-2 gap-6">
          <div>
            <label class="block text-sm font-medium text-gray-700">Motivo de Cese *</label>
            <select
              v-model="form.terminationReason"
              required
              class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
            >
              <option value="">Seleccionar motivo...</option>
              <option value="RESIGNATION">Renuncia</option>
              <option value="DISMISSAL">Despido</option>
              <option value="MUTUAL_AGREEMENT">Mutuo acuerdo</option>
              <option value="CONTRACT_END">Fin de contrato</option>
              <option value="RETIREMENT">Jubilación</option>
              <option value="DEATH">Fallecimiento</option>
              <option value="DISABILITY">Incapacidad</option>
            </select>
          </div>

          <div v-if="selectedEmployee">
            <label class="block text-sm font-medium text-gray-700">Régimen Laboral</label>
            <input
              :value="selectedEmployee.labor_regimes?.name || 'N/A'"
              readonly
              class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 bg-gray-50 text-gray-500"
            />
          </div>
        </div>

        <!-- Employee Info (if selected) -->
        <div v-if="selectedEmployee" class="bg-gray-50 rounded-lg p-4">
          <h4 class="text-sm font-medium text-gray-900 mb-3">Información del Empleado</h4>
          <div class="grid grid-cols-1 md:grid-cols-3 gap-4 text-sm">
            <div>
              <span class="text-gray-500">Fecha de Ingreso:</span>
              <span class="ml-2 font-medium">{{ formatDate(selectedEmployee.hire_date) }}</span>
            </div>
            <div>
              <span class="text-gray-500">Salario Básico:</span>
              <span class="ml-2 font-medium">{{ formatCurrency(selectedEmployee.basic_salary) }}</span>
            </div>
            <div>
              <span class="text-gray-500">Tiempo de Servicio:</span>
              <span class="ml-2 font-medium">{{ calculateServiceTime() }}</span>
            </div>
          </div>
        </div>

        <!-- Calculation Results (if calculated) -->
        <div v-if="calculationResult" class="bg-blue-50 rounded-lg p-4">
          <h4 class="text-sm font-medium text-gray-900 mb-3">Resultado del Cálculo</h4>
          <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
            <!-- Benefits Breakdown -->
            <div>
              <h5 class="text-xs font-medium text-gray-700 uppercase tracking-wider mb-2">Beneficios Sociales</h5>
              <div class="space-y-2 text-sm">
                <div class="flex justify-between">
                  <span>CTS Trunca:</span>
                  <span class="font-medium">{{ formatCurrency(calculationResult.cts_amount || 0) }}</span>
                </div>
                <div class="flex justify-between">
                  <span>Gratificación Trunca:</span>
                  <span class="font-medium">{{ formatCurrency(calculationResult.gratification_amount || 0) }}</span>
                </div>
                <div class="flex justify-between">
                  <span>Vacaciones Truncas:</span>
                  <span class="font-medium">{{ formatCurrency(calculationResult.vacation_amount || 0) }}</span>
                </div>
                <div class="flex justify-between">
                  <span>Compensación Vacacional:</span>
                  <span class="font-medium">{{ formatCurrency(calculationResult.vacation_compensation || 0) }}</span>
                </div>
                <div class="flex justify-between border-t pt-2 font-medium">
                  <span>Total Beneficios:</span>
                  <span>{{ formatCurrency(calculationResult.total_benefits || 0) }}</span>
                </div>
              </div>
            </div>

            <!-- Indemnification and Total -->
            <div>
              <h5 class="text-xs font-medium text-gray-700 uppercase tracking-wider mb-2">Indemnización y Total</h5>
              <div class="space-y-2 text-sm">
                <div class="flex justify-between">
                  <span>Días de Indemnización:</span>
                  <span class="font-medium">{{ calculationResult.indemnification_days || 0 }} días</span>
                </div>
                <div class="flex justify-between">
                  <span>Monto Indemnización:</span>
                  <span class="font-medium">{{ formatCurrency(calculationResult.indemnification_amount || 0) }}</span>
                </div>
                <div class="flex justify-between">
                  <span>Descuentos:</span>
                  <span class="font-medium text-red-600">-{{ formatCurrency(calculationResult.total_deductions || 0) }}</span>
                </div>
                <div class="flex justify-between border-t pt-2 font-bold text-lg">
                  <span>Total Liquidación:</span>
                  <span class="text-green-600">{{ formatCurrency(calculationResult.total_amount || 0) }}</span>
                </div>
              </div>
            </div>
          </div>
        </div>

        <!-- Notes -->
        <div>
          <label class="block text-sm font-medium text-gray-700">Notas</label>
          <textarea
            v-model="form.notes"
            rows="3"
            class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
            placeholder="Observaciones adicionales sobre la liquidación..."
          ></textarea>
        </div>

        <!-- Actions -->
        <div class="flex justify-end space-x-3 pt-6 border-t">
          <button
            type="button"
            @click="$emit('close')"
            class="px-4 py-2 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
          >
            Cancelar
          </button>
          <button
            v-if="!calculationResult"
            type="submit"
            :disabled="loading || !canCalculate"
            class="px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-blue-600 hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 disabled:opacity-50"
          >
            <Calculator class="h-4 w-4 mr-2 inline" />
            {{ loading ? 'Calculando...' : 'Calcular' }}
          </button>
          <button
            v-else
            @click="saveLiquidation"
            :disabled="loading"
            class="px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-green-600 hover:bg-green-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-green-500 disabled:opacity-50"
          >
            <Check class="h-4 w-4 mr-2 inline" />
            {{ loading ? 'Guardando...' : 'Guardar Liquidación' }}
          </button>
        </div>
      </form>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { X, Calculator, Check } from 'lucide-vue-next'
import { useBenefitsStore } from '@/stores/benefits'
import { useEmployeesStore } from '@/stores/employees'

// Props
interface Props {
  liquidation?: any
}

const props = defineProps<Props>()

// Emits
const emit = defineEmits<{
  close: []
  calculated: []
}>()

// Stores
const benefitsStore = useBenefitsStore()
const employeesStore = useEmployeesStore()

// State
const loading = ref(false)
const calculationResult = ref<any>(null)

const form = ref({
  employeeId: '',
  terminationDate: '',
  terminationReason: '',
  notes: ''
})

// Computed
const isEditing = computed(() => !!props.liquidation)
const employees = computed(() => employeesStore.employees)
const activeEmployees = computed(() =>
  employees.value.filter(emp => emp.status === 'ACTIVE' || emp.id === form.value.employeeId)
)

const selectedEmployee = computed(() =>
  employees.value.find(emp => emp.id === form.value.employeeId)
)

const today = computed(() => new Date().toISOString().split('T')[0])

const canCalculate = computed(() =>
  form.value.employeeId &&
  form.value.terminationDate &&
  form.value.terminationReason
)

// Methods
const onEmployeeChange = () => {
  calculationResult.value = null
}

const handleSubmit = async () => {
  if (!canCalculate.value) return

  loading.value = true
  try {
    const result = await benefitsStore.calculateLiquidation(
      form.value.employeeId,
      form.value.terminationDate,
      form.value.terminationReason
    )
    calculationResult.value = result
  } catch (error) {
    console.error('Error calculating liquidation:', error)
  } finally {
    loading.value = false
  }
}

const saveLiquidation = async () => {
  if (!calculationResult.value) return

  loading.value = true
  try {
    // The calculation already saved the liquidation, just emit the event
    emit('calculated')
  } catch (error) {
    console.error('Error saving liquidation:', error)
  } finally {
    loading.value = false
  }
}

const calculateServiceTime = () => {
  if (!selectedEmployee.value?.hire_date || !form.value.terminationDate) return 'N/A'

  const hireDate = new Date(selectedEmployee.value.hire_date)
  const terminationDate = new Date(form.value.terminationDate)

  const diffTime = Math.abs(terminationDate.getTime() - hireDate.getTime())
  const diffDays = Math.ceil(diffTime / (1000 * 60 * 60 * 24))

  const years = Math.floor(diffDays / 365)
  const months = Math.floor((diffDays % 365) / 30)
  const days = diffDays % 30

  let result = ''
  if (years > 0) result += `${years} año${years > 1 ? 's' : ''}`
  if (months > 0) result += `${result ? ', ' : ''}${months} mes${months > 1 ? 'es' : ''}`
  if (days > 0 && years === 0) result += `${result ? ', ' : ''}${days} día${days > 1 ? 's' : ''}`

  return result || '0 días'
}

// Utility functions
const formatDate = (dateString: string) => {
  if (!dateString) return 'N/A'
  return new Date(dateString).toLocaleDateString('es-PE')
}

const formatCurrency = (amount: number) => {
  return new Intl.NumberFormat('es-PE', {
    style: 'currency',
    currency: 'PEN'
  }).format(amount)
}

// Lifecycle
onMounted(async () => {
  await employeesStore.fetchEmployees()

  if (props.liquidation) {
    form.value = {
      employeeId: props.liquidation.employee_id,
      terminationDate: props.liquidation.termination_date,
      terminationReason: props.liquidation.termination_reason,
      notes: props.liquidation.calculation_notes || ''
    }
    calculationResult.value = props.liquidation
  }
})
</script>
