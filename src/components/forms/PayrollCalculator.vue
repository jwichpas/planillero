<template>
  <div class="bg-white shadow rounded-lg">
    <!-- Header -->
    <div class="px-6 py-4 border-b border-gray-200">
      <div class="flex items-center justify-between">
        <div>
          <h3 class="text-lg font-medium text-gray-900">Calculadora de Planilla</h3>
          <p class="mt-1 text-sm text-gray-500">
            {{ payroll?.payroll_periods?.period_name || 'Seleccionar período' }}
          </p>
        </div>
        <div class="flex items-center space-x-3">
          <span
            class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium"
            :class="statusClasses"
          >
            {{ statusText }}
          </span>
          <button
            v-if="payroll?.status === 'DRAFT'"
            @click="calculatePayroll"
            :disabled="loading || calculating"
            class="inline-flex items-center px-4 py-2 border border-transparent text-sm font-medium rounded-md text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500 disabled:opacity-50"
          >
            <Calculator class="w-4 h-4 mr-2" />
            {{ calculating ? 'Calculando...' : 'Calcular Planilla' }}
          </button>
        </div>
      </div>
    </div>

    <!-- Summary Cards -->
    <div class="p-6">
      <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6 mb-8">
        <div class="bg-blue-50 rounded-lg p-4">
          <div class="flex items-center">
            <Users class="w-8 h-8 text-blue-600" />
            <div class="ml-4">
              <p class="text-sm font-medium text-blue-600">Empleados</p>
              <p class="text-2xl font-bold text-blue-900">{{ payroll?.total_employees || 0 }}</p>
            </div>
          </div>
        </div>

        <div class="bg-green-50 rounded-lg p-4">
          <div class="flex items-center">
            <DollarSign class="w-8 h-8 text-green-600" />
            <div class="ml-4">
              <p class="text-sm font-medium text-green-600">Total Bruto</p>
              <p class="text-2xl font-bold text-green-900">
                S/ {{ formatCurrency(payroll?.total_gross_amount || 0) }}
              </p>
            </div>
          </div>
        </div>

        <div class="bg-red-50 rounded-lg p-4">
          <div class="flex items-center">
            <Minus class="w-8 h-8 text-red-600" />
            <div class="ml-4">
              <p class="text-sm font-medium text-red-600">Descuentos</p>
              <p class="text-2xl font-bold text-red-900">
                S/ {{ formatCurrency(payroll?.total_deductions || 0) }}
              </p>
            </div>
          </div>
        </div>

        <div class="bg-purple-50 rounded-lg p-4">
          <div class="flex items-center">
            <TrendingUp class="w-8 h-8 text-purple-600" />
            <div class="ml-4">
              <p class="text-sm font-medium text-purple-600">Total Neto</p>
              <p class="text-2xl font-bold text-purple-900">
                S/ {{ formatCurrency(payroll?.total_net_amount || 0) }}
              </p>
            </div>
          </div>
        </div>
      </div>

      <!-- Employer Contributions -->
      <div class="bg-gray-50 rounded-lg p-4 mb-8">
        <h4 class="text-sm font-medium text-gray-900 mb-3">Contribuciones del Empleador</h4>
        <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
          <div class="text-center">
            <p class="text-sm text-gray-600">EsSalud (9%)</p>
            <p class="text-lg font-semibold text-gray-900">
              S/ {{ formatCurrency(summary?.totalEssaludContribution || 0) }}
            </p>
          </div>
          <div class="text-center">
            <p class="text-sm text-gray-600">SCTR</p>
            <p class="text-lg font-semibold text-gray-900">
              S/ {{ formatCurrency(summary?.totalSctrContribution || 0) }}
            </p>
          </div>
          <div class="text-center">
            <p class="text-sm text-gray-600">Total Contribuciones</p>
            <p class="text-lg font-semibold text-indigo-600">
              S/ {{ formatCurrency(payroll?.total_employer_contributions || 0) }}
            </p>
          </div>
        </div>
      </div>

      <!-- Employee Calculations Table -->
      <div v-if="calculations.length > 0" class="overflow-hidden">
        <h4 class="text-lg font-medium text-gray-900 mb-4">Cálculos por Empleado</h4>

        <!-- Search and Filters -->
        <div class="mb-4 flex flex-col sm:flex-row gap-4">
          <div class="flex-1">
            <div class="relative">
              <Search class="absolute left-3 top-1/2 transform -translate-y-1/2 text-gray-400 w-4 h-4" />
              <input
                v-model="searchTerm"
                type="text"
                placeholder="Buscar empleado..."
                class="pl-10 pr-4 py-2 w-full border border-gray-300 rounded-md focus:ring-indigo-500 focus:border-indigo-500"
              />
            </div>
          </div>
          <div class="flex gap-2">
            <select
              v-model="selectedRegime"
              class="border border-gray-300 rounded-md px-3 py-2 focus:ring-indigo-500 focus:border-indigo-500"
            >
              <option value="">Todos los regímenes</option>
              <option v-for="regime in uniqueRegimes" :key="regime.id" :value="regime.id">
                {{ regime.abbreviated_name }}
              </option>
            </select>
          </div>
        </div>

        <!-- Table -->
        <div class="overflow-x-auto">
          <table class="min-w-full divide-y divide-gray-200">
            <thead class="bg-gray-50">
              <tr>
                <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Empleado
                </th>
                <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Régimen
                </th>
                <th class="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Básico
                </th>
                <th class="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Asig. Familiar
                </th>
                <th class="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">
                  H. Extras
                </th>
                <th class="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Total Bruto
                </th>
                <th class="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Descuentos
                </th>
                <th class="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Total Neto
                </th>
                <th class="px-6 py-3 text-right text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Contrib. Empleador
                </th>
                <th class="px-6 py-3 text-center text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Acciones
                </th>
              </tr>
            </thead>
            <tbody class="bg-white divide-y divide-gray-200">
              <tr
                v-for="calculation in paginatedCalculations"
                :key="calculation.id"
                class="hover:bg-gray-50"
              >
                <td class="px-6 py-4 whitespace-nowrap">
                  <div class="flex items-center">
                    <div>
                      <div class="text-sm font-medium text-gray-900">
                        {{ calculation.employees?.full_name }}
                      </div>
                      <div class="text-sm text-gray-500">
                        {{ calculation.employees?.document_number }}
                      </div>
                    </div>
                  </div>
                </td>
                <td class="px-6 py-4 whitespace-nowrap">
                  <span class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium bg-blue-100 text-blue-800">
                    {{ calculation.labor_regimes?.abbreviated_name }}
                  </span>
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-right text-sm text-gray-900">
                  S/ {{ formatCurrency(calculation.basic_salary_amount) }}
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-right text-sm text-gray-900">
                  S/ {{ formatCurrency(calculation.family_allowance_amount) }}
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-right text-sm text-gray-900">
                  S/ {{ formatCurrency(calculation.overtime_amount) }}
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-right text-sm font-medium text-gray-900">
                  S/ {{ formatCurrency(calculation.gross_salary) }}
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-right text-sm text-red-600">
                  S/ {{ formatCurrency(calculation.total_deductions) }}
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-right text-sm font-medium text-green-600">
                  S/ {{ formatCurrency(calculation.net_salary) }}
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-right text-sm text-gray-900">
                  S/ {{ formatCurrency(calculation.total_employer_contributions) }}
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-center text-sm font-medium">
                  <button
                    @click="showCalculationDetail(calculation)"
                    class="text-indigo-600 hover:text-indigo-900"
                  >
                    <Eye class="w-4 h-4" />
                  </button>
                </td>
              </tr>
            </tbody>
          </table>
        </div>

        <!-- Pagination -->
        <div v-if="filteredCalculations.length > itemsPerPage" class="mt-6 flex items-center justify-between">
          <div class="text-sm text-gray-700">
            Mostrando {{ startIndex + 1 }} a {{ Math.min(endIndex, filteredCalculations.length) }} de {{ filteredCalculations.length }} empleados
          </div>
          <div class="flex space-x-2">
            <button
              @click="previousPage"
              :disabled="currentPage === 1"
              class="px-3 py-1 border border-gray-300 rounded-md text-sm disabled:opacity-50 disabled:cursor-not-allowed"
            >
              Anterior
            </button>
            <button
              @click="nextPage"
              :disabled="currentPage >= totalPages"
              class="px-3 py-1 border border-gray-300 rounded-md text-sm disabled:opacity-50 disabled:cursor-not-allowed"
            >
              Siguiente
            </button>
          </div>
        </div>
      </div>

      <!-- Empty State -->
      <div v-else-if="!loading && payroll?.status !== 'DRAFT'" class="text-center py-12">
        <Calculator class="mx-auto h-12 w-12 text-gray-400" />
        <h3 class="mt-2 text-sm font-medium text-gray-900">No hay cálculos disponibles</h3>
        <p class="mt-1 text-sm text-gray-500">
          Los cálculos aparecerán aquí una vez que se procese la planilla.
        </p>
      </div>

      <!-- Draft State -->
      <div v-else-if="payroll?.status === 'DRAFT'" class="text-center py-12">
        <Calculator class="mx-auto h-12 w-12 text-gray-400" />
        <h3 class="mt-2 text-sm font-medium text-gray-900">Planilla en borrador</h3>
        <p class="mt-1 text-sm text-gray-500">
          Haz clic en "Calcular Planilla" para procesar los cálculos de todos los empleados.
        </p>
      </div>
    </div>

    <!-- Calculation Detail Modal -->
    <TransitionRoot as="template" :show="showDetailModal">
      <Dialog as="div" class="relative z-10" @close="showDetailModal = false">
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
              <DialogPanel class="relative transform overflow-hidden rounded-lg bg-white px-4 pb-4 pt-5 text-left shadow-xl transition-all sm:my-8 sm:w-full sm:max-w-4xl sm:p-6">
                <div class="absolute right-0 top-0 pr-4 pt-4">
                  <button
                    type="button"
                    class="rounded-md bg-white text-gray-400 hover:text-gray-500"
                    @click="showDetailModal = false"
                  >
                    <X class="h-6 w-6" />
                  </button>
                </div>

                <div v-if="selectedCalculation">
                  <div class="sm:flex sm:items-start">
                    <div class="w-full">
                      <DialogTitle as="h3" class="text-lg font-semibold leading-6 text-gray-900">
                        Detalle de Cálculo - {{ selectedCalculation.employees?.full_name }}
                      </DialogTitle>

                      <div class="mt-6 grid grid-cols-1 md:grid-cols-2 gap-6">
                        <!-- Income Section -->
                        <div class="bg-green-50 rounded-lg p-4">
                          <h4 class="text-sm font-medium text-green-800 mb-3">Ingresos</h4>
                          <div class="space-y-2">
                            <div class="flex justify-between text-sm">
                              <span class="text-gray-600">Salario Básico:</span>
                              <span class="font-medium">S/ {{ formatCurrency(selectedCalculation.basic_salary_amount) }}</span>
                            </div>
                            <div class="flex justify-between text-sm">
                              <span class="text-gray-600">Asignación Familiar:</span>
                              <span class="font-medium">S/ {{ formatCurrency(selectedCalculation.family_allowance_amount) }}</span>
                            </div>
                            <div class="flex justify-between text-sm">
                              <span class="text-gray-600">Horas Extras:</span>
                              <span class="font-medium">S/ {{ formatCurrency(selectedCalculation.overtime_amount) }}</span>
                            </div>
                            <div class="flex justify-between text-sm">
                              <span class="text-gray-600">Bonificaciones:</span>
                              <span class="font-medium">S/ {{ formatCurrency(selectedCalculation.bonuses_amount) }}</span>
                            </div>
                            <div class="flex justify-between text-sm">
                              <span class="text-gray-600">Otros Ingresos:</span>
                              <span class="font-medium">S/ {{ formatCurrency(selectedCalculation.other_income_amount) }}</span>
                            </div>
                            <div class="border-t border-green-200 pt-2">
                              <div class="flex justify-between text-sm font-semibold">
                                <span class="text-green-800">Total Bruto:</span>
                                <span class="text-green-800">S/ {{ formatCurrency(selectedCalculation.gross_salary) }}</span>
                              </div>
                            </div>
                          </div>
                        </div>

                        <!-- Deductions Section -->
                        <div class="bg-red-50 rounded-lg p-4">
                          <h4 class="text-sm font-medium text-red-800 mb-3">Descuentos</h4>
                          <div class="space-y-2">
                            <div class="flex justify-between text-sm">
                              <span class="text-gray-600">Sistema de Pensiones:</span>
                              <span class="font-medium">S/ {{ formatCurrency(selectedCalculation.pension_deduction) }}</span>
                            </div>
                            <div class="flex justify-between text-sm">
                              <span class="text-gray-600">Seguro de Salud:</span>
                              <span class="font-medium">S/ {{ formatCurrency(selectedCalculation.health_deduction) }}</span>
                            </div>
                            <div class="flex justify-between text-sm">
                              <span class="text-gray-600">Impuesto a la Renta:</span>
                              <span class="font-medium">S/ {{ formatCurrency(selectedCalculation.income_tax_deduction) }}</span>
                            </div>
                            <div class="flex justify-between text-sm">
                              <span class="text-gray-600">Descuento por Faltas:</span>
                              <span class="font-medium">S/ {{ formatCurrency(selectedCalculation.absence_deduction) }}</span>
                            </div>
                            <div class="flex justify-between text-sm">
                              <span class="text-gray-600">Descuento por Tardanzas:</span>
                              <span class="font-medium">S/ {{ formatCurrency(selectedCalculation.late_deduction) }}</span>
                            </div>
                            <div class="flex justify-between text-sm">
                              <span class="text-gray-600">Adelantos:</span>
                              <span class="font-medium">S/ {{ formatCurrency(selectedCalculation.advance_deduction) }}</span>
                            </div>
                            <div class="flex justify-between text-sm">
                              <span class="text-gray-600">Otros Descuentos:</span>
                              <span class="font-medium">S/ {{ formatCurrency(selectedCalculation.other_deductions) }}</span>
                            </div>
                            <div class="border-t border-red-200 pt-2">
                              <div class="flex justify-between text-sm font-semibold">
                                <span class="text-red-800">Total Descuentos:</span>
                                <span class="text-red-800">S/ {{ formatCurrency(selectedCalculation.total_deductions) }}</span>
                              </div>
                            </div>
                          </div>
                        </div>

                        <!-- Net Salary -->
                        <div class="md:col-span-2 bg-blue-50 rounded-lg p-4">
                          <div class="flex justify-between items-center">
                            <h4 class="text-lg font-medium text-blue-800">Salario Neto</h4>
                            <span class="text-2xl font-bold text-blue-900">
                              S/ {{ formatCurrency(selectedCalculation.net_salary) }}
                            </span>
                          </div>
                        </div>

                        <!-- Employer Contributions -->
                        <div class="md:col-span-2 bg-gray-50 rounded-lg p-4">
                          <h4 class="text-sm font-medium text-gray-800 mb-3">Contribuciones del Empleador</h4>
                          <div class="grid grid-cols-2 md:grid-cols-4 gap-4">
                            <div class="text-center">
                              <p class="text-xs text-gray-600">EsSalud</p>
                              <p class="text-sm font-semibold">S/ {{ formatCurrency(selectedCalculation.essalud_contribution) }}</p>
                            </div>
                            <div class="text-center">
                              <p class="text-xs text-gray-600">SCTR</p>
                              <p class="text-sm font-semibold">S/ {{ formatCurrency(selectedCalculation.sctr_contribution) }}</p>
                            </div>
                            <div class="text-center">
                              <p class="text-xs text-gray-600">SENATI</p>
                              <p class="text-sm font-semibold">S/ {{ formatCurrency(selectedCalculation.senati_contribution) }}</p>
                            </div>
                            <div class="text-center">
                              <p class="text-xs text-gray-600">SENCICO</p>
                              <p class="text-sm font-semibold">S/ {{ formatCurrency(selectedCalculation.sencico_contribution) }}</p>
                            </div>
                          </div>
                          <div class="mt-3 pt-3 border-t border-gray-200">
                            <div class="flex justify-between">
                              <span class="text-sm font-medium text-gray-800">Total Contribuciones:</span>
                              <span class="text-sm font-bold text-gray-900">
                                S/ {{ formatCurrency(selectedCalculation.total_employer_contributions) }}
                              </span>
                            </div>
                          </div>
                        </div>

                        <!-- Payroll Items -->
                        <div v-if="selectedCalculation.payroll_items?.length" class="md:col-span-2">
                          <h4 class="text-sm font-medium text-gray-800 mb-3">Conceptos Detallados</h4>
                          <div class="overflow-x-auto">
                            <table class="min-w-full divide-y divide-gray-200">
                              <thead class="bg-gray-50">
                                <tr>
                                  <th class="px-3 py-2 text-left text-xs font-medium text-gray-500 uppercase">Código</th>
                                  <th class="px-3 py-2 text-left text-xs font-medium text-gray-500 uppercase">Concepto</th>
                                  <th class="px-3 py-2 text-left text-xs font-medium text-gray-500 uppercase">Tipo</th>
                                  <th class="px-3 py-2 text-right text-xs font-medium text-gray-500 uppercase">Monto</th>
                                </tr>
                              </thead>
                              <tbody class="divide-y divide-gray-200">
                                <tr v-for="item in selectedCalculation.payroll_items" :key="item.id">
                                  <td class="px-3 py-2 text-xs text-gray-900">{{ item.concept_code }}</td>
                                  <td class="px-3 py-2 text-xs text-gray-900">{{ item.concept_name }}</td>
                                  <td class="px-3 py-2 text-xs">
                                    <span
                                      class="inline-flex items-center px-2 py-0.5 rounded text-xs font-medium"
                                      :class="item.concept_type === 'INCOME' ? 'bg-green-100 text-green-800' : 'bg-red-100 text-red-800'"
                                    >
                                      {{ item.concept_type === 'INCOME' ? 'Ingreso' : 'Descuento' }}
                                    </span>
                                  </td>
                                  <td class="px-3 py-2 text-xs text-right font-medium">
                                    S/ {{ formatCurrency(item.paid_amount) }}
                                  </td>
                                </tr>
                              </tbody>
                            </table>
                          </div>
                        </div>
                      </div>
                    </div>
                  </div>
                </div>
              </DialogPanel>
            </TransitionChild>
          </div>
        </div>
      </Dialog>
    </TransitionRoot>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, watch, onMounted } from 'vue'
