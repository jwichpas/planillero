<template>
  <div class="min-h-screen bg-gray-50">
    <!-- Header -->
    <div class="bg-white shadow">
      <div class="px-4 sm:px-6 lg:px-8">
        <div class="py-4 sm:py-6">
          <div class="flex flex-col sm:flex-row sm:items-center sm:justify-between space-y-4 sm:space-y-0">
            <div>
              <h1 class="text-xl sm:text-2xl font-bold text-gray-900">Gestión de Planillas</h1>
              <p class="mt-1 text-sm text-gray-500">
                Administra las planillas de la empresa {{ currentCompany?.company_name }}
              </p>
            </div>
            <div class="flex flex-col sm:flex-row items-stretch sm:items-center space-y-2 sm:space-y-0 sm:space-x-3">
              <button
                @click="showCreatePeriodModal = true"
                class="inline-flex items-center justify-center px-4 py-2 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
              >
                <Calendar class="w-4 h-4 mr-2" />
                Nuevo Período
              </button>
              <button
                @click="showCreatePayrollModal = true"
                :disabled="!selectedPeriod"
                class="inline-flex items-center justify-center px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500 disabled:opacity-50 disabled:cursor-not-allowed"
              >
                <Plus class="w-4 h-4 mr-2" />
                Nueva Planilla
              </button>
            </div>
          </div>
        </div>
      </div>
    </div>

    <div class="px-4 sm:px-6 lg:px-8 py-4 sm:py-8">
      <!-- Period Selector -->
      <div class="mb-6 sm:mb-8">
        <div class="bg-white rounded-lg shadow p-4 sm:p-6">
          <h2 class="text-lg font-medium text-gray-900 mb-4">Seleccionar Período</h2>
          <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
            <div>
              <label class="block text-sm font-medium text-gray-700 mb-2">Año</label>
              <select
                v-model="selectedYear"
                @change="filterPeriods"
                class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
              >
                <option v-for="year in availableYears" :key="year" :value="year">
                  {{ year }}
                </option>
              </select>
            </div>
            <div>
              <label class="block text-sm font-medium text-gray-700 mb-2">Mes</label>
              <select
                v-model="selectedMonth"
                @change="filterPeriods"
                class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
              >
                <option value="">Todos los meses</option>
                <option v-for="(month, index) in months" :key="index + 1" :value="index + 1">
                  {{ month }}
                </option>
              </select>
            </div>
            <div>
              <label class="block text-sm font-medium text-gray-700 mb-2">Período</label>
              <select
                v-model="selectedPeriodId"
                @change="loadPayrollsForPeriod"
                class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
              >
                <option value="">Seleccionar período</option>
                <option v-for="period in filteredPeriods" :key="period.id" :value="period.id">
                  {{ period.period_name }}
                </option>
              </select>
            </div>
          </div>
        </div>
      </div>

      <!-- Statistics Cards -->
      <div v-if="selectedPeriod" class="grid grid-cols-2 lg:grid-cols-4 gap-4 sm:gap-6 mb-6 sm:mb-8">
        <div class="bg-white rounded-lg shadow p-4 sm:p-6">
          <div class="flex items-center">
            <div class="flex-shrink-0">
              <FileText class="h-6 w-6 sm:h-8 sm:w-8 text-blue-600" />
            </div>
            <div class="ml-3 sm:ml-4">
              <p class="text-xs sm:text-sm font-medium text-gray-500">Total Planillas</p>
              <p class="text-lg sm:text-2xl font-bold text-gray-900">{{ periodPayrolls.length }}</p>
            </div>
          </div>
        </div>

        <div class="bg-white rounded-lg shadow p-4 sm:p-6">
          <div class="flex items-center">
            <div class="flex-shrink-0">
              <Users class="h-6 w-6 sm:h-8 sm:w-8 text-green-600" />
            </div>
            <div class="ml-3 sm:ml-4">
              <p class="text-xs sm:text-sm font-medium text-gray-500">Empleados</p>
              <p class="text-lg sm:text-2xl font-bold text-gray-900">{{ totalEmployees }}</p>
            </div>
          </div>
        </div>

        <div class="bg-white rounded-lg shadow p-4 sm:p-6">
          <div class="flex items-center">
            <div class="flex-shrink-0">
              <DollarSign class="h-6 w-6 sm:h-8 sm:w-8 text-purple-600" />
            </div>
            <div class="ml-3 sm:ml-4">
              <p class="text-xs sm:text-sm font-medium text-gray-500">Total Bruto</p>
              <p class="text-sm sm:text-2xl font-bold text-gray-900">
                S/ {{ formatCurrency(totalGrossAmount) }}
              </p>
            </div>
          </div>
        </div>

        <div class="bg-white rounded-lg shadow p-4 sm:p-6">
          <div class="flex items-center">
            <div class="flex-shrink-0">
              <TrendingUp class="h-6 w-6 sm:h-8 sm:w-8 text-indigo-600" />
            </div>
            <div class="ml-3 sm:ml-4">
              <p class="text-xs sm:text-sm font-medium text-gray-500">Total Neto</p>
              <p class="text-sm sm:text-2xl font-bold text-gray-900">
                S/ {{ formatCurrency(totalNetAmount) }}
              </p>
            </div>
          </div>
        </div>
      </div>

      <!-- Charts Section -->
      <div v-if="selectedPeriod && periodPayrolls.length > 0" class="grid grid-cols-1 lg:grid-cols-2 gap-6 sm:gap-8 mb-6 sm:mb-8">
        <!-- Payroll Status Chart -->
        <div class="bg-white rounded-lg shadow p-4 sm:p-6">
          <h3 class="text-base sm:text-lg font-medium text-gray-900 mb-4">Estado de Planillas (Últimos 6 meses)</h3>
          <div class="h-48 sm:h-64">
            <apexchart
              type="donut"
              :options="statusChartOptions"
              :series="statusChartSeries"
              height="100%"
            />
          </div>
        </div>

        <!-- Monthly Trend Chart -->
        <div class="bg-white rounded-lg shadow p-4 sm:p-6">
          <h3 class="text-base sm:text-lg font-medium text-gray-900 mb-4">Tendencia Mensual (Últimos 6 meses)</h3>
          <div class="h-48 sm:h-64">
            <apexchart
              type="line"
              :options="trendChartOptions"
              :series="trendChartSeries"
              height="100%"
            />
          </div>
        </div>
      </div>

      <!-- Payrolls Table -->
      <div class="bg-white shadow rounded-lg">
        <div class="px-4 sm:px-6 py-4 border-b border-gray-200">
          <div class="flex flex-col sm:flex-row sm:items-center sm:justify-between space-y-4 sm:space-y-0">
            <h3 class="text-lg font-medium text-gray-900">
              Planillas{{ selectedPeriod ? ` - ${selectedPeriod.period_name}` : '' }}
            </h3>
            <div class="flex flex-col sm:flex-row items-stretch sm:items-center space-y-3 sm:space-y-0 sm:space-x-3">
              <!-- Search -->
              <div class="relative">
                <Search class="absolute left-3 top-1/2 transform -translate-y-1/2 text-gray-400 w-4 h-4" />
                <input
                  v-model="searchTerm"
                  type="text"
                  placeholder="Buscar planilla..."
                  class="pl-10 pr-4 py-2 w-full sm:w-auto border border-gray-300 rounded-md focus:ring-indigo-500 focus:border-indigo-500"
                />
              </div>

              <!-- Status Filter -->
              <select
                v-model="statusFilter"
                class="border border-gray-300 rounded-md px-3 py-2 focus:ring-indigo-500 focus:border-indigo-500"
              >
                <option value="">Todos los estados</option>
                <option value="DRAFT">Borrador</option>
                <option value="CALCULATED">Calculada</option>
                <option value="APPROVED">Aprobada</option>
                <option value="PAID">Pagada</option>
                <option value="CANCELLED">Cancelada</option>
              </select>
            </div>
          </div>
        </div>

        <div class="overflow-x-auto">
          <table class="min-w-full divide-y divide-gray-200">
            <thead class="bg-gray-50">
              <tr>
                <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Planilla
                </th>
                <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Período
                </th>
                <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Estado
                </th>
                <th class="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Empleados
                </th>
                <th class="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Total Bruto
                </th>
                <th class="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Total Neto
                </th>
                <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Fecha Creación
                </th>
                <th class="px-6 py-3 text-center text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Acciones
                </th>
              </tr>
            </thead>
            <tbody class="bg-white divide-y divide-gray-200">
              <tr v-for="payroll in filteredPayrolls" :key="payroll.id" class="hover:bg-gray-50">
                <td class="px-6 py-4 whitespace-nowrap">
                  <div class="flex items-center">
                    <div>
                      <div class="text-sm font-medium text-gray-900">
                        {{ payroll.payroll_number }}
                      </div>
                      <div class="text-sm text-gray-500">
                        {{ payroll.description }}
                      </div>
                    </div>
                  </div>
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
                  {{ payroll.payroll_periods?.period_name }}
                </td>
                <td class="px-6 py-4 whitespace-nowrap">
                  <span
                    class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium"
                    :class="getStatusClasses(payroll.status)"
                  >
                    {{ getStatusText(payroll.status) }}
                  </span>
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-right text-sm text-gray-900">
                  {{ payroll.total_employees }}
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-right text-sm text-gray-900">
                  S/ {{ formatCurrency(payroll.total_gross_amount) }}
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-right text-sm font-medium text-gray-900">
                  S/ {{ formatCurrency(payroll.total_net_amount) }}
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                  {{ formatDate(payroll.created_at) }}
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-center text-sm font-medium">
                  <div class="flex items-center justify-center space-x-2">
                    <button
                      @click="viewPayroll(payroll)"
                      class="text-indigo-600 hover:text-indigo-900"
                      title="Ver detalles"
                    >
                      <Eye class="w-4 h-4" />
                    </button>

                    <button
                      v-if="payroll.status === 'DRAFT'"
                      @click="calculatePayroll(payroll)"
                      class="text-blue-600 hover:text-blue-900"
                      title="Calcular"
                    >
                      <Calculator class="w-4 h-4" />
                    </button>

                    <button
                      v-if="payroll.status === 'CALCULATED'"
                      @click="approvePayroll(payroll)"
                      class="text-green-600 hover:text-green-900"
                      title="Aprobar"
                    >
                      <CheckCircle class="w-4 h-4" />
                    </button>

                    <button
                      v-if="payroll.status === 'APPROVED'"
                      @click="markAsPaid(payroll)"
                      class="text-purple-600 hover:text-purple-900"
                      title="Marcar como pagada"
                    >
                      <CreditCard class="w-4 h-4" />
                    </button>

                    <Menu as="div" class="relative">
                      <MenuButton class="text-gray-400 hover:text-gray-600">
                        <MoreVertical class="w-4 h-4" />
                      </MenuButton>
                      <MenuItems class="absolute right-0 z-10 mt-2 w-48 bg-white rounded-md shadow-lg ring-1 ring-black ring-opacity-5 focus:outline-none">
                        <MenuItem v-slot="{ active }">
                          <button
                            @click="duplicatePayroll(payroll)"
                            :class="[active ? 'bg-gray-100' : '', 'block w-full text-left px-4 py-2 text-sm text-gray-700']"
                          >
                            <Copy class="w-4 h-4 inline mr-2" />
                            Duplicar
                          </button>
                        </MenuItem>
                        <MenuItem v-slot="{ active }">
                          <button
                            @click="exportToExcel(payroll)"
                            :class="[active ? 'bg-gray-100' : '', 'block w-full text-left px-4 py-2 text-sm text-gray-700']"
                          >
                            <FileSpreadsheet class="w-4 h-4 inline mr-2" />
                            Exportar Excel
                          </button>
                        </MenuItem>
                        <MenuItem v-slot="{ active }">
                          <button
                            @click="exportToPDF(payroll)"
                            :class="[active ? 'bg-gray-100' : '', 'block w-full text-left px-4 py-2 text-sm text-gray-700']"
                          >
                            <FileText class="w-4 h-4 inline mr-2" />
                            Exportar PDF
                          </button>
                        </MenuItem>
                        <MenuItem v-if="payroll.status === 'DRAFT'" v-slot="{ active }">
                          <button
                            @click="deletePayroll(payroll)"
                            :class="[active ? 'bg-gray-100' : '', 'block w-full text-left px-4 py-2 text-sm text-red-600']"
                          >
                            <Trash2 class="w-4 h-4 inline mr-2" />
                            Eliminar
                          </button>
                        </MenuItem>
                      </MenuItems>
                    </Menu>
                  </div>
                </td>
              </tr>
            </tbody>
          </table>
        </div>

        <!-- Empty State -->
        <div v-if="filteredPayrolls.length === 0 && !loading" class="text-center py-12">
          <FileText class="mx-auto h-12 w-12 text-gray-400" />
          <h3 class="mt-2 text-sm font-medium text-gray-900">No hay planillas</h3>
          <p class="mt-1 text-sm text-gray-500">
            {{ selectedPeriod ? 'No se encontraron planillas para este período.' : 'Selecciona un período para ver las planillas.' }}
          </p>
          <div v-if="selectedPeriod" class="mt-6">
            <button
              @click="showCreatePayrollModal = true"
              class="inline-flex items-center px-4 py-2 border border-transparent shadow-sm text-sm font-medium rounded-md text-white bg-indigo-600 hover:bg-indigo-700"
            >
              <Plus class="w-4 h-4 mr-2" />
              Nueva Planilla
            </button>
          </div>
        </div>

        <!-- Loading State -->
        <div v-if="loading" class="text-center py-12">
          <div class="inline-flex items-center">
            <div class="animate-spin rounded-full h-6 w-6 border-b-2 border-indigo-600"></div>
            <span class="ml-2 text-sm text-gray-500">Cargando planillas...</span>
          </div>
        </div>
      </div>
    </div>

    <!-- Create Period Modal -->
    <CreatePeriodModal
      :show="showCreatePeriodModal"
      @close="showCreatePeriodModal = false"
      @created="handlePeriodCreated"
    />

    <!-- Create Payroll Modal -->
    <CreatePayrollModal
      :show="showCreatePayrollModal"
      :period-id="selectedPeriodId"
      @close="showCreatePayrollModal = false"
      @created="handlePayrollCreated"
    />

    <!-- Payroll Detail Modal -->
    <PayrollDetailModal
      :show="showDetailModal"
      :payroll="selectedPayroll"
      @close="showDetailModal = false"
      @updated="handlePayrollUpdated"
    />
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted, watch } from 'vue'
import { useRouter } from 'vue-router'
import { usePayrollStore } from '@/stores/payroll'
import { useAuth } from '@/composables/useAuth'
import {
  Calendar,
  Plus,
  Search,
  Eye,
  Calculator,
  CheckCircle,
  CreditCard,
  MoreVertical,
  Copy,
  FileSpreadsheet,
  FileText,
  Trash2,
  Users,
  DollarSign,
  TrendingUp
} from 'lucide-vue-next'
import { Menu, MenuButton, MenuItem, MenuItems } from '@headlessui/vue'
import CreatePeriodModal from '@/components/modals/CreatePeriodModal.vue'
import CreatePayrollModal from '@/components/modals/CreatePayrollModal.vue'
import PayrollDetailModal from '@/components/modals/PayrollDetailModal.vue'

