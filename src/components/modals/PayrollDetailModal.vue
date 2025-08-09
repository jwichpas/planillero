<template>
  <TransitionRoot as="template" :show="show">
    <Dialog as="div" class="relative z-10" @close="$emit('close')">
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
            <DialogPanel class="relative transform overflow-hidden rounded-lg bg-white px-4 pb-4 pt-5 text-left shadow-xl transition-all sm:my-8 sm:w-full sm:max-w-6xl sm:p-6">
              <div class="absolute right-0 top-0 pr-4 pt-4">
                <button
                  type="button"
                  class="rounded-md bg-white text-gray-400 hover:text-gray-500"
                  @click="$emit('close')"
                >
                  <X class="h-6 w-6" />
                </button>
              </div>

              <div v-if="payroll" class="w-full">
                <div class="sm:flex sm:items-start">
                  <div class="w-full">
                    <DialogTitle as="h3" class="text-lg font-semibold leading-6 text-gray-900">
                      Detalle de Planilla - {{ payroll.payroll_number }}
                    </DialogTitle>
                    <div class="mt-2">
                      <p class="text-sm text-gray-500">
                        {{ payroll.payroll_periods?.period_name }}
                      </p>
                    </div>

                    <!-- Status and Actions -->
                    <div class="mt-4 flex items-center justify-between">
                      <span
                        class="inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium"
                        :class="getStatusClasses(payroll.status)"
                      >
                        {{ getStatusText(payroll.status) }}
                      </span>
                      <div class="flex items-center space-x-3">
                        <button
                          v-if="payroll.status === 'DRAFT'"
                          @click="calculatePayroll"
                          :disabled="loading"
                          class="inline-flex items-center px-3 py-2 border border-transparent text-sm font-medium rounded-md text-white bg-blue-600 hover:bg-blue-700 disabled:opacity-50"
                        >
                          <Calculator class="w-4 h-4 mr-2" />
                          Calcular
                        </button>
                        <button
                          v-if="payroll.status === 'CALCULATED'"
                          @click="approvePayroll"
                          :disabled="loading"
                          class="inline-flex items-center px-3 py-2 border border-transparent text-sm font-medium rounded-md text-white bg-green-600 hover:bg-green-700 disabled:opacity-50"
                        >
                          <CheckCircle class="w-4 h-4 mr-2" />
                          Aprobar
                        </button>
                        <button
                          v-if="payroll.status === 'APPROVED'"
                          @click="markAsPaid"
                          :disabled="loading"
                          class="inline-flex items-center px-3 py-2 border border-transparent text-sm font-medium rounded-md text-white bg-purple-600 hover:bg-purple-700 disabled:opacity-50"
                        >
                          <CreditCard class="w-4 h-4 mr-2" />
                          Marcar Pagada
                        </button>
                      </div>
                    </div>

                    <!-- Summary Cards -->
                    <div class="mt-6 grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
                      <div class="bg-blue-50 rounded-lg p-4">
                        <div class="flex items-center">
                          <Users class="w-8 h-8 text-blue-600" />
                          <div class="ml-4">
                            <p class="text-sm font-medium text-blue-600">Empleados</p>
                            <p class="text-2xl font-bold text-blue-900">{{ payroll.total_employees }}</p>
                          </div>
                        </div>
                      </div>

                      <div class="bg-green-50 rounded-lg p-4">
                        <div class="flex items-center">
                          <DollarSign class="w-8 h-8 text-green-600" />
                          <div class="ml-4">
                            <p class="text-sm font-medium text-green-600">Total Bruto</p>
                            <p class="text-2xl font-bold text-green-900">
                              S/ {{ formatCurrency(payroll.total_gross_amount) }}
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
                              S/ {{ formatCurrency(payroll.total_deductions) }}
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
                              S/ {{ formatCurrency(payroll.total_net_amount) }}
                            </p>
                          </div>
                        </div>
                      </div>
                    </div>

                    <!-- PayrollCalculator Component -->
                    <div class="mt-8">
                      <PayrollCalculator :payroll-id="payroll.id" />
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
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { usePayrollStore } from '@/stores/payroll'
import { Dialog, DialogPanel, DialogTitle, TransitionChild, TransitionRoot } from '@headlessui/vue'
import {
  X,
  Calculator,
  CheckCircle,
  CreditCard,
  Users,
  DollarSign,
  Minus,
  TrendingUp
} from 'lucide-vue-next'
import PayrollCalculator from '@/components/forms/PayrollCalculator.vue'

// Props
interface Props {
  show: boolean
  payroll: any
}

const props = defineProps<Props>()

// Emits
const emit = defineEmits<{
  close: []
  updated: []
}>()

// Store
const payrollStore = usePayrollStore()

// State
const loading = ref(false)

// Methods
function formatCurrency(amount: number): string {
  return new Intl.NumberFormat('es-PE', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2
  }).format(amount)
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

async function calculatePayroll() {
  if (!props.payroll?.id) return

  loading.value = true
  try {
    const success = await payrollStore.calculatePayroll(props.payroll.id)
    if (success) {
      emit('updated')
    }
  } finally {
    loading.value = false
  }
}

async function approvePayroll() {
  if (!props.payroll?.id) return

  loading.value = true
  try {
    const success = await payrollStore.approvePayroll(props.payroll.id)
    if (success) {
      emit('updated')
    }
  } finally {
    loading.value = false
  }
}

async function markAsPaid() {
  if (!props.payroll?.id) return

  loading.value = true
  try {
    const success = await payrollStore.markPayrollAsPaid(props.payroll.id)
    if (success) {
      emit('updated')
    }
  } finally {
    loading.value = false
  }
}
</script>
