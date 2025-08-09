<template>
  <div class="fixed inset-0 bg-gray-600 bg-opacity-50 overflow-y-auto h-full w-full z-50">
    <div class="relative top-10 mx-auto p-5 border w-11/12 max-w-6xl shadow-lg rounded-md bg-white">
      <!-- Header -->
      <div class="flex items-center justify-between pb-4 border-b">
        <div>
          <h3 class="text-lg font-medium text-gray-900">
            Detalle de Liquidación
          </h3>
          <p class="text-sm text-gray-500">
            {{ liquidation.employees?.full_name }} - {{ formatDate(liquidation.termination_date) }}
          </p>
        </div>
        <div class="flex items-center space-x-2">
          <button
            v-if="canExport"
            @click="exportLiquidation"
            class="inline-flex items-center px-3 py-2 border border-gray-300 shadow-sm text-sm leading-4 font-medium rounded-md text-gray-700 bg-white hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
          >
            <Download class="h-4 w-4 mr-2" />
            Exportar
          </button>
          <button
            @click="$emit('close')"
            class="text-gray-400 hover:text-gray-600"
          >
            <X class="h-6 w-6" />
          </button>
        </div>
      </div>

      <!-- Content -->
      <div class="mt-6 space-y-6">
        <!-- Employee and Termination Info -->
        <div class="grid grid-cols-1 lg:grid-cols-2 gap-6">
          <!-- Employee Information -->
          <div class="bg-gray-50 rounded-lg p-4">
            <h4 class="text-sm font-medium text-gray-900 mb-3">Información del Empleado</h4>
            <div class="space-y-2 text-sm">
              <div class="flex justify-between">
                <span class="text-gray-500">Nombre Completo:</span>
                <span class="font-medium">{{ liquidation.employees?.full_name }}</span>
              </div>
              <div class="flex justify-between">
                <span class="text-gray-500">Documento:</span>
                <span class="font-medium">{{ liquidation.employees?.document_number }}</span>
              </div>
              <div class="flex justify-between">
                <span class="text-gray-500">Fecha de Ingreso:</span>
                <span class="font-medium">{{ formatDate(liquidation.hire_date) }}</span>
              </div>
              <div class="flex justify-between">
                <span class="text-gray-500">Salario Básico:</span>
                <span class="font-medium">{{ formatCurrency(liquidation.basic_salary) }}</span>
              </div>
              <div class="flex justify-between">
                <span class="text-gray-500">Régimen Laboral:</span>
                <span class="font-medium">{{ liquidation.labor_regimes?.name }}</span>
              </div>
            </div>
          </div>

          <!-- Termination Information -->
          <div class="bg-gray-50 rounded-lg p-4">
            <h4 class="text-sm font-medium text-gray-900 mb-3">Información del Cese</h4>
            <div class="space-y-2 text-sm">
              <div class="flex justify-between">
                <span class="text-gray-500">Fecha de Cese:</span>
                <span class="font-medium">{{ formatDate(liquidation.termination_date) }}</span>
              </div>
              <div class="flex justify-between">
                <span class="text-gray-500">Motivo:</span>
                <span class="font-medium">{{ getTerminationReasonLabel(liquidation.termination_reason) }}</span>
              </div>
              <div class="flex justify-between">
                <span class="text-gray-500">Tiempo de Servicio:</span>
                <span class="font-medium">{{ formatServiceTime(liquidation.service_years, liquidation.service_months, liquidation.service_days) }}</span>
              </div>
              <div class="flex justify-between">
                <span class="text-gray-500">Estado:</span>
                <span
                  :class="[
                    'inline-flex px-2 py-1 text-xs font-semibold rounded-full',
                    getStatusColor(liquidation.status)
                  ]"
                >
                  {{ getStatusLabel(liquidation.status) }}
                </span>
              </div>
            </div>
          </div>
        </div>

        <!-- Benefits Breakdown -->
        <div class="bg-white border rounded-lg overflow-hidden">
          <div class="px-4 py-3 bg-gray-50 border-b">
            <h4 class="text-sm font-medium text-gray-900">Desglose de Beneficios Sociales</h4>
          </div>
          <div class="p-4">
            <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
              <!-- CTS -->
              <div class="text-center p-4 bg-blue-50 rounded-lg">
                <div class="text-2xl font-bold text-blue-600">
                  {{ formatCurrency(liquidation.cts_amount || 0) }}
                </div>
                <div class="text-sm text-gray-600">CTS Trunca</div>
                <div class="text-xs text-gray-500 mt-1">
                  {{ liquidation.cts_months || 0 }} meses
                </div>
              </div>

              <!-- Gratification -->
              <div class="text-center p-4 bg-green-50 rounded-lg">
                <div class="text-2xl font-bold text-green-600">
                  {{ formatCurrency(liquidation.gratification_amount || 0) }}
                </div>
                <div class="text-sm text-gray-600">Gratificación Trunca</div>
                <div class="text-xs text-gray-500 mt-1">
                  {{ liquidation.gratification_months || 0 }} meses
                </div>
              </div>

              <!-- Vacation -->
              <div class="text-center p-4 bg-yellow-50 rounded-lg">
                <div class="text-2xl font-bold text-yellow-600">
                  {{ formatCurrency(liquidation.vacation_amount || 0) }}
                </div>
                <div class="text-sm text-gray-600">Vacaciones Truncas</div>
                <div class="text-xs text-gray-500 mt-1">
                  {{ liquidation.vacation_days || 0 }} días
                </div>
              </div>

              <!-- Vacation Compensation -->
              <div class="text-center p-4 bg-purple-50 rounded-lg">
                <div class="text-2xl font-bold text-purple-600">
                  {{ formatCurrency(liquidation.vacation_compensation || 0) }}
                </div>
                <div class="text-sm text-gray-600">Compensación Vacacional</div>
                <div class="text-xs text-gray-500 mt-1">
                  {{ liquidation.vacation_compensation_days || 0 }} días
                </div>
              </div>
            </div>
          </div>
        </div>

        <!-- Indemnification and Totals -->
        <div class="grid grid-cols-1 lg:grid-cols-2 gap-6">
          <!-- Indemnification -->
          <div class="bg-white border rounded-lg overflow-hidden">
            <div class="px-4 py-3 bg-gray-50 border-b">
              <h4 class="text-sm font-medium text-gray-900">Indemnización</h4>
            </div>
            <div class="p-4 space-y-3">
              <div class="flex justify-between text-sm">
                <span class="text-gray-500">Días de Indemnización:</span>
                <span class="font-medium">{{ liquidation.indemnification_days || 0 }} días</span>
              </div>
              <div class="flex justify-between text-sm">
                <span class="text-gray-500">Remuneración Diaria:</span>
                <span class="font-medium">{{ formatCurrency((liquidation.basic_salary || 0) / 30) }}</span>
              </div>
              <div class="flex justify-between text-lg font-bold border-t pt-3">
                <span>Total Indemnización:</span>
                <span class="text-red-600">{{ formatCurrency(liquidation.indemnification_amount || 0) }}</span>
              </div>
            </div>
          </div>

          <!-- Summary -->
          <div class="bg-white border rounded-lg overflow-hidden">
            <div class="px-4 py-3 bg-gray-50 border-b">
              <h4 class="text-sm font-medium text-gray-900">Resumen de Liquidación</h4>
            </div>
            <div class="p-4 space-y-3">
              <div class="flex justify-between text-sm">
                <span class="text-gray-500">Total Beneficios:</span>
                <span class="font-medium">{{ formatCurrency(liquidation.total_benefits || 0) }}</span>
              </div>
              <div class="flex justify-between text-sm">
                <span class="text-gray-500">Indemnización:</span>
                <span class="font-medium">{{ formatCurrency(liquidation.indemnification_amount || 0) }}</span>
              </div>
              <div class="flex justify-between text-sm">
                <span class="text-gray-500">Descuentos:</span>
                <span class="font-medium text-red-600">-{{ formatCurrency(liquidation.total_deductions || 0) }}</span>
              </div>
              <div class="flex justify-between text-xl font-bold border-t pt-3">
                <span>Total a Pagar:</span>
                <span class="text-green-600">{{ formatCurrency(liquidation.total_amount || 0) }}</span>
              </div>
            </div>
          </div>
        </div>

        <!-- Detailed Items (if available) -->
        <div v-if="liquidationItems.length > 0" class="bg-white border rounded-lg overflow-hidden">
          <div class="px-4 py-3 bg-gray-50 border-b">
            <h4 class="text-sm font-medium text-gray-900">Detalle de Conceptos</h4>
          </div>
          <div class="overflow-x-auto">
            <table class="min-w-full divide-y divide-gray-200">
              <thead class="bg-gray-50">
                <tr>
                  <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                    Concepto
                  </th>
                  <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                    Tipo
                  </th>
                  <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                    Base de Cálculo
                  </th>
                  <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                    Cantidad/Días
                  </th>
                  <th class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                    Monto
                  </th>
                </tr>
              </thead>
              <tbody class="bg-white divide-y divide-gray-200">
                <tr v-for="item in liquidationItems" :key="item.id">
                  <td class="px-6 py-4 whitespace-nowrap text-sm font-medium text-gray-900">
                    {{ item.concept_name }}
                  </td>
                  <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                    <span
                      :class="[
                        'inline-flex px-2 py-1 text-xs font-semibold rounded-full',
                        item.item_type === 'BENEFIT' ? 'bg-green-100 text-green-800' :
                        item.item_type === 'INDEMNIFICATION' ? 'bg-red-100 text-red-800' :
                        'bg-gray-100 text-gray-800'
                      ]"
                    >
                      {{ getItemTypeLabel(item.item_type) }}
                    </span>
                  </td>
                  <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                    {{ formatCurrency(item.calculation_base || 0) }}
                  </td>
                  <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-500">
                    {{ item.quantity || item.days || 0 }}
                  </td>
                  <td class="px-6 py-4 whitespace-nowrap text-sm font-medium text-gray-900">
                    {{ formatCurrency(item.amount) }}
                  </td>
                </tr>
              </tbody>
            </table>
          </div>
        </div>

        <!-- Notes -->
        <div v-if="liquidation.calculation_notes" class="bg-yellow-50 border border-yellow-200 rounded-lg p-4">
          <h4 class="text-sm font-medium text-yellow-800 mb-2">Notas</h4>
          <p class="text-sm text-yellow-700">{{ liquidation.calculation_notes }}</p>
        </div>

        <!-- Calculation History -->
        <div class="bg-gray-50 rounded-lg p-4">
          <h4 class="text-sm font-medium text-gray-900 mb-3">Historial</h4>
          <div class="space-y-2 text-sm">
            <div class="flex justify-between">
              <span class="text-gray-500">Calculado:</span>
              <span class="font-medium">{{ formatDateTime(liquidation.calculated_at) }}</span>
            </div>
            <div v-if="liquidation.approved_at" class="flex justify-between">
              <span class="text-gray-500">Aprobado:</span>
              <span class="font-medium">{{ formatDateTime(liquidation.approved_at) }}</span>
            </div>
            <div v-if="liquidation.paid_at" class="flex justify-between">
              <span class="text-gray-500">Pagado:</span>
              <span class="font-medium">{{ formatDateTime(liquidation.paid_at) }}</span>
            </div>
          </div>
        </div>
      </div>

      <!-- Actions -->
      <div class="flex justify-end space-x-3 pt-6 border-t mt-6">
        <button
          @click="$emit('close')"
          class="px-4 py-2 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
        >
          Cerrar
        </button>
        <button
          v-if="liquidation.status === 'CALCULATED'"
          @click="approveLiquidation"
          class="px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-green-600 hover:bg-green-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-green-500"
        >
          <Check class="h-4 w-4 mr-2 inline" />
          Aprobar
        </button>
        <button
          v-if="liquidation.status === 'APPROVED'"
          @click="markAsPaid"
          class="px-4 py-2 border border-transparent rounded-md shadow-sm text-sm font-medium text-white bg-purple-600 hover:bg-purple-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-purple-500"
        >
          <CreditCard class="h-4 w-4 mr-2 inline" />
          Marcar como Pagado
        </button>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import { X, Download, Check, CreditCard } from 'lucide-vue-next'
