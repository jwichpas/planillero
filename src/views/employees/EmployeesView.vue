<template>
  <div class="px-4 sm:px-6 lg:px-8">
    <!-- Header -->
    <div class="sm:flex sm:items-center">
      <div class="sm:flex-auto">
        <h1 class="text-2xl font-semibold leading-6 text-gray-900">Empleados</h1>
        <p class="mt-2 text-sm text-gray-700">
          Gestión de empleados y datos laborales según T-Registro
        </p>
      </div>
      <div class="mt-4 sm:ml-16 sm:mt-0 sm:flex-none">
        <button
          type="button"
          @click="openCreateModal"
          class="block rounded-md bg-indigo-600 px-3 py-2 text-center text-sm font-semibold text-white shadow-sm hover:bg-indigo-500 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-indigo-600"
        >
          <Plus class="h-4 w-4 inline mr-2" />
          Nuevo Empleado
        </button>
      </div>
    </div>

    <!-- Search and Filters -->
    <div class="mt-8 flex flex-col sm:flex-row gap-4">
      <div class="flex-1">
        <div class="relative">
          <div class="absolute inset-y-0 left-0 pl-3 flex items-center pointer-events-none">
            <Search class="h-5 w-5 text-gray-400" />
          </div>
          <input
            v-model="searchTerm"
            type="text"
            placeholder="Buscar por nombre o documento..."
            class="block w-full pl-10 pr-3 py-2 border border-gray-300 rounded-md leading-5 bg-white placeholder-gray-500 focus:outline-none focus:placeholder-gray-400 focus:ring-1 focus:ring-indigo-500 focus:border-indigo-500"
            @input="debouncedSearch"
          />
        </div>
      </div>

      <!-- Labor Regime Filter -->
      <div class="sm:w-48">
        <select
          v-model="selectedRegime"
          class="block w-full border border-gray-300 rounded-md py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
          @change="applyFilters"
        >
          <option value="">Todos los regímenes</option>
          <option v-for="regime in laborRegimes" :key="regime.id" :value="regime.id">
            {{ regime.abbreviated_name }}
          </option>
        </select>
      </div>

      <!-- Status Filter -->
      <div class="sm:w-32">
        <select
          v-model="selectedStatus"
          class="block w-full border border-gray-300 rounded-md py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
          @change="applyFilters"
        >
          <option value="">Todos</option>
          <option value="01">Activo</option>
          <option value="02">Inactivo</option>
          <option value="03">Suspendido</option>
          <option value="04">Cesado</option>
        </select>
      </div>
    </div>

    <!-- Loading State -->
    <div v-if="loading" class="mt-8 flex justify-center">
      <div class="animate-spin rounded-full h-8 w-8 border-b-2 border-indigo-600"></div>
    </div>

    <!-- Error State -->
    <div v-else-if="error" class="mt-8 bg-red-50 border border-red-200 rounded-md p-4">
      <div class="flex">
        <AlertCircle class="h-5 w-5 text-red-400" />
        <div class="ml-3">
          <h3 class="text-sm font-medium text-red-800">Error al cargar empleados</h3>
          <p class="mt-1 text-sm text-red-700">{{ error }}</p>
        </div>
      </div>
    </div>

    <!-- Employees Table -->
    <div v-else class="mt-8 flow-root">
      <div class="-mx-4 -my-2 overflow-x-auto sm:-mx-6 lg:-mx-8">
        <div class="inline-block min-w-full py-2 align-middle sm:px-6 lg:px-8">
          <div class="overflow-hidden shadow ring-1 ring-black ring-opacity-5 md:rounded-lg">
            <table class="min-w-full divide-y divide-gray-300">
              <thead class="bg-gray-50">
                <tr>
                  <th scope="col" class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wide">
                    Empleado
                  </th>
                  <th scope="col" class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wide">
                    Documento
                  </th>
                  <th scope="col" class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wide">
                    Régimen
                  </th>
                  <th scope="col" class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wide">
                    Salario
                  </th>
                  <th scope="col" class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wide">
                    Estado
                  </th>
                  <th scope="col" class="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wide">
                    Fecha Ingreso
                  </th>
                  <th scope="col" class="relative px-6 py-3">
                    <span class="sr-only">Acciones</span>
                  </th>
                </tr>
              </thead>
              <tbody class="bg-white divide-y divide-gray-200">
                <tr v-for="employee in paginatedEmployees" :key="employee.id" class="hover:bg-gray-50">
                  <td class="px-6 py-4 whitespace-nowrap">
                    <div class="flex items-center">
                      <div class="h-10 w-10 flex-shrink-0">
                        <div class="h-10 w-10 rounded-full bg-indigo-100 flex items-center justify-center">
                          <span class="text-sm font-medium text-indigo-700">
                            {{ getInitials(employee.full_name) }}
                          </span>
                        </div>
                      </div>
                      <div class="ml-4">
                        <div class="text-sm font-medium text-gray-900">{{ employee.full_name }}</div>
                        <div class="text-sm text-gray-500">{{ employee.email || 'Sin email' }}</div>
                      </div>
                    </div>
                  </td>
                  <td class="px-6 py-4 whitespace-nowrap">
                    <div class="text-sm text-gray-900">{{ employee.document_number }}</div>
                    <div class="text-sm text-gray-500">{{ employee.document_types?.description || 'N/A' }}</div>
                  </td>
                  <td class="px-6 py-4 whitespace-nowrap">
                    <div class="text-sm text-gray-900">{{ employee.labor_regimes?.abbreviated_name || 'N/A' }}</div>
                    <div v-if="employee.labor_regimes?.is_remype" class="text-xs text-blue-600">REMYPE</div>
                  </td>
                  <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
                    S/ {{ formatCurrency(employee.basic_salary) }}
                  </td>
                  <td class="px-6 py-4 whitespace-nowrap">
                    <span :class="getStatusBadgeClass(employee.status)" class="inline-flex px-2 py-1 text-xs font-semibold rounded-full">
                      {{ getStatusText(employee.status) }}
                    </span>
                  </td>
                  <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-900">
                    {{ formatDate(employee.hire_date) }}
                  </td>
                  <td class="px-6 py-4 whitespace-nowrap text-right text-sm font-medium">
                    <Menu as="div" class="relative inline-block text-left">
                      <MenuButton class="flex items-center text-gray-400 hover:text-gray-600">
                        <MoreVertical class="h-5 w-5" />
                      </MenuButton>
                      <MenuItems class="absolute right-0 z-10 mt-2 w-48 origin-top-right bg-white shadow-lg ring-1 ring-black ring-opacity-5 focus:outline-none rounded-md">
                        <div class="py-1">
                          <MenuItem v-slot="{ active }">
                            <button
                              @click="viewEmployee(employee)"
                              :class="[active ? 'bg-gray-100 text-gray-900' : 'text-gray-700', 'group flex items-center px-4 py-2 text-sm w-full text-left']"
                            >
                              <Eye class="mr-3 h-4 w-4" />
                              Ver detalles
                            </button>
                          </MenuItem>
                          <MenuItem v-slot="{ active }">
                            <button
                              @click="editEmployee(employee)"
                              :class="[active ? 'bg-gray-100 text-gray-900' : 'text-gray-700', 'group flex items-center px-4 py-2 text-sm w-full text-left']"
                            >
                              <Edit class="mr-3 h-4 w-4" />
                              Editar
                            </button>
                          </MenuItem>
                          <MenuItem v-slot="{ active }">
                            <button
                              @click="deleteEmployee(employee)"
                              :class="[active ? 'bg-gray-100 text-gray-900' : 'text-gray-700', 'group flex items-center px-4 py-2 text-sm w-full text-left']"
                            >
                              <Trash2 class="mr-3 h-4 w-4" />
                              Eliminar
                            </button>
                          </MenuItem>
                        </div>
                      </MenuItems>
                    </Menu>
                  </td>
                </tr>
              </tbody>
            </table>
          </div>
        </div>
      </div>

      <!-- Empty State -->
      <div v-if="filteredEmployees.length === 0" class="text-center py-12">
        <Users class="mx-auto h-12 w-12 text-gray-400" />
        <h3 class="mt-2 text-sm font-medium text-gray-900">No hay empleados</h3>
        <p class="mt-1 text-sm text-gray-500">
          {{ searchTerm || selectedRegime || selectedStatus ? 'No se encontraron empleados con los filtros aplicados.' : 'Comienza agregando un nuevo empleado.' }}
        </p>
        <div v-if="!searchTerm && !selectedRegime && !selectedStatus" class="mt-6">
          <button
            type="button"
            @click="openCreateModal"
            class="inline-flex items-center px-4 py-2 border border-transparent shadow-sm text-sm font-medium rounded-md text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
          >
            <Plus class="h-4 w-4 mr-2" />
            Nuevo Empleado
          </button>
        </div>
      </div>

      <!-- Pagination -->
      <div v-if="filteredEmployees.length > 0" class="bg-white px-4 py-3 flex items-center justify-between border-t border-gray-200 sm:px-6">
        <div class="flex-1 flex justify-between sm:hidden">
          <button
            @click="previousPage"
            :disabled="currentPage === 1"
            class="relative inline-flex items-center px-4 py-2 border border-gray-300 text-sm font-medium rounded-md text-gray-700 bg-white hover:bg-gray-50 disabled:opacity-50 disabled:cursor-not-allowed"
          >
            Anterior
          </button>
          <button
            @click="nextPage"
            :disabled="currentPage === totalPages"
            class="ml-3 relative inline-flex items-center px-4 py-2 border border-gray-300 text-sm font-medium rounded-md text-gray-700 bg-white hover:bg-gray-50 disabled:opacity-50 disabled:cursor-not-allowed"
          >
            Siguiente
          </button>
        </div>
        <div class="hidden sm:flex-1 sm:flex sm:items-center sm:justify-between">
          <div>
            <p class="text-sm text-gray-700">
              Mostrando
              <span class="font-medium">{{ startIndex + 1 }}</span>
              a
              <span class="font-medium">{{ Math.min(endIndex, filteredEmployees.length) }}</span>
              de
              <span class="font-medium">{{ filteredEmployees.length }}</span>
              empleados
            </p>
          </div>
          <div>
            <nav class="relative z-0 inline-flex rounded-md shadow-sm -space-x-px" aria-label="Pagination">
              <button
                @click="previousPage"
                :disabled="currentPage === 1"
                class="relative inline-flex items-center px-2 py-2 rounded-l-md border border-gray-300 bg-white text-sm font-medium text-gray-500 hover:bg-gray-50 disabled:opacity-50 disabled:cursor-not-allowed"
              >
                <ChevronLeft class="h-5 w-5" />
              </button>

              <button
                v-for="page in visiblePages"
                :key="page"
                @click="goToPage(page)"
                :class="[
                  page === currentPage
                    ? 'z-10 bg-indigo-50 border-indigo-500 text-indigo-600'
                    : 'bg-white border-gray-300 text-gray-500 hover:bg-gray-50',
                  'relative inline-flex items-center px-4 py-2 border text-sm font-medium'
                ]"
              >
                {{ page }}
              </button>

              <button
                @click="nextPage"
                :disabled="currentPage === totalPages"
                class="relative inline-flex items-center px-2 py-2 rounded-r-md border border-gray-300 bg-white text-sm font-medium text-gray-500 hover:bg-gray-50 disabled:opacity-50 disabled:cursor-not-allowed"
              >
                <ChevronRight class="h-5 w-5" />
              </button>
            </nav>
          </div>
        </div>
      </div>
    </div>

    <!-- Create/Edit Modal -->
    <TransitionRoot as="template" :show="showModal">
      <Dialog as="div" class="relative z-10" @close="closeModal">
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
                    class="rounded-md bg-white text-gray-400 hover:text-gray-500 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:ring-offset-2"
                    @click="closeModal"
                  >
                    <X class="h-6 w-6" />
                  </button>
                </div>
                <div class="sm:flex sm:items-start">
                  <div class="w-full mt-3 text-center sm:ml-4 sm:mt-0 sm:text-left">
                    <DialogTitle as="h3" class="text-lg font-medium leading-6 text-gray-900">
                      {{ isEditing ? 'Editar Empleado' : 'Nuevo Empleado' }}
                    </DialogTitle>
                    <div class="mt-6">
                      <EmployeeForm
                        :employee="selectedEmployee"
                        :is-editing="isEditing"
                        @submit="handleEmployeeSubmit"
                        @cancel="closeModal"
                      />
                    </div>
                  </div>
                </div>
              </DialogPanel>
            </TransitionChild>
          </div>
        </div>
      </Dialog>
    </TransitionRoot>

    <!-- Delete Confirmation Modal -->
    <TransitionRoot as="template" :show="showDeleteModal">
      <Dialog as="div" class="relative z-10" @close="showDeleteModal = false">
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
              <DialogPanel class="relative transform overflow-hidden rounded-lg bg-white px-4 pb-4 pt-5 text-left shadow-xl transition-all sm:my-8 sm:w-full sm:max-w-lg sm:p-6">
                <div class="sm:flex sm:items-start">
                  <div class="mx-auto flex h-12 w-12 flex-shrink-0 items-center justify-center rounded-full bg-red-100 sm:mx-0 sm:h-10 sm:w-10">
                    <AlertTriangle class="h-6 w-6 text-red-600" />
                  </div>
                  <div class="mt-3 text-center sm:ml-4 sm:mt-0 sm:text-left">
                    <DialogTitle as="h3" class="text-lg font-medium leading-6 text-gray-900">
                      Eliminar empleado
                    </DialogTitle>
                    <div class="mt-2">
                      <p class="text-sm text-gray-500">
                        ¿Estás seguro de que deseas eliminar a <strong>{{ employeeToDelete?.full_name }}</strong>?
                        Esta acción no se puede deshacer.
                      </p>
                    </div>
                  </div>
                </div>
                <div class="mt-5 sm:mt-4 sm:flex sm:flex-row-reverse">
                  <button
                    type="button"
                    @click="confirmDelete"
                    :disabled="loading"
                    class="inline-flex w-full justify-center rounded-md border border-transparent bg-red-600 px-4 py-2 text-base font-medium text-white shadow-sm hover:bg-red-700 focus:outline-none focus:ring-2 focus:ring-red-500 focus:ring-offset-2 sm:ml-3 sm:w-auto sm:text-sm disabled:opacity-50"
                  >
                    {{ loading ? 'Eliminando...' : 'Eliminar' }}
                  </button>
                  <button
                    type="button"
                    @click="showDeleteModal = false"
                    class="mt-3 inline-flex w-full justify-center rounded-md border border-gray-300 bg-white px-4 py-2 text-base font-medium text-gray-700 shadow-sm hover:bg-gray-50 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:ring-offset-2 sm:mt-0 sm:w-auto sm:text-sm"
                  >
                    Cancelar
                  </button>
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
import { ref, computed, onMounted, watch } from 'vue'
import { useRouter } from 'vue-router'
import { useEmployeesStore } from '@/stores/employees'
import { useAuth } from '@/composables/useAuth'
import EmployeeForm from '@/components/forms/EmployeeForm.vue'
import type { Database } from '@/utils/supabase'

