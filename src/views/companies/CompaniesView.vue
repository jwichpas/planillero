<template>
  <div class="min-h-screen bg-gray-50 dark:bg-gray-900">
    <!-- Enhanced Header with gradient and better spacing -->
    <div class="bg-gradient-to-r from-indigo-600 via-indigo-700 to-purple-700 dark:from-indigo-800 dark:via-indigo-900 dark:to-purple-900">
      <div class="px-4 sm:px-6 lg:px-8">
        <div class="relative py-8">
          <div class="sm:flex sm:items-center sm:justify-between">
            <div class="sm:flex-auto">
              <h1 class="text-3xl font-bold text-white dark:text-gray-100">Gestión de Empresas</h1>
              <p class="mt-2 text-lg text-indigo-100 dark:text-indigo-200">
                Administra las empresas del sistema y sus configuraciones
              </p>
              <div class="mt-4 flex items-center space-x-6 text-sm text-indigo-200 dark:text-indigo-300">
                <div class="flex items-center">
                  <Building2 class="h-4 w-4 mr-2" />
                  <span>{{ filteredCompanies.length }} empresas</span>
                </div>
                <div class="flex items-center">
                  <div class="h-2 w-2 bg-green-400 rounded-full mr-2"></div>
                  <span>{{ activeCompaniesCount }} activas</span>
                </div>
              </div>
            </div>
            <div class="mt-6 sm:mt-0 sm:flex-none">
              <button
                v-if="companiesStore.canManageCompanies"
                type="button"
                @click="openCreateModal"
                class="inline-flex items-center rounded-lg bg-white dark:bg-gray-800 px-4 py-2.5 text-sm font-semibold text-indigo-600 dark:text-indigo-400 shadow-lg hover:bg-indigo-50 dark:hover:bg-gray-700 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-indigo-600 transition-all duration-200 hover:scale-105"
              >
                <Plus class="h-5 w-5 mr-2" />
                Nueva Empresa
              </button>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Main Content -->
    <div class="px-4 sm:px-6 lg:px-8 -mt-4 relative z-10">
      <!-- Enhanced Search and Filters Card -->
      <div class="bg-white dark:bg-gray-800 rounded-xl shadow-sm border border-gray-200 dark:border-gray-700 p-6 mb-8">
        <div class="flex flex-col lg:flex-row lg:items-center gap-4">
          <!-- Search Input with enhanced styling -->
          <div class="flex-1">
            <div class="relative">
              <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-4">
                <Search class="h-5 w-5 text-gray-400 dark:text-gray-500" />
              </div>
              <input
                v-model="searchQuery"
                type="text"
                placeholder="Buscar por RUC, razón social o nombre comercial..."
                class="block w-full rounded-lg border-gray-300 dark:border-gray-600 bg-gray-50 dark:bg-gray-700 py-3 pl-11 pr-4 text-gray-900 dark:text-gray-100 placeholder:text-gray-500 dark:placeholder:text-gray-400 focus:border-indigo-500 dark:focus:border-indigo-400 focus:bg-white dark:focus:bg-gray-600 focus:ring-2 focus:ring-indigo-500 dark:focus:ring-indigo-400 transition-all duration-200"
              />
              <!-- Clear search button -->
              <button
                v-if="searchQuery"
                @click="searchQuery = ''"
                class="absolute inset-y-0 right-0 flex items-center pr-3 text-gray-400 dark:text-gray-500 hover:text-gray-600 dark:hover:text-gray-400"
              >
                <X class="h-5 w-5" />
              </button>
            </div>
          </div>

          <!-- Filters Row -->
          <div class="flex flex-col sm:flex-row gap-4 lg:w-auto">
            <!-- Regime Filter -->
            <div class="sm:w-56">
              <select
                v-model="selectedRegimeFilter"
                class="block w-full rounded-lg border-gray-300 dark:border-gray-600 bg-gray-50 dark:bg-gray-700 py-3 px-4 text-gray-900 dark:text-gray-100 focus:border-indigo-500 dark:focus:border-indigo-400 focus:bg-white dark:focus:bg-gray-600 focus:ring-2 focus:ring-indigo-500 dark:focus:ring-indigo-400 transition-all duration-200"
              >
                <option value="">Todos los regímenes</option>
                <option
                  v-for="regime in laborRegimes"
                  :key="regime.id"
                  :value="regime.id"
                >
                  {{ regime.abbreviated_name }}
                </option>
              </select>
            </div>

            <!-- Status Filter -->
            <div class="sm:w-40">
              <select
                v-model="selectedStatusFilter"
                class="block w-full rounded-lg border-gray-300 dark:border-gray-600 bg-gray-50 dark:bg-gray-700 py-3 px-4 text-gray-900 dark:text-gray-100 focus:border-indigo-500 dark:focus:border-indigo-400 focus:bg-white dark:focus:bg-gray-600 focus:ring-2 focus:ring-indigo-500 dark:focus:ring-indigo-400 transition-all duration-200"
              >
                <option value="">Todos</option>
                <option value="active">Activas</option>
                <option value="inactive">Inactivas</option>
              </select>
            </div>

            <!-- Refresh Button -->
            <button
              @click="refreshData"
              :disabled="companiesStore.loading"
              class="inline-flex items-center justify-center rounded-lg border border-gray-300 dark:border-gray-600 bg-white dark:bg-gray-700 px-4 py-3 text-sm font-medium text-gray-700 dark:text-gray-300 hover:bg-gray-50 dark:hover:bg-gray-600 focus:outline-none focus:ring-2 focus:ring-indigo-500 dark:focus:ring-indigo-400 disabled:opacity-50 disabled:cursor-not-allowed transition-all duration-200"
            >
              <RotateCcw :class="['h-4 w-4', companiesStore.loading && 'animate-spin']" />
            </button>
          </div>
        </div>

        <!-- Quick Stats -->
        <div class="mt-6 grid grid-cols-2 gap-4 sm:grid-cols-4">
          <div class="bg-gradient-to-r from-blue-50 to-indigo-50 dark:from-blue-900/20 dark:to-indigo-900/20 rounded-lg p-4">
            <div class="flex items-center">
              <div class="flex-shrink-0">
                <Building2 class="h-6 w-6 text-blue-600 dark:text-blue-400" />
              </div>
              <div class="ml-3">
                <p class="text-sm font-medium text-gray-600 dark:text-gray-400">Total</p>
                <p class="text-lg font-semibold text-gray-900 dark:text-gray-100">{{ filteredCompanies.length }}</p>
              </div>
            </div>
          </div>
          <div class="bg-gradient-to-r from-green-50 to-emerald-50 dark:from-green-900/20 dark:to-emerald-900/20 rounded-lg p-4">
            <div class="flex items-center">
              <div class="flex-shrink-0">
                <div class="h-6 w-6 bg-green-600 dark:bg-green-500 rounded-full flex items-center justify-center">
                  <div class="h-2 w-2 bg-white rounded-full"></div>
                </div>
              </div>
              <div class="ml-3">
                <p class="text-sm font-medium text-gray-600 dark:text-gray-400">Activas</p>
                <p class="text-lg font-semibold text-gray-900 dark:text-gray-100">{{ activeCompaniesCount }}</p>
              </div>
            </div>
          </div>
          <div class="bg-gradient-to-r from-yellow-50 to-orange-50 dark:from-yellow-900/20 dark:to-orange-900/20 rounded-lg p-4">
            <div class="flex items-center">
              <div class="flex-shrink-0">
                <Users class="h-6 w-6 text-orange-600 dark:text-orange-400" />
              </div>
              <div class="ml-3">
                <p class="text-sm font-medium text-gray-600 dark:text-gray-400">REMYPE</p>
                <p class="text-lg font-semibold text-gray-900 dark:text-gray-100">{{ remypeCompaniesCount }}</p>
              </div>
            </div>
          </div>
          <div class="bg-gradient-to-r from-purple-50 to-pink-50 dark:from-purple-900/20 dark:to-pink-900/20 rounded-lg p-4">
            <div class="flex items-center">
              <div class="flex-shrink-0">
                <MapPin class="h-6 w-6 text-purple-600 dark:text-purple-400" />
              </div>
              <div class="ml-3">
                <p class="text-sm font-medium text-gray-600 dark:text-gray-400">Lima</p>
                <p class="text-lg font-semibold text-gray-900 dark:text-gray-100">{{ limaCompaniesCount }}</p>
              </div>
            </div>
          </div>
        </div>
      </div>

    <!-- Loading State -->
    <div v-if="companiesStore.loading" class="mt-8 text-center">
      <div class="inline-flex items-center px-4 py-2 font-semibold leading-6 text-sm shadow rounded-md text-gray-500 dark:text-gray-400 bg-white dark:bg-gray-800">
        <svg class="animate-spin -ml-1 mr-3 h-5 w-5 text-gray-500 dark:text-gray-400" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
          <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
          <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
        </svg>
        Cargando empresas...
      </div>
    </div>

      <!-- Enhanced Companies Table -->
      <div v-else-if="filteredCompanies.length > 0" class="bg-white dark:bg-gray-800 rounded-xl shadow-sm border border-gray-200 dark:border-gray-700 overflow-hidden">
        <div class="px-6 py-4 border-b border-gray-200 dark:border-gray-700">
          <h3 class="text-lg font-semibold text-gray-900 dark:text-gray-100">Empresas Registradas</h3>
        </div>
        <div class="overflow-x-auto">
          <table class="min-w-full divide-y divide-gray-200 dark:divide-gray-700">
            <thead class="bg-gray-50 dark:bg-gray-700">
              <tr>
                <th scope="col" class="px-6 py-4 text-left text-xs font-semibold text-gray-600 dark:text-gray-300 uppercase tracking-wider">
                  Empresa
                </th>
                <th scope="col" class="px-6 py-4 text-left text-xs font-semibold text-gray-600 dark:text-gray-300 uppercase tracking-wider">
                  RUC
                </th>
                <th scope="col" class="px-6 py-4 text-left text-xs font-semibold text-gray-600 dark:text-gray-300 uppercase tracking-wider">
                  Régimen Laboral
                </th>
                <th scope="col" class="px-6 py-4 text-left text-xs font-semibold text-gray-600 dark:text-gray-300 uppercase tracking-wider">
                  Ubicación
                </th>
                <th scope="col" class="px-6 py-4 text-left text-xs font-semibold text-gray-600 dark:text-gray-300 uppercase tracking-wider">
                  Estado
                </th>
                <th scope="col" class="relative px-6 py-4">
                  <span class="sr-only">Acciones</span>
                </th>
              </tr>
            </thead>
            <tbody class="bg-white dark:bg-gray-800 divide-y divide-gray-200 dark:divide-gray-700">
              <tr v-for="company in paginatedCompanies" :key="company.id" class="hover:bg-gray-50 dark:hover:bg-gray-700 transition-colors duration-200">
                <td class="px-6 py-4 whitespace-nowrap">
                  <div class="flex items-center">
                    <div class="flex-shrink-0 h-12 w-12">
                      <div class="h-12 w-12 rounded-xl bg-gradient-to-br from-indigo-100 to-purple-100 dark:from-indigo-900/50 dark:to-purple-900/50 flex items-center justify-center shadow-sm">
                        <Building2 class="h-6 w-6 text-indigo-600 dark:text-indigo-400" />
                      </div>
                    </div>
                    <div class="ml-4">
                      <div class="text-sm font-semibold text-gray-900 dark:text-gray-100 max-w-xs truncate">
                        {{ company.trade_name || company.business_name }}
                      </div>
                      <div v-if="company.trade_name" class="text-sm text-gray-500 dark:text-gray-400 max-w-xs truncate">
                        {{ company.business_name }}
                      </div>
                    </div>
                  </div>
                </td>
                <td class="px-6 py-4 whitespace-nowrap">
                  <div class="text-sm font-mono text-gray-900 dark:text-gray-100 bg-gray-100 dark:bg-gray-700 rounded-md px-2 py-1 inline-block">
                    {{ company.ruc }}
                  </div>
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-500 dark:text-gray-400">
                  <span v-if="company.labor_regimes" class="inline-flex items-center px-3 py-1 rounded-full text-xs font-medium shadow-sm"
                        :class="getRegimeBadgeClass(company.labor_regimes)">
                    {{ company.labor_regimes.abbreviated_name }}
                  </span>
                  <span v-else class="inline-flex items-center px-3 py-1 rounded-full text-xs font-medium bg-gray-100 dark:bg-gray-700 text-gray-600 dark:text-gray-300">
                    Sin régimen
                  </span>
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-sm text-gray-500 dark:text-gray-400">
                  <div class="flex items-center">
                    <MapPin class="h-4 w-4 text-gray-400 dark:text-gray-500 mr-1" />
                    {{ company.district }}, {{ company.province }}
                  </div>
                </td>
                <td class="px-6 py-4 whitespace-nowrap">
                  <span class="inline-flex items-center px-3 py-1 rounded-full text-xs font-medium shadow-sm"
                        :class="company.is_active ? 'bg-green-100 dark:bg-green-900/20 text-green-800 dark:text-green-400 border border-green-200 dark:border-green-700' : 'bg-red-100 dark:bg-red-900/20 text-red-800 dark:text-red-400 border border-red-200 dark:border-red-700'">
                    <div :class="['h-1.5 w-1.5 rounded-full mr-2', company.is_active ? 'bg-green-600 dark:bg-green-400' : 'bg-red-600 dark:bg-red-400']"></div>
                    {{ company.is_active ? 'Activa' : 'Inactiva' }}
                  </span>
                </td>
                <td class="px-6 py-4 whitespace-nowrap text-right text-sm font-medium">
                  <Menu as="div" class="relative inline-block text-left">
                    <MenuButton class="flex items-center justify-center w-8 h-8 text-gray-400 dark:text-gray-500 hover:text-gray-600 dark:hover:text-gray-400 rounded-full hover:bg-gray-100 dark:hover:bg-gray-700 transition-colors duration-200">
                      <span class="sr-only">Abrir menú</span>
                      <MoreVertical class="h-5 w-5" />
                    </MenuButton>
                    <transition
                      enter-active-class="transition ease-out duration-100"
                      enter-from-class="transform opacity-0 scale-95"
                      enter-to-class="transform opacity-100 scale-100"
                      leave-active-class="transition ease-in duration-75"
                      leave-from-class="transform opacity-100 scale-100"
                      leave-to-class="transform opacity-0 scale-95"
                    >
                      <MenuItems class="absolute right-0 z-10 mt-2 w-56 origin-top-right rounded-xl bg-white dark:bg-gray-800 shadow-lg ring-1 ring-black ring-opacity-5 dark:ring-white dark:ring-opacity-10 focus:outline-none border border-gray-200 dark:border-gray-700">
                        <div class="py-2">
                          <MenuItem v-slot="{ active }">
                            <button
                              @click="openEditModal(company)"
                              :class="[active ? 'bg-indigo-50 dark:bg-indigo-900/20 text-indigo-700 dark:text-indigo-400' : 'text-gray-700 dark:text-gray-300', 'flex w-full items-center px-4 py-2.5 text-sm font-medium transition-colors duration-200']"
                            >
                              <Edit class="mr-3 h-4 w-4" />
                              Editar empresa
                            </button>
                          </MenuItem>
                          <MenuItem v-slot="{ active }">
                            <button
                              @click="viewCompanyDetails(company)"
                              :class="[active ? 'bg-blue-50 dark:bg-blue-900/20 text-blue-700 dark:text-blue-400' : 'text-gray-700 dark:text-gray-300', 'flex w-full items-center px-4 py-2.5 text-sm font-medium transition-colors duration-200']"
                            >
                              <Eye class="mr-3 h-4 w-4" />
                              Ver detalles
                            </button>
                          </MenuItem>
                          <MenuItem v-if="companiesStore.canManageCompanies" v-slot="{ active }">
                            <button
                              @click="confirmDelete(company)"
                              :class="[active ? 'bg-red-50 dark:bg-red-900/20 text-red-700 dark:text-red-400' : 'text-gray-700 dark:text-gray-300', 'flex w-full items-center px-4 py-2.5 text-sm font-medium transition-colors duration-200']"
                            >
                              <Trash2 class="mr-3 h-4 w-4" />
                              {{ company.is_active ? 'Desactivar' : 'Activar' }}
                            </button>
                          </MenuItem>
                        </div>
                      </MenuItems>
                    </transition>
                  </Menu>
                </td>
              </tr>
            </tbody>
          </table>
        </div>

        <!-- Enhanced Pagination -->
        <div v-if="totalPages > 1" class="px-6 py-4 bg-gray-50 dark:bg-gray-700 border-t border-gray-200 dark:border-gray-600 flex items-center justify-between">
          <div class="flex-1 flex justify-between sm:hidden">
            <button
              @click="currentPage--"
              :disabled="currentPage === 1"
              class="relative inline-flex items-center px-4 py-2 text-sm font-medium text-gray-700 dark:text-gray-300 bg-white dark:bg-gray-800 border border-gray-300 dark:border-gray-600 rounded-lg hover:bg-gray-50 dark:hover:bg-gray-700 disabled:opacity-50 disabled:cursor-not-allowed transition-all duration-200"
            >
              <ChevronLeft class="h-4 w-4 mr-1" />
              Anterior
            </button>
            <button
              @click="currentPage++"
              :disabled="currentPage === totalPages"
              class="ml-3 relative inline-flex items-center px-4 py-2 text-sm font-medium text-gray-700 dark:text-gray-300 bg-white dark:bg-gray-800 border border-gray-300 dark:border-gray-600 rounded-lg hover:bg-gray-50 dark:hover:bg-gray-700 disabled:opacity-50 disabled:cursor-not-allowed transition-all duration-200"
            >
              Siguiente
              <ChevronRight class="h-4 w-4 ml-1" />
            </button>
          </div>
          <div class="hidden sm:flex-1 sm:flex sm:items-center sm:justify-between">
            <div>
              <p class="text-sm text-gray-700 dark:text-gray-300">
                Mostrando
                <span class="font-semibold text-gray-900 dark:text-gray-100">{{ startIndex + 1 }}</span>
                a
                <span class="font-semibold text-gray-900 dark:text-gray-100">{{ Math.min(endIndex, filteredCompanies.length) }}</span>
                de
                <span class="font-semibold text-gray-900 dark:text-gray-100">{{ filteredCompanies.length }}</span>
                empresas
              </p>
            </div>
            <div>
              <nav class="isolate inline-flex -space-x-px rounded-lg shadow-sm" aria-label="Pagination">
                <button
                  @click="currentPage--"
                  :disabled="currentPage === 1"
                  class="relative inline-flex items-center rounded-l-lg px-3 py-2 text-gray-500 dark:text-gray-400 ring-1 ring-inset ring-gray-300 dark:ring-gray-600 hover:bg-gray-50 dark:hover:bg-gray-700 focus:z-20 focus:outline-offset-0 disabled:opacity-50 disabled:cursor-not-allowed transition-all duration-200"
                >
                  <span class="sr-only">Anterior</span>
                  <ChevronLeft class="h-4 w-4" />
                </button>
                <button
                  v-for="page in visiblePages"
                  :key="page"
                  @click="currentPage = page"
                  :class="[
                    page === currentPage
                      ? 'relative z-10 inline-flex items-center bg-indigo-600 dark:bg-indigo-500 px-4 py-2 text-sm font-semibold text-white focus:z-20 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-indigo-600 dark:focus-visible:outline-indigo-400'
                      : 'relative inline-flex items-center px-4 py-2 text-sm font-semibold text-gray-900 dark:text-gray-100 ring-1 ring-inset ring-gray-300 dark:ring-gray-600 hover:bg-gray-50 dark:hover:bg-gray-700 focus:z-20 focus:outline-offset-0 transition-all duration-200'
                  ]"
                >
                  {{ page }}
                </button>
                <button
                  @click="currentPage++"
                  :disabled="currentPage === totalPages"
                  class="relative inline-flex items-center rounded-r-lg px-3 py-2 text-gray-500 dark:text-gray-400 ring-1 ring-inset ring-gray-300 dark:ring-gray-600 hover:bg-gray-50 dark:hover:bg-gray-700 focus:z-20 focus:outline-offset-0 disabled:opacity-50 disabled:cursor-not-allowed transition-all duration-200"
                >
                  <span class="sr-only">Siguiente</span>
                  <ChevronRight class="h-4 w-4" />
                </button>
              </nav>
            </div>
          </div>
        </div>
      </div>

      <!-- Enhanced Empty State -->
      <div v-else class="bg-white dark:bg-gray-800 rounded-xl shadow-sm border border-gray-200 dark:border-gray-700 text-center py-12">
        <div class="mx-auto max-w-md">
          <div class="mx-auto h-24 w-24 bg-gradient-to-br from-gray-100 to-gray-200 dark:from-gray-700 dark:to-gray-800 rounded-full flex items-center justify-center mb-6">
            <Building2 class="h-12 w-12 text-gray-400 dark:text-gray-500" />
          </div>
          <h3 class="text-lg font-semibold text-gray-900 dark:text-gray-100 mb-2">
            {{ searchQuery || selectedRegimeFilter || selectedStatusFilter ? 'No se encontraron empresas' : 'No hay empresas registradas' }}
          </h3>
          <p class="text-gray-500 dark:text-gray-400 mb-6">
            {{ searchQuery || selectedRegimeFilter || selectedStatusFilter
              ? 'Intenta ajustar los filtros de búsqueda para encontrar lo que buscas.'
              : 'Comienza agregando la primera empresa al sistema para gestionar empleados y nóminas.'
            }}
          </p>
          <div v-if="companiesStore.canManageCompanies && !searchQuery && !selectedRegimeFilter && !selectedStatusFilter" class="space-y-3">
            <button
              type="button"
              @click="openCreateModal"
              class="inline-flex items-center rounded-lg bg-indigo-600 dark:bg-indigo-500 px-4 py-2.5 text-sm font-semibold text-white shadow-sm hover:bg-indigo-700 dark:hover:bg-indigo-600 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-indigo-600 dark:focus-visible:outline-indigo-400 transition-all duration-200"
            >
              <Plus class="h-5 w-5 mr-2" />
              Crear Primera Empresa
            </button>
            <p class="text-xs text-gray-400 dark:text-gray-500">
              Al crear una empresa podrás gestionar empleados, planillas y beneficios.
            </p>
          </div>
          <div v-else-if="searchQuery || selectedRegimeFilter || selectedStatusFilter" class="space-x-3">
            <button
              @click="clearFilters"
              class="inline-flex items-center rounded-lg border border-gray-300 dark:border-gray-600 bg-white dark:bg-gray-800 px-4 py-2.5 text-sm font-medium text-gray-700 dark:text-gray-300 shadow-sm hover:bg-gray-50 dark:hover:bg-gray-700 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-indigo-600 dark:focus-visible:outline-indigo-400 transition-all duration-200"
            >
              <X class="h-4 w-4 mr-2" />
              Limpiar Filtros
            </button>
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
          <div class="fixed inset-0 bg-gray-500 dark:bg-gray-900 bg-opacity-75 dark:bg-opacity-75 transition-opacity" />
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
              <DialogPanel class="relative transform overflow-hidden rounded-lg bg-white dark:bg-gray-800 px-4 pb-4 pt-5 text-left shadow-xl transition-all sm:my-8 sm:w-full sm:max-w-4xl sm:p-6">
                <div>
                  <div class="mt-3 text-center sm:mt-0 sm:text-left">
                    <DialogTitle as="h3" class="text-lg font-semibold leading-6 text-gray-900 dark:text-gray-100 mb-6">
                      {{ isEditing ? 'Editar Empresa' : 'Nueva Empresa' }}
                    </DialogTitle>
                    <div class="mt-2">
                      <CompanyForm
                        :company="selectedCompany"
                        :is-editing="isEditing"
                        @submit="handleFormSubmit"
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
          <div class="fixed inset-0 bg-gray-500 dark:bg-gray-900 bg-opacity-75 dark:bg-opacity-75 transition-opacity" />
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
              <DialogPanel class="relative transform overflow-hidden rounded-lg bg-white dark:bg-gray-800 px-4 pb-4 pt-5 text-left shadow-xl transition-all sm:my-8 sm:w-full sm:max-w-lg sm:p-6">
                <div class="sm:flex sm:items-start">
                  <div class="mx-auto flex h-12 w-12 flex-shrink-0 items-center justify-center rounded-full bg-red-100 dark:bg-red-900/20 sm:mx-0 sm:h-10 sm:w-10">
                    <AlertTriangle class="h-6 w-6 text-red-600 dark:text-red-400" />
                  </div>
                  <div class="mt-3 text-center sm:ml-4 sm:mt-0 sm:text-left">
                    <DialogTitle as="h3" class="text-base font-semibold leading-6 text-gray-900 dark:text-gray-100">
                      {{ companyToDelete?.is_active ? 'Desactivar empresa' : 'Activar empresa' }}
                    </DialogTitle>
                    <div class="mt-2">
                      <p class="text-sm text-gray-500 dark:text-gray-400">
                        ¿Estás seguro de que deseas {{ companyToDelete?.is_active ? 'desactivar' : 'activar' }} la empresa
                        <strong>{{ companyToDelete?.business_name }}</strong>?
                        {{ companyToDelete?.is_active ? 'Esta acción ocultará la empresa del sistema.' : 'Esta acción restaurará la empresa en el sistema.' }}
                      </p>
                    </div>
                  </div>
                </div>
                <div class="mt-5 sm:mt-4 sm:flex sm:flex-row-reverse">
                  <button
                    type="button"
                    @click="handleDelete"
                    :disabled="deleteLoading"
                    class="inline-flex w-full justify-center rounded-md bg-red-600 dark:bg-red-500 px-3 py-2 text-sm font-semibold text-white shadow-sm hover:bg-red-500 dark:hover:bg-red-600 sm:ml-3 sm:w-auto disabled:opacity-50 disabled:cursor-not-allowed"
                  >
                    <span v-if="deleteLoading">
                      <svg class="animate-spin -ml-1 mr-3 h-5 w-5 text-white" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
                        <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
                        <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
                      </svg>
                      Procesando...
                    </span>
                    <span v-else>
                      {{ companyToDelete?.is_active ? 'Desactivar' : 'Activar' }}
                    </span>
                  </button>
                  <button
                    type="button"
                    @click="showDeleteModal = false"
                    class="mt-3 inline-flex w-full justify-center rounded-md bg-white dark:bg-gray-700 px-3 py-2 text-sm font-semibold text-gray-900 dark:text-gray-100 shadow-sm ring-1 ring-inset ring-gray-300 dark:ring-gray-600 hover:bg-gray-50 dark:hover:bg-gray-600 sm:mt-0 sm:w-auto"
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
  AlertTriangle,
  Building2,
  ChevronLeft,
  ChevronRight,
  Edit,
  Eye,
  MapPin,
  MoreVertical,
  Plus,
  RotateCcw,
  Search,
  Trash2,
  Users,
  X,
} from 'lucide-vue-next'
import { useCompaniesStore } from '@/stores/companies'
import { useSupabase } from '@/composables/useSupabase'
import CompanyForm from '@/components/forms/CompanyForm.vue'
import type { Database } from '@/utils/supabase'