import { useBenefitsStore } from '@/stores/benefits'

// Props
interface Props {
  liquidation: any
}

const props = defineProps<Props>()

// Emits
const emit = defineEmits<{
  close: []
  updated: []
}>()

// Stores
const benefitsStore = useBenefitsStore()

// State
const liquidationItems = ref<any[]>([])
const loading = ref(false)

// Computed
const canExport = computed(() =>
  ['CALCULATED', 'APPROVED', 'PAID'].includes(props.liquidation.status)
)

// Methods
const approveLiquidation = async () => {
  if (confirm('¿Está seguro de aprobar esta liquidación?')) {
    try {
      await benefitsStore.updateLiquidationStatus(props.liquidation.id, 'APPROVED')
      emit('updated')
    } catch (error) {
      console.error('Error approving liquidation:', error)
    }
  }
}

const markAsPaid = async () => {
  if (confirm('¿Está seguro de marcar esta liquidación como pagada?')) {
    try {
      await benefitsStore.updateLiquidationStatus(props.liquidation.id, 'PAID')
      emit('updated')
    } catch (error) {
      console.error('Error marking as paid:', error)
    }
  }
}

const exportLiquidation = () => {
  // TODO: Implement export functionality
  console.log('Export liquidation:', props.liquidation.id)
}

