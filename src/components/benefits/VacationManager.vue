<template>
  <div class="space-y-6">
    <!-- Header -->
    <div class="flex items-center justify-between">
      <div>
        <h2 class="text-2xl font-bold text-gray-900">Gestión de Vacaciones</h2>
        <p class="mt-1 text-sm text-gray-500">
          Administra los balances vacacionales de los empleados
        </p>
      </div>
      <button
        @click="showCreateModal = true"
        class="inline-flex items-center px-4 py-2 border border-transparent text-sm font-medium rounded-md shadow-sm text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
      >
        <Plus class="h-4 w-4 mr-2" />
        Calcular Balance
      </button>
    </div>

    <!-- Filters -->
    <div class="bg-white shadow rounded-lg p-6">
      <div class="grid grid-cols-1 md:grid-cols-4 gap-4">
        <div>
          <label class="block text-sm font-medium text-gray-700 mb-1">Empleado</label>
          <select
            v-model="filters.employeeId"
            @change="applyFilters"
            class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
          >
            <option value="">Todos los empleados</option>
            <option v-for="employee in employees" :key="employee.id" :value="employee.id">
              {{ employee.full_name }}
            </option>
          </select>
        </div>

        <div>
          <label class="block text-sm font-medium text-gray-700 mb-1">Año</label>
          <select
            v-model="filters.year"
            @change="applyFilters"
            class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
          >
            <option value="">Todos los años</option>
            <option v-for="year in availableYears" :key="year" :value="year">
              {{ year }}
            </option>
          </select>
        </div>

        <div class="flex items-end">
          <button
            @click="clearFilters"
            class="w-full px-4 py-2 border border-gray-300 rounded-md shadow-sm text-sm font-medium text-gray-700 bg-white hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
          >
            Limpiar Filtros
          </button>
        </div>
      </div>
    </div>

    <!-- Summary Cards -->
    <div class="grid grid-cols-1 md:grid-cols-4 gap-6">
      <div class="bg-white overflow-hidden shadow rounded-lg">
        <div class="p-5">
          <div class="flex items-center">
            <div class="flex-shrink-0">
              <Calendar class="h-6 w-6 text-blue-400" />
            </div>
            <div class="ml-5 w-0 flex-1">
              <dl>
                <dt class="text-sm font-medium text-gray-500 truncate">Vacaciones Pendientes</dt>
                <dd class="text-lg font-medium text-gray-900">{{ pendingVacations.length }}</dd>
              </dl>
            </div>
          </div>
        </div>
      </div>

      <div class="bg-white overflow-hidden shadow rounded-lg">
        <div class="p-5">
          <div class="flex items-center">
            <div class="flex-shrink-0">
              <CheckCircle class="h-6 w-6 text-green-400" />
            </div>
            <div class="ml-5 w-0 flex-1">
              <dl>
                <dt class="text-sm font-medium text-gray-500 truncate">Balances Activos</dt>
                <dd class="text-lg font-medium text-gray-900">
                  {{ activeVacationBalances.length }}
                </dd>
              </dl>
            </div>
          </div>
        </div>
      </div>

      <div class="bg-white overflow-hidden shadow rounded-lg">
        <div class="p-5">
          <div class="flex items-center">
            <div class="flex-shrink-0">
              <DollarSign class="h-6 w-6 text-yellow-400" />
            </div>
            <div class="ml-5 w-0 flex-1">
              <dl>
                <dt class="text-sm font-medium text-gray-500 truncate">Días Pendientes</dt>
                <dd class="text-lg font-medium text-gray-900">
                  {{ vacationBalances.reduce((total, b) => total + (b.remaining_days || 0), 0) }}
                </dd>
              </dl>
            </div>
          </div>
        </div>
      </div>

      <div class="bg-white overflow-hidden shadow rounded-lg">
        <div class="p-5">
          <div class="flex items-center">
            <div class="flex-shrink-0">
              <AlertTriangle class="h-6 w-6 text-red-400" />
            </div>
            <div class="ml-5 w-0 flex-1">
              <dl>
                <dt class="text-sm font-medium text-gray-500 truncate">Vencidas</dt>
                <dd class="text-lg font-medium text-gray-900">{{ expiredVacations.length }}</dd>
              </dl>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Vacation Balances Table -->
    <div class="bg-white shadow overflow-hidden sm:rounded-md">
      <div class="px-4 py-5 sm:px-6">
        <h3 class="text-lg leading-6 font-medium text-gray-900">Balances de Vacaciones</h3>
        <p class="mt-1 max-w-2xl text-sm text-gray-500">
          Lista de balances vacacionales por empleado
        </p>
      </div>

      <div v-if="vacationLoading" class="px-4 py-5 sm:px-6">
        <div class="animate-pulse">
          <div class="h-4 bg-gray-200 rounded w-3/4 mb-2"></div>
          <div class="h-4 bg-gray-200 rounded w-1/2"></div>
        </div>
      </div>

      <div v-else-if="vacationError" class="px-4 py-5 sm:px-6">
        <div class="text-red-600">{{ vacationError }}</div>
      </div>

      <div v-else-if="vacationBalances.length === 0" class="px-4 py-5 sm:px-6">
        <div class="text-center text-gray-500">No hay balances de vacaciones</div>
      </div>

      <ul v-else class="divide-y divide-gray-200">
        <li v-for="balance in vacationBalances" :key="balance.id" class="px-4 py-4 sm:px-6">
          <div class="flex items-center justify-between">
            <div class="flex items-center">
              <div class="flex-shrink-0">
                <div
                  class="h-10 w-10 rounded-full flex items-center justify-center"
                  :class="balance.remaining_days > 0 ? 'bg-green-500' : 'bg-gray-500'"
                >
                  <Calendar class="h-5 w-5 text-white" />
                </div>
              </div>
              <div class="ml-4">
                <div class="flex items-center">
                  <p class="text-sm font-medium text-gray-900">
                    {{ balance.employees?.full_name }}
                  </p>
                  <span
                    class="ml-2 inline-flex items-center px-2.5 py-0.5 rounded-full text-xs font-medium"
                    :class="balance.is_current ? 'bg-green-100 text-green-800' : 'bg-gray-100 text-gray-800'"
                  >
                    {{ balance.is_current ? 'Activo' : 'Histórico' }}
                  </span>
                </div>
                <div class="mt-1 flex items-center text-sm text-gray-500">
                  <Calendar class="flex-shrink-0 mr-1.5 h-4 w-4 text-gray-400" />
                  <span>Año {{ balance.vacation_year }}</span>
                  <span class="mx-2">•</span>
                  <span>{{ balance.earned_days }} días ganados</span>
                  <span class="mx-2">•</span>
                  <span>{{ balance.remaining_days }} días pendientes</span>
                </div>
              </div>
            </div>
            <div class="flex items-center space-x-2">
              <button
                @click="viewBalance(balance)"
                class="inline-flex items-center px-3 py-1 border border-gray-300 shadow-sm text-sm leading-4 font-medium rounded-md text-gray-700 bg-white hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
              >
                <Eye class="h-4 w-4 mr-1" />
                Ver Detalle
              </button>
            </div>
          </div>
        </li>
      </ul>
    </div>

    <!-- Create Balance Modal -->
    <VacationBalanceCreateModal
      :show="showCreateModal"
      :employees="employees"
      @close="showCreateModal = false"
      @created="handleBalanceCreated"
    />

    <!-- Detail Modal -->
    <VacationBalanceDetailModal
      :show="showDetailModal"
      :vacation-balance="selectedBalance"
      @close="showDetailModal = false"
    />
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted } from 'vue'
import {
  Plus,
  Calendar,
  CheckCircle,
  DollarSign,
  AlertTriangle,
  Eye,
} from 'lucide-vue-next'
import { useBenefitsStore } from '@/stores/benefits'
import { useEmployeesStore } from '@/stores/employees'
import VacationBalanceDetailModal from './VacationBalanceDetailModal.vue'
import VacationBalanceCreateModal from './VacationBalanceCreateModal.vue'