// Router
const router = useRouter()

// Stores
const payrollStore = usePayrollStore()
const { currentCompany } = useAuth()

// State
const loading = ref(false)
const searchTerm = ref('')
const statusFilter = ref('')
const selectedYear = ref(new Date().getFullYear())
const selectedMonth = ref<number | ''>('')
const selectedPeriodId = ref('')
const showCreatePeriodModal = ref(false)
const showCreatePayrollModal = ref(false)
const showDetailModal = ref(false)
const selectedPayroll = ref(null)

// Constants
const months = [
  'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
  'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre'
]

// Computed
const payrollPeriods = computed(() => payrollStore.payrollPeriods)
const payrolls = computed(() => payrollStore.payrolls)

// State for all payrolls for trend analysis
const allPayrollsForTrend = ref<Array<{
  id: string
  status: string
  total_net_amount: number
  total_gross_amount: number
  payroll_period_id: string
  payroll_periods: {
    year: number
    month: number
  }
}>>([])

// Load trend data
async function loadTrendData() {
  allPayrollsForTrend.value = await payrollStore.fetchAllPayrollsForTrend()
}

const availableYears = computed(() => {
  const years = new Set<number>()
  payrollPeriods.value.forEach(period => years.add(period.year))
  if (years.size === 0) {
    years.add(new Date().getFullYear())
  }
  return Array.from(years).sort((a, b) => b - a)
})

