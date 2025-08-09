<template>
  <div class="bg-white shadow rounded-lg">
    <!-- Header -->
    <div class="px-6 py-4 border-b border-gray-200">
      <div class="flex items-center justify-between">
        <div>
          <h3 class="text-lg font-medium text-gray-900">Cálculo de Gratificaciones</h3>
          <p class="mt-1 text-sm text-gray-500">
            Gratificaciones de Julio (Fiestas Patrias) y Diciembre (Navidad)
          </p>
        </div>
        <button
          @click="showCalculationModal = true"
          class="inline-flex items-center px-4 py-2 border border-transparent text-sm font-medium rounded-md text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
        >
          <Plus class="h-4 w-4 mr-2" />
          Nuevo Cálculo
        </button>
      </div>
    </div>

    <!-- Filters -->
    <div class="px-6 py-4 border-b border-gray-200 bg-gray-50">
      <div class="grid grid-cols-1 md:grid-cols-4 gap-4">
        <div>
          <label class="block text-sm font-medium text-gray-700">Empleado</label>
          <select
            v-model="filters.employeeId"
            @change="applyFilters"
            class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
          >
            <option value="">Todos los empleados</option>
            <option v-for="employee in employees" :key="employee.id" :value="employee.id">
              {{ employee.full_name }}
            </option>
          </select>
        </div>
        <div>
          <label class="block text-sm font-medium text-gray-700">Año</label>
          <select
            v-model="filters.year"
            @change="applyFilters"
            class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
          >
            <option value="">Todos los años</option>
            <option v-for="year in availableYears" :key="year" :value="year">
              {{ year }}
            </option>
          </select>
        </div>
        <div>
          <label class="block text-sm font-medium text-gray-700">Período</label>
          <select
            v-model="filters.period"
            @change="applyFilters"
            class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
          >
            <option value="">Todos los períodos</option>
            <option value="JULY">Julio (Fiestas Patrias)</option>
            <option value="DECEMBER">Diciembre (Navidad)</option>
          </select>
        </div>
        <div>
          <label class="block text-sm font-medium text-gray-700">Estado</label>
          <select
            v-model="filters.status"
            @change="applyFilters"
            class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
          >
            <option value="">Todos los estados</option>
            <option value="DRAFT">Borrador</option>
            <option value="CALCULATED">Calculado</option>
            <option value="APPROVED">Aprobado</option>
            <option value="PAID">Pagado</option>
          </select>
        </div>
      </div>
    </div>

    <!-- Loading State -->
    <div v-if="gratificationLoading" class="px-6 py-8 text-center">
      <div class="inline-flex items-center">
        <div class="animate-spin rounded-full h-6 w-6 border-b-2 border-indigo-600"></div>
        <span class="ml-2 text-gray-600">Cargando cálculos...</span>
      </div>
    </div>

    <!-- Error State -->
    <div v-else-if="gratificationError" class="px-6 py-4">
      <div class="bg-red-50 border border-red-200 rounded-md p-4">
        <div class="flex">
          <AlertCircle class="h-5 w-5 text-red-400" />
          <div class="ml-3">
            <h3 class="text-sm font-medium text-red-800">Error</h3>
            <p class="mt-1 text-sm text-red-700">{{ gratificationError }}</p>
          </div>
        </div>
      </div>
    </div>

    <!-- Gratification Calculations Table -->
    <div v-else-if="activeGratificationCalculations.length > 0" class="overflow-x-auto">
      <table class="min-w-full divide-y divide-gray-200">
        <thead class="bg-gray-50">
          <tr>
            <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
              Empleado
            </th>
            <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
              Período
            </th>
            <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
              Remuneración Computable
            </th>
            <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
              Meses Trabajados
            </th>
            <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
              Monto Bruto
            </th>
            <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
              Monto Neto
            </th>
            <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
              Estado
            </th>
            <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
              Fecha Pago
            </th>
            <th class="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">
              Acciones
            </th>
          </tr>
        </thead>
        <tbody class="bg-white divide-y divide-gray-200">
          <tr v-for="calculation in activeGratificationCalculations" :key="calculation.id" class="hover:bg-gray-50">
            <td class="px-6 py-4 whitespace-nowrap">
              <div class="text-sm font-medium text-gray-900">
                {{ calculation.employees?.full_name }}
              </div>
              <div class="text-sm text-gray-500">
                {{ calculation.employees?.document_number }}
              </div>
            </td>
            <td class="px-6 py-4 whitespace-nowrap">
              <div class="text-sm text-gray-900">
                {{ formatPeriod(calculation.period, calculation.year) }}
              </div>
              <div class="text-sm text-gray-500">
                {{ formatDateRange(calculation.period_start_date, calculation.period_end_date) }}
              </div>
            </td>
            <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
              S/ {{ formatCurrency(calculation.computed_salary) }}
            </td>
            <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
              {{ calculation.months_worked?.toFixed(2) }} meses
            </td>
            <td class="px-6 py-4 whitespace-nowrap">
              <div class="text-sm font-medium text-gray-900">
                S/ {{ formatCurrency(calculation.gratification_amount) }}
              </div>
              <div class="text-xs text-gray-500">
                Tasa: {{ (calculation.regime_gratification_rate * 100).toFixed(0) }}%
              </div>
            </td>
            <td class="px-6 py-4 whitespace-nowrap">
              <div class="text-sm font-medium text-gray-900">
                S/ {{ formatCurrency(calculation.net_gratification) }}
              </div>
              <div class="text-xs text-gray-500">
                Desc: S/ {{ formatCurrency(calculation.total_deductions) }}
              </div>
            </td>
            <td class="px-6 py-4 whitespace-nowrap">
              <span :class="getStatusBadgeClass(calculation.status)" class="inline-flex px-2 py-1 text-xs font-semibold rounded-full">
                {{ getStatusLabel(calculation.status) }}
              </span>
            </td>
            <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
              <div v-if="calculation.payment_date">
                {{ formatDate(calculation.payment_date) }}
                <div v-if="isPaymentOverdue(calculation.payment_date, calculation.status)" class="text-xs text-red-600 font-medium">
                  Vencido
                </div>
              </div>
              <span v-else class="text-gray-400">-</span>
            </td>
            <td class="px-6 py-4 whitespace-nowrap text-right text-sm font-medium">
              <div class="flex items-center justify-end space-x-2">
                <button
                  @click="viewCalculationDetail(calculation)"
                  class="text-indigo-600 hover:text-indigo-900"
                  title="Ver detalle"
                >
                  <Eye class="h-4 w-4" />
                </button>
                <button
                  v-if="calculation.status === 'CALCULATED'"
                  @click="approveCalculation(calculation.id)"
                  class="text-green-600 hover:text-green-900"
                  title="Aprobar"
                >
                  <Check class="h-4 w-4" />
                </button>
                <button
                  v-if="calculation.status === 'APPROVED'"
                  @click="markAsPaid(calculation.id)"
                  class="text-blue-600 hover:text-blue-900"
                  title="Marcar como pagado"
                >
                  <CreditCard class="h-4 w-4" />
                </button>
                <button
                  v-if="['DRAFT', 'CALCULATED'].includes(calculation.status)"
                  @click="deleteCalculation(calculation.id)"
                  class="text-red-600 hover:text-red-900"
                  title="Eliminar"
                >
                  <Trash2 class="h-4 w-4" />
                </button>
              </div>
            </td>
          </tr>
        </tbody>
      </table>
    </div>

    <!-- Empty State -->
    <div v-else class="px-6 py-12 text-center">
      <Gift class="mx-auto h-12 w-12 text-gray-400" />
      <h3 class="mt-2 text-sm font-medium text-gray-900">No hay cálculos de gratificaciones</h3>
      <p class="mt-1 text-sm text-gray-500">
        Comienza creando un nuevo cálculo de gratificación para tus empleados.
      </p>
      <div class="mt-6">
        <button
          @click="showCalculationModal = true"
          class="inline-flex items-center px-4 py-2 border border-transparent shadow-sm text-sm font-medium rounded-md text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
        >
          <Plus class="h-4 w-4 mr-2" />
          Nueva Gratificación
        </button>
      </div>
    </div>

    <!-- Calculation Modal -->
    <GratificationCalculationModal
      v-if="showCalculationModal"
      :employees="employees"
      @close="showCalculationModal = false"
      @calculated="handleCalculationCreated"
    />

    <!-- Detail Modal -->
    <GratificationDetailModal
      v-if="showDetailModal && selectedCalculation"
      :calculation="selectedCalculation"
      @close="showDetailModal = false"
      @updated="handleCalculationUpdated"
    />
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted, watch } from 'vue'
import { useBenefitsStore } from '@/stores/benefits'
import { useEmployeesStore } from '@/stores/employees'
import { useAuth } from '@/composables/useAuth'
import {
  Plus,
  Eye,
  Check,
  CreditCard,
  Trash2,
  Gift,
  AlertCircle
} from 'lucide-vue-next'
import GratificationCalculationModal from './GratificationCalculationModal.vue'
import GratificationDetailModal from './GratificationDetailModal.vue'

