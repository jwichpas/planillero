<template>
  <div class="fixed inset-0 bg-gray-600 bg-opacity-50 overflow-y-auto h-full w-full z-50">
    <div class="relative top-10 mx-auto p-5 border w-11/12 md:w-4/5 lg:w-3/4 xl:w-2/3 shadow-lg rounded-md bg-white max-h-screen overflow-y-auto">
      <!-- Header -->
      <div class="flex items-center justify-between pb-4 border-b border-gray-200">
        <div>
          <h3 class="text-lg font-medium text-gray-900">Detalle de Cálculo CTS</h3>
          <p class="text-sm text-gray-500">
            {{ calculation.employees?.full_name }} - {{ formatPeriod(calculation.period, calculation.year) }}
          </p>
        </div>
        <button
          @click="$emit('close')"
          class="text-gray-400 hover:text-gray-600"
        >
          <X class="h-6 w-6" />
        </button>
      </div>

      <!-- Content -->
      <div class="mt-6 space-y-6">
        <!-- Status and Actions -->
        <div class="flex items-center justify-between">
          <div class="flex items-center space-x-4">
            <span :class="getStatusBadgeClass(calculation.status)" class="inline-flex px-3 py-1 text-sm font-semibold rounded-full">
              {{ getStatusLabel(calculation.status) }}
            </span>
            <div v-if="calculation.deposit_date" class="text-sm text-gray-600">
              Fecha límite depósito: {{ formatDate(calculation.deposit_date) }}
              <span v-if="isDepositOverdue(calculation.deposit_date, calculation.status)" class="ml-2 text-red-600 font-medium">
                (Vencido)
              </span>
            </div>
          </div>
          <div class="flex items-center space-x-2">
            <button
              v-if="calculation.status === 'CALCULATED'"
              @click="updateStatus('APPROVED')"
              :disabled="updating"
              class="inline-flex items-center px-3 py-2 border border-transparent text-sm leading-4 font-medium rounded-md text-white bg-green-600 hover:bg-green-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-green-500 disabled:opacity-50"
            >
              <Check class="h-4 w-4 mr-1" />
              Aprobar
            </button>
            <button
              v-if="calculation.status === 'APPROVED'"
              @click="updateStatus('PAID')"
              :disabled="updating"
              class="inline-flex items-center px-3 py-2 border border-transparent text-sm leading-4 font-medium rounded-md text-white bg-blue-600 hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 disabled:opacity-50"
            >
              <CreditCard class="h-4 w-4 mr-1" />
              Marcar Pagado
            </button>
          </div>
        </div>

        <!-- Employee Information -->
        <div class="bg-gray-50 rounded-lg p-4">
          <h4 class="text-sm font-medium text-gray-900 mb-3">Información del Empleado</h4>
          <div class="grid grid-cols-1 md:grid-cols-3 gap-4 text-sm">
            <div>
              <span class="text-gray-500">Nombre:</span>
              <div class="font-medium">{{ calculation.employees?.full_name }}</div>
            </div>
            <div>
              <span class="text-gray-500">Documento:</span>
              <div class="font-medium">{{ calculation.employees?.document_number }}</div>
            </div>
            <div>
              <span class="text-gray-500">Fecha de Ingreso:</span>
              <div class="font-medium">{{ formatDate(calculation.employee_hire_date) }}</div>
            </div>
            <div>
              <span class="text-gray-500">Régimen Laboral:</span>
              <div class="font-medium">{{ calculation.labor_regimes?.name }}</div>
            </div>
            <div>
              <span class="text-gray-500">Salario Básico:</span>
              <div class="font-medium">S/ {{ formatCurrency(calculation.employee_basic_salary) }}</div>
            </div>
            <div>
              <span class="text-gray-500">Tasa CTS:</span>
              <div class="font-medium">{{ (calculation.regime_cts_rate * 100).toFixed(0) }}%</div>
            </div>
          </div>
        </div>

        <!-- Period Information -->
        <div class="bg-blue-50 rounded-lg p-4">
          <h4 class="text-sm font-medium text-gray-900 mb-3">Información del Período</h4>
          <div class="grid grid-cols-1 md:grid-cols-4 gap-4 text-sm">
            <div>
              <span class="text-gray-500">Período:</span>
              <div class="font-medium">{{ formatPeriod(calculation.period, calculation.year) }}</div>
            </div>
            <div>
              <span class="text-gray-500">Fecha Inicio:</span>
              <div class="font-medium">{{ formatDate(calculation.period_start_date) }}</div>
            </div>
            <div>
              <span class="text-gray-500">Fecha Fin:</span>
              <div class="font-medium">{{ formatDate(calculation.period_end_date) }}</div>
            </div>
            <div>
              <span class="text-gray-500">Fecha Depósito:</span>
              <div class="font-medium">{{ formatDate(calculation.deposit_date) }}</div>
            </div>
          </div>
        </div>

        <!-- Calculation Details -->
        <div class="bg-white border border-gray-200 rounded-lg p-4">
          <h4 class="text-sm font-medium text-gray-900 mb-4">Detalle del Cálculo</h4>

          <!-- Time Worked -->
          <div class="mb-6">
            <h5 class="text-sm font-medium text-gray-700 mb-2">Tiempo Trabajado</h5>
            <div class="grid grid-cols-1 md:grid-cols-3 gap-4 text-sm">
              <div class="bg-gray-50 p-3 rounded">
                <span class="text-gray-500">Días Trabajados:</span>
                <div class="font-medium text-lg">{{ calculation.days_worked }}</div>
              </div>
              <div class="bg-gray-50 p-3 rounded">
                <span class="text-gray-500">Total Días Período:</span>
                <div class="font-medium text-lg">{{ calculation.total_days_in_period }}</div>
              </div>
              <div class="bg-gray-50 p-3 rounded">
                <span class="text-gray-500">Meses Trabajados:</span>
                <div class="font-medium text-lg">{{ calculation.months_worked?.toFixed(2) }}</div>
              </div>
            </div>
          </div>

          <!-- Salary Components -->
          <div class="mb-6">
            <h5 class="text-sm font-medium text-gray-700 mb-2">Componentes de la Remuneración Computable</h5>
            <div class="space-y-3">
              <div class="flex justify-between items-center py-2 border-b border-gray-100">
                <span class="text-gray-600">Salario Básico</span>
                <span class="font-medium">S/ {{ formatCurrency(calculation.basic_salary_amount) }}</span>
              </div>
              <div class="flex justify-between items-center py-2 border-b border-gray-100">
                <span class="text-gray-600">Asignación Familiar</span>
                <span class="font-medium">S/ {{ formatCurrency(calculation.family_allowance_amount) }}</span>
              </div>
              <div class="flex justify-between items-center py-2 border-b border-gray-100">
                <span class="text-gray-600">1/6 Gratificación</span>
                <span class="font-medium">S/ {{ formatCurrency(calculation.gratification_sixth_amount) }}</span>
              </div>
              <div class="flex justify-between items-center py-3 bg-blue-50 px-3 rounded font-medium">
                <span class="text-blue-900">Remuneración Computable</span>
                <span class="text-blue-900 text-lg">S/ {{ formatCurrency(calculation.computed_salary) }}</span>
              </div>
            </div>
          </div>

          <!-- CTS Calculation -->
          <div class="mb-6">
            <h5 class="text-sm font-medium text-gray-700 mb-2">Cálculo de CTS</h5>
            <div class="bg-green-50 border border-green-200 rounded-lg p-4">
              <div class="text-sm text-green-700 mb-2">
                Fórmula: (Remuneración Computable × Meses Trabajados ÷ 12) × Tasa Régimen
              </div>
              <div class="text-sm text-green-700 mb-3">
                (S/ {{ formatCurrency(calculation.computed_salary) }} × {{ calculation.months_worked?.toFixed(2) }} ÷ 12) × {{ (calculation.regime_cts_rate * 100).toFixed(0) }}%
              </div>
              <div class="flex justify-between items-center">
                <span class="text-green-900 font-medium">Monto CTS:</span>
                <span class="text-green-900 font-bold text-xl">S/ {{ formatCurrency(calculation.cts_amount) }}</span>
              </div>
            </div>
          </div>

          <!-- Calculation Dates -->
          <div>
            <h5 class="text-sm font-medium text-gray-700 mb-2">Fechas de Procesamiento</h5>
            <div class="grid grid-cols-1 md:grid-cols-3 gap-4 text-sm">
              <div v-if="calculation.calculated_at">
                <span class="text-gray-500">Calculado:</span>
                <div class="font-medium">{{ formatDateTime(calculation.calculated_at) }}</div>
              </div>
              <div v-if="calculation.approved_at">
                <span class="text-gray-500">Aprobado:</span>
                <div class="font-medium">{{ formatDateTime(calculation.approved_at) }}</div>
              </div>
              <div v-if="calculation.paid_at">
                <span class="text-gray-500">Pagado:</span>
                <div class="font-medium">{{ formatDateTime(calculation.paid_at) }}</div>
              </div>
            </div>
          </div>
        </div>

        <!-- Notes -->
        <div v-if="calculation.calculation_notes" class="bg-yellow-50 border border-yellow-200 rounded-lg p-4">
          <h4 class="text-sm font-medium text-gray-900 mb-2">Notas del Cálculo</h4>
          <p class="text-sm text-gray-700">{{ calculation.calculation_notes }}</p>
        </div>

        <!-- Notes Editor -->
        <div class="bg-white border border-gray-200 rounded-lg p-4">
          <h4 class="text-sm font-medium text-gray-900 mb-3">Agregar/Editar Notas</h4>
          <textarea
            v-model="notes"
            rows="3"
            class="w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
            placeholder="Agregar notas sobre este cálculo..."
          ></textarea>
          <div class="mt-2 flex justify-end">
            <button
              @click="updateNotes"
              :disabled="updating"
              class="inline-flex items-center px-3 py-2 border border-transparent text-sm leading-4 font-medium rounded-md text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500 disabled:opacity-50"
            >
              Guardar Notas
            </button>
          </div>
        </div>
      </div>

      <!-- Footer -->
      <div class="flex justify-end pt-6 border-t border-gray-200 mt-6">
        <button
          @click="$emit('close')"
          class="px-4 py-2 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
        >
          Cerrar
        </button>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useBenefitsStore } from '@/stores/benefits'