type Company = Database['public']['Tables']['companies']['Row'] & {
  labor_regimes?: {
    id: string
    name: string
    abbreviated_name: string
    remype_max_uit: number | null
  } | null
}
type LaborRegime = Database['public']['Tables']['labor_regimes']['Row']

const router = useRouter()
const companiesStore = useCompaniesStore()
const { supabase } = useSupabase()

// State
const searchQuery = ref('')
const selectedRegimeFilter = ref('')
const selectedStatusFilter = ref('')
const currentPage = ref(1)
const itemsPerPage = 10

// Modal state
const showModal = ref(false)
const showDeleteModal = ref(false)
const selectedCompany = ref<Company | null>(null)
const companyToDelete = ref<Company | null>(null)
const isEditing = ref(false)
const deleteLoading = ref(false)

// Data
const laborRegimes = ref<LaborRegime[]>([])

// Load initial data
onMounted(async () => {
  await Promise.all([
    companiesStore.fetchCompanies(),
    loadLaborRegimes()
  ])
})

// Load labor regimes for filter
async function loadLaborRegimes() {
  try {
    const { data, error } = await supabase
      .from('labor_regimes')
      .select('*')
      .eq('is_active', true)
      .order('name')

    if (error) throw error

    laborRegimes.value = data || []
  } catch (err) {
    console.error('Error loading labor regimes:', err)
  }
}

