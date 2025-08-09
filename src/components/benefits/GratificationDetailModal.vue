<template>
  <div class="fixed inset-0 bg-gray-600 bg-opacity-50 overflow-y-auto h-full w-full z-50">
    <div class="relative top-10 mx-auto p-5 border w-11/12 md:w-4/5 lg:w-3/4 xl:w-2/3 shadow-lg rounded-md bg-white">
      <!-- Header -->
      <div class="flex items-center justify-between pb-4 border-b border-gray-200">
        <div>
          <h3 class="text-lg font-medium text-gray-900">Detalle de Gratificación</h3>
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
            <div class="text-sm text-gray-500">
              Calculado: {{ formatDateTime(calculation.calculated_at) }}
            </div>
          </div>

          <div class="flex space-x-2">
            <button
              v-if="calculation.status === 'CALCULATED'"
              @click="approveCalculation"
              :disabled="loading"
              class="inline-flex items-center px-3 py-2 border border-transparent text-sm leading-4 font-medium rounded-md text-white bg-green-600 hover:bg-green-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-green-500 disabled:opacity-50"
            >
              <Check class="h-4 w-4 mr-1" />
              Aprobar
            </button>
            <button
              v-if="calculation.status === 'APPROVED'"
              @click="markAsPaid"
              :disabled="loading"
              class="inline-flex items-center px-3 py-2 border border-transparent text-sm leading-4 font-medium rounded-md text-white bg-blue-600 hover:bg-blue-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-blue-500 disabled:opacity-50"
            >
              <CreditCard class="h-4 w-4 mr-1" />
              Marcar como Pagado
            </button>
          </div>
        </div>

        <!-- Employee Information -->
        <div class="bg-gray-50 rounded-lg p-4">
          <h4 class="text-sm font-medium text-gray-900 mb-3">Información del Empleado</h4>
          <div class="grid grid-cols-1 md:grid-cols-4 gap-4 text-sm">
            <div>
              <span class="text-gray-500">Documento:</span>
              <div class="font-medium">{{ calculation.employees?.document_number }}</div>
            </div>
            <div>
              <span class="text-gray-500">Salario Básico:</span>
              <div class="font-medium">S/ {{ formatCurrency(calculation.employee_basic_salary) }}</div>
            </div>
            <div>
              <span class="text-gray-500">Fecha de Ingreso:</span>
              <div class="font-medium">{{ formatDate(calculation.employee_hire_date) }}</div>
            </div>
            <div>
              <span class="text-gray-500">Régimen:</span>
              <div class="font-medium">{{ calculation.labor_regimes?.name || 'N/A' }}</div>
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
              <span class="text-gray-500">Fechas:</span>
              <div class="font-medium">{{ formatDateRange(calculation.period_start_date, calculation.period_end_date) }}</div>
            </div>
            <div>
              <span class="text-gray-500">Días Trabajados:</span>
              <div class="font-medium">{{ calculation.days_worked }} de {{ calculation.total_days_in_period }}</div>
            </div>
            <div>
              <span class="text-gray-500">Meses Trabajados:</span>
              <div class="font-medium">{{ calculation.months_worked?.toFixed(2) }} meses</div>
            </div>
          </div>

          <div v-if="calculation.payment_date" class="mt-3 pt-3 border-t border-blue-200">
            <div class="flex items-center justify-between">
              <span class="text-gray-500">Fecha Límite de Pago:</span>
              <div class="font-medium" :class="isPaymentOverdue(calculation.payment_date, calculation.status) ? 'text-red-600' : ''">
                {{ formatDate(calculation.payment_date) }}
                <span v-if="isPaymentOverdue(calculation.payment_date, calculation.status)" class="text-xs ml-1">(Vencido)</span>
              </div>
            </div>
          </div>
        </div>

        <!-- Calculation Details -->
        <div class="grid grid-cols-1 lg:grid-cols-2 gap-6">
          <!-- Income Components -->
          <div class="bg-green-50 rounded-lg p-4">
            <h4 class="text-sm font-medium text-gray-900 mb-3 flex items-center">
              <TrendingUp class="h-4 w-4 mr-2 text-green-600" />
              Componentes de Ingreso
            </h4>
            <div class="space-y-3 text-sm">
              <div class="flex justify-between">
                <span class="text-gray-600">Salario Básico:</span>
                <span class="font-medium">S/ {{ formatCurrency(calculation.basic_salary_amount) }}</span>
              </div>
              <div class="flex justify-between">
                <span class="text-gray-600">Bonificaciones Regulares:</span>
                <span class="font-medium">S/ {{ formatCurrency(calculation.regular_bonuses_amount) }}</span>
              </div>
              <div class="flex justify-between border-t border-green-200 pt-2">
                <span class="text-gray-900 font-medium">Remuneración Computable:</span>
                <span class="font-bold">S/ {{ formatCurrency(calculation.computed_salary) }}</span>
              </div>
              <div class="flex justify-between">
                <span class="text-gray-600">Tasa de Gratificación:</span>
                <span class="font-medium">{{ (calculation.regime_gratification_rate * 100).toFixed(0) }}%</span>
              </div>
              <div class="flex justify-between border-t border-green-200 pt-2">
                <span class="text-gray-900 font-medium">Gratificación Bruta:</span>
                <span class="font-bold text-green-700">S/ {{ formatCurrency(calculation.gratification_amount) }}</span>
              </div>
            </div>
          </div>

          <!-- Deductions -->
          <div class="bg-red-50 rounded-lg p-4">
            <h4 class="text-sm font-medium text-gray-900 mb-3 flex items-center">
              <TrendingDown class="h-4 w-4 mr-2 text-red-600" />
              Descuentos
            </h4>
            <div class="space-y-3 text-sm">
              <div class="flex justify-between">
                <span class="text-gray-600">Descuento Pensión:</span>
                <span class="font-medium">S/ {{ formatCurrency(calculation.pension_deduction) }}</span>
              </div>
              <div class="flex justify-between">
                <span class="text-gray-600">Impuesto a la Renta:</span>
                <span class="font-medium">S/ {{ formatCurrency(calculation.income_tax_deduction) }}</span>
              </div>
              <div class="flex justify-between">
                <span class="text-gray-600">Otros Descuentos:</span>
                <span class="font-medium">S/ {{ formatCurrency(calculation.other_deductions) }}</span>
              </div>
              <div class="flex justify-between border-t border-red-200 pt-2">
                <span class="text-gray-900 font-medium">Total Descuentos:</span>
                <span class="font-bold text-red-700">S/ {{ formatCurrency(calculation.total_deductions) }}</span>
              </div>
            </div>
          </div>
        </div>

        <!-- Final Amount -->
        <div class="bg-indigo-50 rounded-lg p-6">
          <div class="text-center">
            <h4 class="text-lg font-medium text-gray-900 mb-2">Gratificación Neta a Pagar</h4>
            <div class="text-3xl font-bold text-indigo-700">
              S/ {{ formatCurrency(calculation.net_gratification) }}
            </div>
            <div class="text-sm text-gray-600 mt-2">
              {{ formatCalculationType(calculation.months_worked) }}
            </div>
          </div>
        </div>

        <!-- Notes -->
        <div v-if="calculation.calculation_notes" class="bg-yellow-50 rounded-lg p-4">
          <h4 class="text-sm font-medium text-gray-900 mb-2 flex items-center">
            <FileText class="h-4 w-4 mr-2 text-yellow-600" />
            Notas del Cálculo
          </h4>
          <p class="text-sm text-gray-700">{{ calculation.calculation_notes }}</p>
        </div>

        <!-- Audit Trail -->
        <div class="bg-gray-50 rounded-lg p-4">
          <h4 class="text-sm font-medium text-gray-900 mb-3">Historial</h4>
          <div class="space-y-2 text-sm">
            <div class="flex justify-between">
              <span class="text-gray-600">Calculado:</span>
              <span>{{ formatDateTime(calculation.calculated_at) }}</span>
            </div>
            <div v-if="calculation.approved_at" class="flex justify-between">
              <span class="text-gray-600">Aprobado:</span>
              <span>{{ formatDateTime(calculation.approved_at) }}</span>
            </div>
            <div v-if="calculation.paid_at" class="flex justify-between">
              <span class="text-gray-600">Pagado:</span>
              <span>{{ formatDateTime(calculation.paid_at) }}</span>
            </div>
          </div>
        </div>
      </div>

      <!-- Footer -->
      <div class="flex justify-end space-x-3 pt-6 mt-6 border-t border-gray-200">
        <button
          @click="$emit('close')"
          class="px-4 py-2 border border-gray-300 rounded-md text-sm font-medium text-gray-700 hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
        >
          Cerrar
        </button>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { useBenefitsStore } from '@/stores/benefits'