import { usePayrollStore } from '@/stores/payroll'
import {
  Calculator,
  Users,
  DollarSign,
  Minus,
  TrendingUp,
  Search,
  Eye,
  X
} from 'lucide-vue-next'
import {
  Dialog,
  DialogPanel,
  DialogTitle,
  TransitionChild,
  TransitionRoot
} from '@headlessui/vue'

// Props
interface Props {
  payrollId: string
}

const props = defineProps<Props>()

// Store
const payrollStore = usePayrollStore()

// State
const loading = ref(false)
const calculating = ref(false)
const searchTerm = ref('')
const selectedRegime = ref('')
const currentPage = ref(1)
const itemsPerPage = ref(10)
const showDetailModal = ref(false)
const selectedCalculation = ref<any>(null)
const summary = ref<any>(null)

// Computed
const payroll = computed(() => payrollStore.currentPayroll)
const calculations = computed(() => payrollStore.payrollCalculations)

const statusClasses = computed(() => {
  const status = payroll.value?.status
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
})

const statusText = computed(() => {
  const status = payroll.value?.status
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
})

const uniqueRegimes = computed(() => {
  const regimes = new Map()
  calculations.value.forEach(calc => {
    if (calc.labor_regimes) {
      regimes.set(calc.labor_regimes.id, calc.labor_regimes)
    }
  })
  return Array.from(regimes.values())
})

