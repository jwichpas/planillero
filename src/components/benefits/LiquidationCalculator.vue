<template>
  <div class="space-y-6">
    <!-- Header -->
    <div class="bg-white shadow rounded-lg p-6">
      <div class="flex items-center justify-between">
        <div>
          <h2 class="text-lg font-medium text-gray-900">Liquidaciones de Beneficios Sociales</h2>
          <p class="mt-1 text-sm text-gray-500">
            Cálculo de liquidaciones por cese de empleados según régimen laboral
          </p>
        </div>
        <button
          @click="showCalculationModal = true"
          class="inline-flex items-center px-4 py-2 border border-transparent text-sm font-medium rounded-md shadow-sm text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
        >
          <Calculator class="h-4 w-4 mr-2" />
          Nueva Liquidación
        </button>
      </div>
    </div>

    <!-- Filters -->
    <div class="bg-white shadow rounded-lg p-6">
      <div class="grid grid-cols-1 md:grid-cols-4 gap-4">
        <div>
          <label class="block text-sm font-medium text-gray-700">Empleado</label>
          <select
            v-model="filters.employeeId"
            @change="applyFilters"
            class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
          >
            <option value="">Todos los empleados</option>
            <option v-for="employee in employees" :key="employee.id" :value="employee.id">
              {{ employee.full_name }}
            </option>
          </select>
        </div>

        <div>
          <label class="block text-sm font-medium text-gray-700">Estado</label>
          <select
            v-model="filters.status"
            @change="applyFilters"
            class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
          >
            <option value="">Todos los estados</option>
            <option value="DRAFT">Borrador</option>
            <option value="CALCULATED">Calculado</option>
            <option value="APPROVED">Aprobado</option>
            <option value="PAID">Pagado</option>
            <option value="CANCELLED">Cancelado</option>
          </select>
        </div>

        <div>
          <label class="block text-sm font-medium text-gray-700">Fecha Desde</label>
          <input
            v-model="filters.terminationDateFrom"
            @change="applyFilters"
            type="date"
            class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
          />
        </div>

        <div>
          <label class="block text-sm font-medium text-gray-700">Fecha Hasta</label>
          <input
            v-model="filters.terminationDateTo"
            @change="applyFilters"
            type="date"
            class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
          />
        </div>
      </div>
    </div>

    <!-- Liquidations Table -->
    <div class="bg-white shadow rounded-lg overflow-hidden">
      <div class="px-6 py-4 border-b border-gray-200">
        <h3 class="text-lg font-medium text-gray-900">Liquidaciones Registradas</h3>
      </div>

      <div v-if="liquidationLoading" class="p-6">
        <div class="animate-pulse space-y-4">
          <div v-for="i in 3" :key="i" class="h-16 bg-gray-200 rounded"></div>
        </div>
      </div>

      <div v-else-if="liquidationError" class="p-6">
        <div class="text-center text-red-600">
          <AlertCircle class="mx-auto h-12 w-12 mb-4" />
          <p>{{ liquidationError }}</p>
          <button
            @click="loadLiquidations"
            class="mt-4 inline-flex items-center px-4 py-2 border border-transparent text-sm font-medium rounded-md text-indigo-600 bg-indigo-100 hover:bg-indigo-200"
          >
            Reintentar
          </button>
        </div>
      </div>

      <div v-else-if="liquidations.length === 0" class="p-6">
        <div class="text-center text-gray-500">
          <FileText class="mx-auto h-12 w-12 mb-4" />
          <p>No hay liquidaciones registradas</p>
          <p class="text-sm">Crea una nueva liquidación para comenzar</p>
        </div>
      </div>

      <div v-else class="overflow-x-auto">
        <table class="min-w-full divide-y divide-gray-200">
          <thead class="bg-gray-50">
            <tr>
              <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                Empleado
              </th>
              <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                Fecha Cese
              </th>
              <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                Motivo
              </th>
              <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                Total Beneficios
              </th>
              <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                Indemnización
              </th>
              <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                Total Liquidación
              </th>
              <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                Estado
              </th>
              <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                Acciones
              </th>
            </tr>
          </thead>
          <tbody class="bg-white divide-y divide-gray-200">
            <tr v-for="liquidation in liquidations" :key="liquidation.id" class="hover:bg-gray-50">
              <td class="px-6 py-4 whitespace-nowrap">
                <div class="flex items-center">
                  <div>
                    <div class="text-sm font-medium text-gray-900">
                      {{ liquidation.employees?.full_name }}
                    </div>
                    <div class="text-sm text-gray-500">
                      {{ liquidation.employees?.document_number }}
                    </div>
                  </div>
                </div>
              </td>
              <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
                {{ formatDate(liquidation.termination_date) }}
              </td>
              <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
                {{ getTerminationReasonLabel(liquidation.termination_reason) }}
              </td>
              <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
                {{ formatCurrency(liquidation.total_benefits) }}
              </td>
              <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
                {{ formatCurrency((liquidation as any).indemnification_amount || 0) }}
              </td>
              <td class="px-6 py-4 whitespace-nowrap text-sm font-medium text-gray-900">
                {{ formatCurrency((liquidation as any).total_amount) }}
              </td>
              <td class="px-6 py-4 whitespace-nowrap">
                <span
                  :class="[
                    'inline-flex px-2 py-1 text-xs font-semibold rounded-full',
                    getStatusColor(liquidation.status)
                  ]"
                >
                  {{ getStatusLabel(liquidation.status) }}
                </span>
              </td>
              <td class="px-6 py-4 whitespace-nowrap text-sm font-medium">
                <div class="flex items-center space-x-2">
                  <button
                    @click="viewLiquidation(liquidation)"
                    class="text-indigo-600 hover:text-indigo-900"
                    title="Ver detalles"
                  >
                    <Eye class="h-4 w-4" />
                  </button>
                  <button
                    v-if="liquidation.status === 'DRAFT'"
                    @click="editLiquidation(liquidation)"
                    class="text-blue-600 hover:text-blue-900"
                    title="Editar"
                  >
                    <Edit class="h-4 w-4" />
                  </button>
                  <button
                    v-if="liquidation.status === 'CALCULATED'"
                    @click="approveLiquidation(liquidation)"
                    class="text-green-600 hover:text-green-900"
                    title="Aprobar"
                  >
                    <Check class="h-4 w-4" />
                  </button>
                  <button
                    v-if="liquidation.status === 'APPROVED'"
                    @click="markAsPaid(liquidation)"
                    class="text-purple-600 hover:text-purple-900"
                    title="Marcar como pagado"
                  >
                    <CreditCard class="h-4 w-4" />
                  </button>
                  <button
                    v-if="['DRAFT', 'CALCULATED'].includes(liquidation.status)"
                    @click="deleteLiquidationConfirm(liquidation)"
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
    </div>

    <!-- Calculation Modal -->
    <LiquidationCalculationModal
      v-if="showCalculationModal"
      @close="showCalculationModal = false"
      @calculated="handleLiquidationCalculated"
    />

    <!-- Detail Modal -->
    <LiquidationDetailModal
      v-if="showDetailModal && selectedLiquidation"
      :liquidation="selectedLiquidation"
      @close="showDetailModal = false"
      @updated="handleLiquidationUpdated"
    />
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted, computed } from 'vue'
import {
  Calculator,
  AlertCircle,
  FileText,
  Eye,
  Edit,
  Check,
  CreditCard,
  Trash2
} from 'lucide-vue-next'
import { useBenefitsStore } from '@/stores/benefits'
import { useEmployeesStore } from '@/stores/employees'
import LiquidationCalculationModal from './LiquidationCalculationModal.vue'
import LiquidationDetailModal from './LiquidationDetailModal.vue'