const benefitsStore = useBenefitsStore()
const employeesStore = useEmployeesStore()
const { currentCompanyId } = useAuth()

// Reactive state
const showCalculationModal = ref(false)
const showDetailModal = ref(false)
const selectedCalculation = ref(null)

// Filters
const filters = ref({
  employeeId: '',
  year: null as number | null,
  period: '' as '' | 'JULY' | 'DECEMBER',
  status: ''
})

// Computed properties
const {
  gratificationCalculations,
  gratificationLoading,
  gratificationError,
  activeGratificationCalculations
} = benefitsStore

const employees = computed(() => employeesStore.employees)

const availableYears = computed(() => {
  const currentYear = new Date().getFullYear()
  const years = []
  for (let year = currentYear - 2; year <= currentYear + 1; year++) {
    years.push(year)
  }
  return years
})

// Methods
const applyFilters = async () => {
  await benefitsStore.fetchGratificationCalculations({
    employeeId: filters.value.employeeId || undefined,
    year: filters.value.year || undefined,
    period: filters.value.period || undefined,
    status: filters.value.status || undefined
  })
}

const viewCalculationDetail = (calculation: any) => {
  selectedCalculation.value = calculation
  showDetailModal.value = true
}

const approveCalculation = async (calculationId: string) => {
  try {
    await benefitsStore.updateGratificationStatus(calculationId, 'APPROVED')
  } catch (error) {
    console.error('Error approving calculation:', error)
  }
}