const filteredPeriods = computed(() => {
  let filtered = payrollPeriods.value.filter(period => period.year === selectedYear.value)

  if (selectedMonth.value) {
    filtered = filtered.filter(period => period.month === Number(selectedMonth.value))
  }

  return filtered.sort((a, b) => b.month - a.month)
})

const selectedPeriod = computed(() => {
  return payrollPeriods.value.find(period => period.id === selectedPeriodId.value)
})

const periodPayrolls = computed(() => {
  if (!selectedPeriodId.value) return []
  return payrolls.value.filter(payroll => payroll.payroll_period_id === selectedPeriodId.value)
})

const filteredPayrolls = computed(() => {
  let filtered = periodPayrolls.value

  // Filter by search term
  if (searchTerm.value) {
    const term = searchTerm.value.toLowerCase()
    filtered = filtered.filter(payroll =>
      payroll.payroll_number.toLowerCase().includes(term) ||
      payroll.description?.toLowerCase().includes(term)
    )
  }

  // Filter by status
  if (statusFilter.value) {
    filtered = filtered.filter(payroll => payroll.status === statusFilter.value)
  }

  return filtered.sort((a, b) => new Date(b.created_at || '').getTime() - new Date(a.created_at || '').getTime())
})

const totalEmployees = computed(() => {
  return periodPayrolls.value.reduce((sum, payroll) => sum + payroll.total_employees, 0)
})