const filteredCalculations = computed(() => {
  let filtered = calculations.value

  // Filter by search term
  if (searchTerm.value) {
    const term = searchTerm.value.toLowerCase()
    filtered = filtered.filter(calc =>
      calc.employees?.full_name?.toLowerCase().includes(term) ||
      calc.employees?.document_number?.includes(term)
    )
  }

  // Filter by regime
  if (selectedRegime.value) {
    filtered = filtered.filter(calc => calc.employee_labor_regime_id === selectedRegime.value)
  }

  return filtered
})

const paginatedCalculations = computed(() => {
  const start = (currentPage.value - 1) * itemsPerPage.value
  const end = start + itemsPerPage.value
  return filteredCalculations.value.slice(start, end)
})

const totalPages = computed(() => Math.ceil(filteredCalculations.value.length / itemsPerPage.value))
const startIndex = computed(() => (currentPage.value - 1) * itemsPerPage.value)
const endIndex = computed(() => startIndex.value + itemsPerPage.value)

// Methods
function formatCurrency(amount: number): string {
  return new Intl.NumberFormat('es-PE', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2
  }).format(amount)
}

async function calculatePayroll() {
  if (!props.payrollId) return

  calculating.value = true
  try {
    const success = await payrollStore.calculatePayroll(props.payrollId)
    if (success) {
      await loadCalculations()
      await loadSummary()
    }
  } finally {
    calculating.value = false
  }
}