// Computed properties
const filteredCompanies = computed(() => {
  let filtered = companiesStore.companies

  // Apply search filter
  if (searchQuery.value) {
    const query = searchQuery.value.toLowerCase()
    filtered = filtered.filter(company =>
      company.ruc.toLowerCase().includes(query) ||
      company.business_name.toLowerCase().includes(query) ||
      (company.trade_name && company.trade_name.toLowerCase().includes(query))
    )
  }

  // Apply regime filter
  if (selectedRegimeFilter.value) {
    filtered = filtered.filter(company =>
      company.labor_regime_id === selectedRegimeFilter.value
    )
  }

  // Apply status filter
  if (selectedStatusFilter.value) {
    if (selectedStatusFilter.value === 'active') {
      filtered = filtered.filter(company => company.is_active)
    } else if (selectedStatusFilter.value === 'inactive') {
      filtered = filtered.filter(company => !company.is_active)
    }
  }

  return filtered
})

const activeCompaniesCount = computed(() =>
  companiesStore.companies.filter(company => company.is_active).length
)

const remypeCompaniesCount = computed(() =>
  companiesStore.companies.filter(company =>
    company.labor_regimes?.abbreviated_name?.includes('REMYPE')
  ).length
)

const limaCompaniesCount = computed(() =>
  companiesStore.companies.filter(company =>
    company.province?.toLowerCase().includes('lima')
  ).length
)