const totalGrossAmount = computed(() => {
  return periodPayrolls.value.reduce((sum, payroll) => sum + payroll.total_gross_amount, 0)
})

const totalNetAmount = computed(() => {
  return periodPayrolls.value.reduce((sum, payroll) => sum + payroll.total_net_amount, 0)
})

// Chart data
const statusChartSeries = computed(() => {
  const statusCounts = {
    DRAFT: 0,
    CALCULATED: 0,
    APPROVED: 0,
    PAID: 0,
    CANCELLED: 0
  }

  // Get last 6 months of data from all payrolls
  const currentDate = new Date()
  const sixMonthsAgo = new Date(currentDate.getFullYear(), currentDate.getMonth() - 5, 1)

  // Filter payrolls from last 6 months
  const recentPayrolls = allPayrollsForTrend.value.filter(payroll => {
    if (!payroll.payroll_periods) return false

    const payrollDate = new Date(payroll.payroll_periods.year, payroll.payroll_periods.month - 1, 1)
    return payrollDate >= sixMonthsAgo
  })

  // Count statuses from recent payrolls
  recentPayrolls.forEach(payroll => {
    if (payroll.status && statusCounts.hasOwnProperty(payroll.status)) {
      statusCounts[payroll.status as keyof typeof statusCounts]++
    }
  })

  return Object.values(statusCounts)
})