async function loadCalculations() {
  if (!props.payrollId) return

  loading.value = true
  try {
    await payrollStore.fetchPayrollCalculations(props.payrollId)
  } finally {
    loading.value = false
  }
}

async function loadSummary() {
  if (!props.payrollId) return

  try {
    summary.value = await payrollStore.getPayrollSummary(props.payrollId)
  } catch (error) {
    console.error('Error loading summary:', error)
  }
}

function showCalculationDetail(calculation: any) {
  selectedCalculation.value = calculation
  showDetailModal.value = true
}

function previousPage() {
  if (currentPage.value > 1) {
    currentPage.value--
  }
}

function nextPage() {
  if (currentPage.value < totalPages.value) {
    currentPage.value++
  }
}

// Watch for payroll changes
watch(() => props.payrollId, async (newId) => {
  if (newId) {
    await payrollStore.getPayrollById(newId)
    if (payroll.value?.status !== 'DRAFT') {
      await loadCalculations()
      await loadSummary()
    }
  }
}, { immediate: true })

// Reset pagination when filters change
watch([searchTerm, selectedRegime], () => {
  currentPage.value = 1
})

onMounted(async () => {
  if (props.payrollId) {
    await payrollStore.getPayrollById(props.payrollId)
    if (payroll.value?.status !== 'DRAFT') {
      await loadCalculations()
      await loadSummary()
    }
  }
})
</script>