const markAsPaid = async (calculationId: string) => {
  try {
    await benefitsStore.updateGratificationStatus(calculationId, 'PAID')
  } catch (error) {
    console.error('Error marking as paid:', error)
  }
}

const deleteCalculation = async (calculationId: string) => {
  if (confirm('¿Estás seguro de que deseas eliminar este cálculo?')) {
    try {
      await benefitsStore.deleteGratificationCalculation(calculationId)
    } catch (error) {
      console.error('Error deleting calculation:', error)
    }
  }
}

const handleCalculationCreated = () => {
  showCalculationModal.value = false
  applyFilters()
}

const handleCalculationUpdated = () => {
  showDetailModal.value = false
  applyFilters()
}

// Utility functions
const formatPeriod = (period: string, year: number) => {
  const periodLabel = period === 'JULY' ? 'Julio (Fiestas Patrias)' : 'Diciembre (Navidad)'
  return `${periodLabel} ${year}`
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

const formatDate = (dateString: string) => {
  return new Date(dateString).toLocaleDateString('es-PE', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric'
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

const isPaymentOverdue = (paymentDate: string, status: string) => {
  if (status === 'PAID') return false
  return new Date(paymentDate) < new Date()
}

// Lifecycle
onMounted(async () => {
  if (currentCompanyId.value) {
    await employeesStore.fetchEmployees()
    await applyFilters()
  }
})

watch(currentCompanyId, async (newCompanyId) => {
  if (newCompanyId) {
    await employeesStore.fetchEmployees()
    await applyFilters()
  }
})
</script>