// Stores
const benefitsStore = useBenefitsStore()
const employeesStore = useEmployeesStore()

// State
const showCalculationModal = ref(false)
const showDetailModal = ref(false)
const selectedLiquidation = ref<any>(null)

// Filters
const filters = ref({
  employeeId: '',
  status: '',
  terminationDateFrom: '',
  terminationDateTo: ''
})

// Computed
const liquidations = computed(() => benefitsStore.liquidations)
const liquidationLoading = computed(() => benefitsStore.liquidationLoading)
const liquidationError = computed(() => benefitsStore.liquidationError)
const employees = computed(() => employeesStore.employees)

// Methods
const loadLiquidations = async () => {
  await benefitsStore.fetchLiquidations(filters.value)
}

const applyFilters = () => {
  loadLiquidations()
}

const viewLiquidation = (liquidation: any) => {
  selectedLiquidation.value = liquidation
  showDetailModal.value = true
}

const editLiquidation = (liquidation: any) => {
  selectedLiquidation.value = liquidation
  showCalculationModal.value = true
}

const approveLiquidation = async (liquidation: any) => {
  if (confirm('¿Está seguro de aprobar esta liquidación?')) {
    try {
      await benefitsStore.updateLiquidationStatus(liquidation.id, 'APPROVED')
    } catch (error) {
      console.error('Error approving liquidation:', error)
    }
  }
}