const statusChartOptions = computed(() => ({
  chart: {
    type: 'donut'
  },
  labels: ['Borrador', 'Calculada', 'Aprobada', 'Pagada', 'Cancelada'],
  colors: ['#6B7280', '#3B82F6', '#10B981', '#8B5CF6', '#EF4444'],
  legend: {
    position: 'bottom'
  },
  responsive: [{
    breakpoint: 480,
    options: {
      chart: {
        width: 200
      },
      legend: {
        position: 'bottom'
      }
    }
  }]
}))

const trendChartSeries = computed(() => {
  // Get last 6 months of data from all payrolls
  const monthlyData = []
  const currentDate = new Date()

  for (let i = 5; i >= 0; i--) {
    const date = new Date(currentDate.getFullYear(), currentDate.getMonth() - i, 1)
    const year = date.getFullYear()
    const month = date.getMonth() + 1

    // Filter all payrolls for this specific month/year
    const monthPayrolls = allPayrollsForTrend.value.filter(payroll => {
      return payroll.payroll_periods &&
             payroll.payroll_periods.year === year &&
             payroll.payroll_periods.month === month
    })

    const totalNet = monthPayrolls.reduce((sum, payroll) => sum + payroll.total_net_amount, 0)

    monthlyData.push({
      x: `${months[month - 1]} ${year}`,
      y: totalNet
    })
  }

  return [{
    name: 'Total Neto',
    data: monthlyData
  }]
})