import { X, Check, CreditCard } from 'lucide-vue-next'

interface Props {
  calculation: any
}

const props = defineProps<Props>()
const emit = defineEmits<{
  close: []
  updated: []
}>()

const benefitsStore = useBenefitsStore()

// State
const updating = ref(false)
const notes = ref('')

// Methods
const updateStatus = async (status: string) => {
  updating.value = true
  try {
    await benefitsStore.updateCTSStatus(props.calculation.id, status)
    emit('updated')
  } catch (error) {
    console.error('Error updating status:', error)
  } finally {
    updating.value = false
  }
}

const updateNotes = async () => {
  updating.value = true
  try {
    await benefitsStore.updateCTSStatus(props.calculation.id, props.calculation.status, notes.value)
    emit('updated')
  } catch (error) {
    console.error('Error updating notes:', error)
  } finally {
    updating.value = false
  }
}

// Utility functions
const formatPeriod = (period: string, year: number) => {
  const periodLabel = period === 'MAY' ? 'Mayo' : 'Noviembre'
  return `${periodLabel} ${year}`
}

const formatDate = (dateString: string) => {
  if (!dateString) return '-'
  return new Date(dateString).toLocaleDateString('es-PE', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric'
  })
}

const formatDateTime = (dateString: string) => {
  if (!dateString) return '-'
  return new Date(dateString).toLocaleString('es-PE', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit'
  })
}

const formatCurrency = (amount: number) => {
  return new Intl.NumberFormat('es-PE', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2
  }).format(amount)
}

const getStatusLabel = (status: string) => {
  const labels = {
    'DRAFT': 'Borrador',
    'CALCULATED': 'Calculado',
    'APPROVED': 'Aprobado',
    'PAID': 'Pagado',
    'CANCELLED': 'Cancelado'
  }
  return labels[status as keyof typeof labels] || status
}

const getStatusBadgeClass = (status: string) => {
  const classes = {
    'DRAFT': 'bg-gray-100 text-gray-800',
    'CALCULATED': 'bg-yellow-100 text-yellow-800',
    'APPROVED': 'bg-green-100 text-green-800',
    'PAID': 'bg-blue-100 text-blue-800',
    'CANCELLED': 'bg-red-100 text-red-800'
  }
  return classes[status as keyof typeof classes] || 'bg-gray-100 text-gray-800'
}

const isDepositOverdue = (depositDate: string, status: string) => {
  if (status === 'PAID') return false
  return new Date(depositDate) < new Date()
}

// Lifecycle
onMounted(() => {
  notes.value = props.calculation.calculation_notes || ''
})
</script>