// Utility functions
const formatDate = (dateString: string) => {
  if (!dateString) return 'N/A'
  return new Date(dateString).toLocaleDateString('es-PE')
}

const formatDateTime = (dateString: string) => {
  if (!dateString) return 'N/A'
  return new Date(dateString).toLocaleString('es-PE')
}

const formatCurrency = (amount: number) => {
  return new Intl.NumberFormat('es-PE', {
    style: 'currency',
    currency: 'PEN'
  }).format(amount)
}

const formatServiceTime = (years: number, months: number, days: number) => {
  let result = ''
  if (years > 0) result += `${years} año${years > 1 ? 's' : ''}`
  if (months > 0) result += `${result ? ', ' : ''}${months} mes${months > 1 ? 'es' : ''}`
  if (days > 0 && years === 0) result += `${result ? ', ' : ''}${days} día${days > 1 ? 's' : ''}`
  return result || '0 días'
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

const getItemTypeLabel = (type: string) => {
  const types: Record<string, string> = {
    BENEFIT: 'Beneficio',
    INDEMNIFICATION: 'Indemnización',
    DEDUCTION: 'Descuento'
  }
  return types[type] || type
}

// Lifecycle
onMounted(async () => {
  // TODO: Load liquidation items if needed
  // This would require a separate API call to get detailed breakdown
})
</script>