// Types
type EmployeeRow = Database['public']['Tables']['employees']['Row']
type EmployeeWithRelations = EmployeeRow & {
  labor_regimes?: Record<string, unknown>
  document_types?: Record<string, unknown>
  pension_systems?: Record<string, unknown>
  health_systems?: Record<string, unknown>
  countries?: Record<string, unknown>
  financial_entities?: Record<string, unknown>
  account_types?: Record<string, unknown>
  full_name?: string | null
}
import {
  Dialog,
  DialogPanel,
  DialogTitle,
  Menu,
  MenuButton,
  MenuItem,
  MenuItems,
  TransitionChild,
  TransitionRoot,
} from '@headlessui/vue'
import {
  Plus,
  Search,
  Users,
  Eye,
  Edit,
  Trash2,
  MoreVertical,
  X,
  AlertCircle,
  AlertTriangle,
  ChevronLeft,
  ChevronRight,
} from 'lucide-vue-next'

const router = useRouter()
const employeesStore = useEmployeesStore()
const { currentCompanyId } = useAuth()

// Reactive state
const searchTerm = ref('')
const selectedRegime = ref('')
const selectedStatus = ref('')
const currentPage = ref(1)
const itemsPerPage = ref(10)
const showModal = ref(false)
const showDeleteModal = ref(false)
const isEditing = ref(false)
const selectedEmployee = ref<EmployeeWithRelations | null>(null)
const employeeToDelete = ref<EmployeeWithRelations | null>(null)