const totalPages = computed(() => Math.ceil(filteredCompanies.value.length / itemsPerPage))

const startIndex = computed(() => (currentPage.value - 1) * itemsPerPage)
const endIndex = computed(() => startIndex.value + itemsPerPage)

const paginatedCompanies = computed(() =>
  filteredCompanies.value.slice(startIndex.value, endIndex.value)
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

// Helper functions
function getRegimeBadgeClass(regime: { name: string; abbreviated_name: string } | null | undefined) {
  if (!regime) return 'bg-gray-100 text-gray-800'

  if (regime.abbreviated_name.includes('REMYPE')) {
    return 'bg-blue-100 text-blue-800'
  } else if (regime.abbreviated_name.includes('GENERAL')) {
    return 'bg-green-100 text-green-800'
  } else if (regime.abbreviated_name.includes('CONSTRUCCIÓN')) {
    return 'bg-orange-100 text-orange-800'
  } else if (regime.abbreviated_name.includes('MINERO')) {
    return 'bg-yellow-100 text-yellow-800'
  }

  return 'bg-gray-100 text-gray-800'
}

// Modal functions
function openCreateModal() {
  selectedCompany.value = null
  isEditing.value = false
  showModal.value = true
}

function openEditModal(company: Company) {
  selectedCompany.value = company
  isEditing.value = true
  showModal.value = true
}

function closeModal() {
  showModal.value = false
  selectedCompany.value = null
  isEditing.value = false
}

function confirmDelete(company: Company) {
  companyToDelete.value = company
  showDeleteModal.value = true
}

// Action handlers
async function refreshData() {
  await Promise.all([
    companiesStore.fetchCompanies(),
    loadLaborRegimes()
  ])
}

async function handleFormSubmit() {
  // Refresh the companies list
  await companiesStore.fetchCompanies()
  closeModal()
}

async function handleDelete() {
  if (!companyToDelete.value) return

  deleteLoading.value = true
  try {
    const success = await companiesStore.deleteCompany(companyToDelete.value.id)
    if (success) {
      showDeleteModal.value = false
      companyToDelete.value = null
      // Refresh the list
      await companiesStore.fetchCompanies()
    }
  } catch (err) {
    console.error('Error deleting company:', err)
  } finally {
    deleteLoading.value = false
  }
}

function viewCompanyDetails(company: Company) {
  // Navigate to company detail view (to be implemented)
  router.push(`/companies/${company.id}`)
}

function clearFilters() {
  searchQuery.value = ''
  selectedRegimeFilter.value = ''
  selectedStatusFilter.value = ''
  currentPage.value = 1
}

// Watch for search/filter changes to reset pagination and improve reactivity
watch([searchQuery, selectedRegimeFilter, selectedStatusFilter], () => {
  currentPage.value = 1
}, { immediate: false })

// Auto-refresh data when becoming visible
watch(() => companiesStore.companies, () => {
  // Auto-scroll to top when companies list changes
  window.scrollTo({ top: 0, behavior: 'smooth' })
}, { flush: 'post' })

onMounted(() => {
  // Load initial data
  Promise.all([
    companiesStore.fetchCompanies(),
    loadLaborRegimes()
  ])
})
</script>