const trendChartOptions = computed(() => ({
  chart: {
    type: 'line',
    toolbar: {
      show: false
    }
  },
  stroke: {
    curve: 'smooth',
    width: 3
  },
  colors: ['#6366F1'],
  xaxis: {
    type: 'category'
  },
  yaxis: {
    labels: {
      formatter: (value: number) => `S/ ${formatCurrency(value)}`
    }
  },
  tooltip: {
    y: {
      formatter: (value: number) => `S/ ${formatCurrency(value)}`
    }
  }
}))

// Methods
function formatCurrency(amount: number): string {
  return new Intl.NumberFormat('es-PE', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2
  }).format(amount)
}

function formatDate(dateString: string | null): string {
  if (!dateString) return 'N/A'
  return new Date(dateString).toLocaleDateString('es-PE', {
    year: 'numeric',
    month: 'short',
    day: 'numeric'
  })
}

function getStatusClasses(status: string): string {
  switch (status) {
    case 'DRAFT':
      return 'bg-gray-100 text-gray-800'
    case 'CALCULATED':
      return 'bg-blue-100 text-blue-800'
    case 'APPROVED':
      return 'bg-green-100 text-green-800'
    case 'PAID':
      return 'bg-purple-100 text-purple-800'
    case 'CANCELLED':
      return 'bg-red-100 text-red-800'
    default:
      return 'bg-gray-100 text-gray-800'
  }
}

function getStatusText(status: string): string {
  switch (status) {
    case 'DRAFT':
      return 'Borrador'
    case 'CALCULATED':
      return 'Calculada'
    case 'APPROVED':
      return 'Aprobada'
    case 'PAID':
      return 'Pagada'
    case 'CANCELLED':
      return 'Cancelada'
    default:
      return 'Sin estado'
  }
}

async function filterPeriods() {
  // This method is called when year or month changes
  // Reset period selection when filters change
  selectedPeriodId.value = ''
}

async function loadPayrollsForPeriod() {
  if (!selectedPeriodId.value) return

  loading.value = true
  try {
    await payrollStore.fetchPayrolls(selectedPeriodId.value)
  } finally {
    loading.value = false
  }
}

function viewPayroll(payroll: any) {
  selectedPayroll.value = payroll
  showDetailModal.value = true
}

async function calculatePayroll(payroll: any) {
  loading.value = true
  try {
    const success = await payrollStore.calculatePayroll(payroll.id)
    if (success) {
      await loadPayrollsForPeriod()
      await loadTrendData() // Update trend data
    }
  } finally {
    loading.value = false
  }
}

async function approvePayroll(payroll: any) {
  loading.value = true
  try {
    const success = await payrollStore.approvePayroll(payroll.id)
    if (success) {
      await loadPayrollsForPeriod()
    }
  } finally {
    loading.value = false
  }
}

async function markAsPaid(payroll: any) {
  loading.value = true
  try {
    const success = await payrollStore.markPayrollAsPaid(payroll.id)
    if (success) {
      await loadPayrollsForPeriod()
    }
  } finally {
    loading.value = false
  }
}

async function duplicatePayroll(payroll: any) {
  if (!selectedPeriodId.value) return

  loading.value = true
  try {
    const newPayroll = await payrollStore.duplicatePayroll(payroll.id, selectedPeriodId.value)
    if (newPayroll) {
      await loadPayrollsForPeriod()
    }
  } finally {
    loading.value = false
  }
}

async function deletePayroll(payroll: any) {
  if (!confirm('¿Estás seguro de que deseas eliminar esta planilla?')) return

  loading.value = true
  try {
    const success = await payrollStore.deletePayroll(payroll.id)
    if (success) {
      await loadPayrollsForPeriod()
    }
  } finally {
    loading.value = false
  }
}