// Computed properties
const employees = computed(() => employeesStore.employees)
const loading = computed(() => employeesStore.loading)
const error = computed(() => employeesStore.error)
const laborRegimes = computed(() => employeesStore.laborRegimes)

// Filter employees based on search and filters
const filteredEmployees = computed(() => {
  let filtered = employees.value

  // Search filter
  if (searchTerm.value) {
    const search = searchTerm.value.toLowerCase()
    filtered = filtered.filter(emp =>
      emp.full_name?.toLowerCase().includes(search) ||
      emp.document_number.toLowerCase().includes(search) ||
      (emp.email && emp.email.toLowerCase().includes(search))
    )
  }

  // Regime filter
  if (selectedRegime.value) {
    filtered = filtered.filter(emp => emp.labor_regime_id === selectedRegime.value)
  }

  // Status filter
  if (selectedStatus.value) {
    filtered = filtered.filter(emp => emp.status === selectedStatus.value)
  }

  return filtered
})

// Pagination
const totalPages = computed(() => Math.ceil(filteredEmployees.value.length / itemsPerPage.value))

const startIndex = computed(() => (currentPage.value - 1) * itemsPerPage.value)
const endIndex = computed(() => startIndex.value + itemsPerPage.value)

const paginatedEmployees = computed(() =>
  filteredEmployees.value.slice(startIndex.value, endIndex.value)
)