import {
  X,
  Check,
  CreditCard,
  TrendingUp,
  TrendingDown,
  FileText
} from 'lucide-vue-next'

interface Props {
  calculation: {
    id: string
    year: number
    period: string
    period_start_date: string
    period_end_date: string
    payment_date?: string
    employee_basic_salary: number
    employee_hire_date: string
    basic_salary_amount: number
    regular_bonuses_amount: number
    computed_salary: number
    months_worked: number
    days_worked: number
    total_days_in_period: number
    gratification_amount: number
    regime_gratification_rate: number
    pension_deduction: number
    income_tax_deduction: number
    other_deductions: number
    total_deductions: number
    net_gratification: number
    status: string
    calculation_notes?: string
    calculated_at: string
    approved_at?: string
    paid_at?: string
    employees?: {
      full_name: string
      document_number: string
    }
    labor_regimes?: {
      name: string
    }
  }
}

const props = defineProps<Props>()
const emit = defineEmits<{
  close: []
  updated: []
}>()

const benefitsStore = useBenefitsStore()
const loading = ref(false)

// Methods
const approveCalculation = async () => {
  loading.value = true
  try {
    await benefitsStore.updateGratificationStatus(props.calculation.id, 'APPROVED')
    emit('updated')
  } catch (error) {
    console.error('Error approving calculation:', error)
  } finally {
    loading.value = false
  }
}