const markAsPaid = async (liquidation: any) => {
  if (confirm('¿Está seguro de marcar esta liquidación como pagada?')) {
    try {
      await benefitsStore.updateLiquidationStatus(liquidation.id, 'PAID')
    } catch (error) {
      console.error('Error marking liquidation as paid:', error)
    }
  }
}

const deleteLiquidationConfirm = async (liquidation: unknown) => {
  if (confirm('¿Está seguro de eliminar esta liquidación? Esta acción no se puede deshacer.')) {
    try {
      await benefitsStore.deleteLiquidation(liquidation.id)
    } catch (error) {
      console.error('Error deleting liquidation:', error)
    }
  }
}

const handleLiquidationCalculated = () => {
  showCalculationModal.value = false
  loadLiquidations()
}

const handleLiquidationUpdated = () => {
  showDetailModal.value = false
  loadLiquidations()
}

// Utility functions
const formatDate = (dateString: string) => {
  if (!dateString) return '-'
  return new Date(dateString).toLocaleDateString('es-PE')
}

const formatCurrency = (amount: number) => {
  return new Intl.NumberFormat('es-PE', {
    style: 'currency',
    currency: 'PEN'
  }).format(amount)
}

const getStatusLabel = (status: string) => {
  const labels: Record<string, string> = {
    DRAFT: 'Borrador',
    CALCULATED: 'Calculado',
    APPROVED: 'Aprobado',
    PAID: 'Pagado',
    CANCELLED: 'Cancelado'
  }
  return labels[status] || status
}

const getStatusColor = (status: string) => {
  const colors: Record<string, string> = {
    DRAFT: 'bg-gray-100 text-gray-800',
    CALCULATED: 'bg-blue-100 text-blue-800',
    APPROVED: 'bg-green-100 text-green-800',
    PAID: 'bg-purple-100 text-purple-800',
    CANCELLED: 'bg-red-100 text-red-800'
  }
  return colors[status] || 'bg-gray-100 text-gray-800'
}

const getTerminationReasonLabel = (reason: string) => {
  const reasons: Record<string, string> = {
    RESIGNATION: 'Renuncia',
    DISMISSAL: 'Despido',
    MUTUAL_AGREEMENT: 'Mutuo acuerdo',
    CONTRACT_END: 'Fin de contrato',
    RETIREMENT: 'Jubilación',
    DEATH: 'Fallecimiento',
    DISABILITY: 'Incapacidad'
  }
  return reasons[reason] || reason
}

// Lifecycle
onMounted(async () => {
  await employeesStore.fetchEmployees()
  await loadLiquidations()
})
</script>