const visiblePages = computed(() => {
  const pages = []
  const start = Math.max(1, currentPage.value - 2)
  const end = Math.min(totalPages.value, currentPage.value + 2)

  for (let i = start; i <= end; i++) {
    pages.push(i)
  }

  return pages
})

// Debounced search
let searchTimeout: NodeJS.Timeout
const debouncedSearch = () => {
  clearTimeout(searchTimeout)
  searchTimeout = setTimeout(() => {
    currentPage.value = 1 // Reset to first page when searching
  }, 300)
}

// Watch for filter changes to reset pagination
watch([selectedRegime, selectedStatus], () => {
  currentPage.value = 1
})

// Methods
const applyFilters = () => {
  currentPage.value = 1
}

const previousPage = () => {
  if (currentPage.value > 1) {
    currentPage.value--
  }
}

const nextPage = () => {
  if (currentPage.value < totalPages.value) {
    currentPage.value++
  }
}

const goToPage = (page: number) => {
  currentPage.value = page
}

const openCreateModal = () => {
  selectedEmployee.value = null
  isEditing.value = false
  showModal.value = true
}

const editEmployee = (employee: EmployeeWithRelations) => {
  selectedEmployee.value = employee
  isEditing.value = true
  showModal.value = true
}

const viewEmployee = (employee: EmployeeWithRelations) => {
  router.push(`/employees/${employee.id}`)
}