const markAsPaid = async () => {
  loading.value = true
  try {
    await benefitsStore.updateGratificationStatus(props.calculation.id, 'PAID')
    emit('updated')
  } catch (error) {
    console.error('Error marking as paid:', error)
  } finally {
    loading.value = false
  }
}

// Utility functions
const formatPeriod = (period: string, year: number) => {
  const periodLabel = period === 'JULY' ? 'Julio (Fiestas Patrias)' : 'Diciembre (Navidad)'
  return `${periodLabel} ${year}`
}

const formatDate = (dateString: string) => {
  return new Date(dateString).toLocaleDateString('es-PE', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric'
  })
}

const formatDateTime = (dateString: string) => {
  return new Date(dateString).toLocaleDateString('es-PE', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit'
  })
}

const formatDateRange = (startDate: string, endDate: string) => {
  const start = new Date(startDate).toLocaleDateString('es-PE', {
    day: '2-digit',
    month: '2-digit'
  })
  const end = new Date(endDate).toLocaleDateString('es-PE', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric'
  })
  return `${start} - ${end}`
}

const formatCurrency = (amount: number) => {
  return new Intl.NumberFormat('es-PE', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2
  }).format(amount)
}

const formatCalculationType = (monthsWorked: number) => {
  if (monthsWorked >= 6) {
    return 'Gratificación completa (6+ meses trabajados)'
  } else {
    return `Gratificación proporcional (${monthsWorked.toFixed(2)} meses trabajados)`
  }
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

const isPaymentOverdue = (paymentDate: string, status: string) => {
  if (status === 'PAID') return false
  return new Date(paymentDate) < new Date()
}
</script>