const benefitsStore = useBenefitsStore()
const employeesStore = useEmployeesStore()

// Reactive state
const showCreateModal = ref(false)
const showDetailModal = ref(false)
const selectedBalance = ref(null)

// Filters
const filters = ref({
  employeeId: '',
  year: null as number | null,
})

// Computed properties
const {
  vacationBalances,
  vacationLoading,
  vacationError,
  activeVacationBalances,
  pendingVacations,
  expiredVacations,
} = benefitsStore

const employees = computed(() => employeesStore.employees)

const availableYears = computed(() => {
  const currentYear = new Date().getFullYear()
  const years = []
  for (let i = currentYear - 5; i <= currentYear + 1; i++) {
    years.push(i)
  }
  return years
})

// Methods
const applyFilters = async () => {
  await benefitsStore.fetchVacationBalances({
    employeeId: filters.value.employeeId || undefined,
    year: filters.value.year || undefined,
  })
}

const clearFilters = async () => {
  filters.value = {
    employeeId: '',
    year: null,
  }
  await benefitsStore.fetchVacationBalances()
}

const viewBalance = (balance: unknown) => {
  selectedBalance.value = balance
  showDetailModal.value = true
}

const handleBalanceCreated = () => {
  showCreateModal.value = false
  benefitsStore.fetchVacationBalances()
}

// Lifecycle
onMounted(async () => {
  await Promise.all([employeesStore.fetchEmployees(), benefitsStore.fetchVacationBalances()])
})
</script>