const deleteEmployee = (employee: EmployeeWithRelations) => {
  employeeToDelete.value = employee
  showDeleteModal.value = true
}

const closeModal = () => {
  showModal.value = false
  selectedEmployee.value = null
  isEditing.value = false
}

const handleEmployeeSubmit = async (employeeData: Database['public']['Tables']['employees']['Insert']) => {
  try {
    if (isEditing.value && selectedEmployee.value) {
      await employeesStore.updateEmployee(selectedEmployee.value.id, employeeData)
    } else {
      await employeesStore.createEmployee(employeeData)
    }
    closeModal()
    // Refresh the list
    await employeesStore.fetchEmployees()
  } catch (error) {
    console.error('Error saving employee:', error)
  }
}

const confirmDelete = async () => {
  if (!employeeToDelete.value) return

  try {
    await employeesStore.deleteEmployee(employeeToDelete.value.id)
    showDeleteModal.value = false
    employeeToDelete.value = null
    // Refresh the list
    await employeesStore.fetchEmployees()
  } catch (error) {
    console.error('Error deleting employee:', error)
  }
}

// Utility functions
const getInitials = (fullName: string | null) => {
  if (!fullName) return 'N/A'
  return fullName
    .split(' ')
    .map(name => name.charAt(0))
    .join('')
    .substring(0, 2)
    .toUpperCase()
}

const formatCurrency = (amount: number) => {
  return new Intl.NumberFormat('es-PE', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2
  }).format(amount)
}

const formatDate = (dateString: string) => {
  return new Date(dateString).toLocaleDateString('es-PE', {
    year: 'numeric',
    month: '2-digit',
    day: '2-digit'
  })
}

const getStatusText = (status: string | null) => {
  if (!status) return 'Desconocido'
  const statusMap: Record<string, string> = {
    '01': 'Activo',
    '02': 'Inactivo',
    '03': 'Suspendido',
    '04': 'Cesado'
  }
  return statusMap[status] || 'Desconocido'
}

const getStatusBadgeClass = (status: string | null) => {
  if (!status) return 'bg-gray-100 text-gray-800'
  const classMap: Record<string, string> = {
    '01': 'bg-green-100 text-green-800',
    '02': 'bg-gray-100 text-gray-800',
    '03': 'bg-yellow-100 text-yellow-800',
    '04': 'bg-red-100 text-red-800'
  }
  return classMap[status] || 'bg-gray-100 text-gray-800'
}

// Lifecycle
onMounted(async () => {
  if (currentCompanyId.value) {
    await employeesStore.loadCatalogs()
    await employeesStore.fetchEmployees()
  }
})

// Watch for changes in currentCompanyId
watch(currentCompanyId, async (newCompanyId) => {
  if (newCompanyId) {
    await employeesStore.fetchEmployees()
  }
})
</script>
