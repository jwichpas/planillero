<template>
  <Listbox v-model="selectedCompany" @update:model-value="handleCompanyChange">
    <div class="relative">
      <ListboxLabel class="block text-xs font-medium text-gray-700 mb-1">
        Empresa Activa
      </ListboxLabel>
      <ListboxButton
        class="relative w-full cursor-pointer rounded-md bg-white py-2 pl-3 pr-10 text-left border border-gray-300 focus:outline-none focus:ring-2 focus:ring-indigo-500 focus:border-indigo-500 sm:text-sm"
        :disabled="companiesStore.loading"
      >
        <span class="block truncate">
          <span v-if="companiesStore.loading" class="text-gray-500">Cargando...</span>
          <span v-else-if="currentCompanyDisplay">{{ currentCompanyDisplay }}</span>
          <span v-else class="text-gray-500">Seleccionar empresa</span>
        </span>
        <span class="pointer-events-none absolute inset-y-0 right-0 flex items-center pr-2">
          <ChevronsUpDown class="h-4 w-4 text-gray-400" />
        </span>
      </ListboxButton>

      <transition
        leave-active-class="transition duration-100 ease-in"
        leave-from-class="opacity-100"
        leave-to-class="opacity-0"
      >
        <ListboxOptions
          class="absolute z-10 mt-1 max-h-60 w-full overflow-auto rounded-md bg-white py-1 text-base shadow-lg ring-1 ring-black ring-opacity-5 focus:outline-none sm:text-sm"
        >
          <ListboxOption
            v-for="userCompany in companiesStore.userCompanies"
            :key="userCompany.company_id"
            :value="userCompany.company_id"
            :disabled="!userCompany.is_active"
            v-slot="{ active, selected }"
          >
            <li
              :class="[
                active ? 'bg-indigo-100 text-indigo-900' : 'text-gray-900',
                !userCompany.is_active ? 'opacity-50 cursor-not-allowed' : 'cursor-pointer',
                'relative select-none py-2 pl-10 pr-4'
              ]"
            >
              <div class="flex flex-col">
                <span
                  :class="[
                    selected ? 'font-medium' : 'font-normal',
                    'block truncate'
                  ]"
                >
                  {{ getCompanyDisplayName(userCompany) }}
                </span>
                <span class="text-xs text-gray-500 truncate">
                  {{ userCompany.role }} • RUC: {{ getCompanyRUC(userCompany) }}
                </span>
              </div>
              <span
                v-if="selected"
                class="absolute inset-y-0 left-0 flex items-center pl-3 text-indigo-600"
              >
                <Check class="h-4 w-4" />
              </span>
              <span
                v-if="!userCompany.is_active"
                class="absolute inset-y-0 right-0 flex items-center pr-3 text-gray-400"
              >
                <span class="text-xs">(Inactiva)</span>
              </span>
            </li>
          </ListboxOption>

          <!-- Empty state -->
          <div v-if="companiesStore.userCompanies.length === 0 && !companiesStore.loading"
               class="px-4 py-2 text-sm text-gray-500 text-center">
            No tienes empresas asignadas
          </div>
        </ListboxOptions>
      </transition>
    </div>
  </Listbox>
</template>

<script setup lang="ts">
import { computed, onMounted } from 'vue'
import {
  Listbox,
  ListboxButton,
  ListboxLabel,
  ListboxOption,
  ListboxOptions,
} from '@headlessui/vue'
import { Check, ChevronsUpDown } from 'lucide-vue-next'
import { useAuthStore } from '@/stores/auth'
import { useCompaniesStore } from '@/stores/companies'

const authStore = useAuthStore()
const companiesStore = useCompaniesStore()

// Load user companies on mount
onMounted(async () => {
  if (authStore.isAuthenticated) {
    await companiesStore.fetchUserCompanies()
  }
})

// Current selected company
const selectedCompany = computed({
  get: () => authStore.currentCompanyId,
  set: () => {
    // This will be handled by handleCompanyChange
  }
})

// Get display name for current company
const currentCompanyDisplay = computed(() => {
  if (!authStore.currentCompanyId) return null

  const userCompany = companiesStore.userCompanies.find(
    uc => uc.company_id === authStore.currentCompanyId
  )

  if (!userCompany) return null

  return getCompanyDisplayName(userCompany)
})

// Helper function to get company display name
const getCompanyDisplayName = (userCompany: any) => {
  if (userCompany.companies) {
    return userCompany.companies.trade_name || userCompany.companies.business_name
  }
  return 'Empresa'
}

// Helper function to get company RUC
const getCompanyRUC = (userCompany: any) => {
  if (userCompany.companies) {
    return userCompany.companies.ruc
  }
  return 'N/A'
}

// Handle company change
const handleCompanyChange = async (companyId: string) => {
  if (companyId && companyId !== authStore.currentCompanyId) {
    const success = await companiesStore.setActiveCompany(companyId)
    if (success) {
      // Refresh the page to update all data for the new company context
      window.location.reload()
    } else {
      // Show error message if needed
      console.error('Failed to change company')
    }
  }
}
</script>