async function exportToExcel(payroll: any) {
  try {
    loading.value = true

    // Get payroll calculations
    await payrollStore.fetchPayrollCalculations(payroll.id)
    const calculations = payrollStore.payrollCalculations

    // Prepare export data
    const exportData = {
      payroll: {
        payroll_number: payroll.payroll_number,
        description: payroll.description,
        period_name: payroll.payroll_periods?.period_name || '',
        total_employees: payroll.total_employees,
        total_gross_amount: payroll.total_gross_amount,
        total_net_amount: payroll.total_net_amount,
        total_deductions: payroll.total_deductions,
        total_employer_contributions: payroll.total_employer_contributions,
        status: payroll.status,
        created_at: payroll.created_at
      },
      calculations: calculations.map(calc => ({
        employee_name: calc.employees?.full_name || '',
        document_number: calc.employees?.document_number || '',
        regime: calc.labor_regimes?.abbreviated_name || '',
        basic_salary: calc.basic_salary_amount,
        family_allowance: calc.family_allowance_amount,
        overtime: calc.overtime_amount,
        bonuses: calc.bonuses_amount,
        gross_salary: calc.gross_salary,
        pension_deduction: calc.pension_deduction,
        health_deduction: calc.health_deduction,
        income_tax: calc.income_tax_deduction,
        other_deductions: calc.other_deductions,
        total_deductions: calc.total_deductions,
        net_salary: calc.net_salary,
        essalud_contribution: calc.essalud_contribution,
        total_employer_contributions: calc.total_employer_contributions
      }))
    }

    // Import and use export function
    const { exportPayrollToExcel } = await import('@/utils/exportUtils')
    exportPayrollToExcel(exportData)
  } catch (error) {
    console.error('Error exporting to Excel:', error)
    alert('Error al exportar a Excel')
  } finally {
    loading.value = false
  }
}

async function exportToPDF(payroll: any) {
  try {
    loading.value = true

    // Get payroll calculations
    await payrollStore.fetchPayrollCalculations(payroll.id)
    const calculations = payrollStore.payrollCalculations

    // Prepare export data
    const exportData = {
      payroll: {
        payroll_number: payroll.payroll_number,
        description: payroll.description,
        period_name: payroll.payroll_periods?.period_name || '',
        total_employees: payroll.total_employees,
        total_gross_amount: payroll.total_gross_amount,
        total_net_amount: payroll.total_net_amount,
        total_deductions: payroll.total_deductions,
        total_employer_contributions: payroll.total_employer_contributions,
        status: payroll.status,
        created_at: payroll.created_at
      },
      calculations: calculations.map(calc => ({
        employee_name: calc.employees?.full_name || '',
        document_number: calc.employees?.document_number || '',
        regime: calc.labor_regimes?.abbreviated_name || '',
        basic_salary: calc.basic_salary_amount,
        family_allowance: calc.family_allowance_amount,
        overtime: calc.overtime_amount,
        bonuses: calc.bonuses_amount,
        gross_salary: calc.gross_salary,
        pension_deduction: calc.pension_deduction,
        health_deduction: calc.health_deduction,
        income_tax: calc.income_tax_deduction,
        other_deductions: calc.other_deductions,
        total_deductions: calc.total_deductions,
        net_salary: calc.net_salary,
        essalud_contribution: calc.essalud_contribution,
        total_employer_contributions: calc.total_employer_contributions
      }))
    }

    // Import and use export function
    const { exportPayrollToPDF } = await import('@/utils/exportUtils')
    exportPayrollToPDF(exportData)
  } catch (error) {
    console.error('Error exporting to PDF:', error)
    alert('Error al exportar a PDF')
  } finally {
    loading.value = false
  }
}

function handlePeriodCreated(period: any) {
  showCreatePeriodModal.value = false
  selectedYear.value = period.year
  selectedMonth.value = period.month
  selectedPeriodId.value = period.id
  payrollStore.fetchPayrollPeriods()
}

function handlePayrollCreated(payroll: any) {
  showCreatePayrollModal.value = false
  loadPayrollsForPeriod()
  // Refresh trend data when new payroll is created
  loadTrendData()
}

function handlePayrollUpdated() {
  loadPayrollsForPeriod()
}

// Watch for period changes
watch(selectedPeriodId, (newPeriodId) => {
  if (newPeriodId) {
    loadPayrollsForPeriod()
  }
})

// Initialize
onMounted(async () => {
  await payrollStore.fetchPayrollPeriods()

  // Load trend data for charts
  await loadTrendData()

  // Auto-select current period if available
  const currentPeriod = payrollStore.currentPeriod
  if (currentPeriod) {
    selectedYear.value = currentPeriod.year
    selectedMonth.value = currentPeriod.month
    selectedPeriodId.value = currentPeriod.id
  }
})
</script>
