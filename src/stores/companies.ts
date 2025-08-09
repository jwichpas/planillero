import { defineStore } from 'pinia'
import { ref, readonly, computed } from 'vue'
import { useSupabase } from '@/composables/useSupabase'
import { useAuthStore } from './auth'
import type { Database } from '@/utils/supabase'

type Company = Database['public']['Tables']['companies']['Row']
type CompanyInsert = Database['public']['Tables']['companies']['Insert']
type CompanyUpdate = Database['public']['Tables']['companies']['Update']

// Simplified user company type
type UserCompany = {
  id: string
  user_id: string
  company_id: string
  role: string
  is_active: boolean | null
  companies?: {
    id: string
    ruc: string
    business_name: string
    trade_name: string | null
    is_active: boolean | null
  }
}

// Company with optional labor regime data from JOIN
type CompanyWithRegime = Company & {
  labor_regimes?: {
    id: string
    name: string
    abbreviated_name: string
    remype_max_uit: number | null
  } | null
}

export const useCompaniesStore = defineStore('companies', () => {
  const { supabase } = useSupabase()
  const authStore = useAuthStore()

  // State
  const companies = ref<CompanyWithRegime[]>([])
  const userCompanies = ref<UserCompany[]>([])
  const loading = ref(false)
  const error = ref<string | null>(null)

  // Getters
  const activeCompany = computed(() => {
    if (!authStore.currentCompanyId) return null
    return companies.value.find((c) => c.id === authStore.currentCompanyId) || null
  })

  const canManageCompanies = computed(() => {
    return authStore.hasPermission('manage_companies')
  })

  // Actions
  async function fetchCompanies() {
    loading.value = true
    error.value = null

    try {
      // Fetch companies based on user permissions
      // RLS policies will automatically filter based on company_users table
      const { data, error: fetchError } = await supabase
        .from('companies')
        .select(
          `
          *,
          labor_regimes (
            id,
            name,
            abbreviated_name,
            remype_max_uit
          )
        `,
        )
        .eq('is_active', true)
        .order('business_name')

      if (fetchError) throw fetchError

      companies.value = data || []
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error fetching companies'
      console.error('Error fetching companies:', err)
    } finally {
      loading.value = false
    }
  }

  async function fetchUserCompanies() {
    loading.value = true
    error.value = null

    try {
      if (!authStore.user?.id) {
        throw new Error('Usuario no autenticado')
      }

      const { data, error: fetchError } = await supabase
        .from('company_users')
        .select(
          `
          *,
          companies (
            id,
            ruc,
            business_name,
            trade_name,
            is_active
          )
        `,
        )
        .eq('user_id', authStore.user.id)
        .eq('is_active', true)

      if (fetchError) throw fetchError

      userCompanies.value = (data || []) as UserCompany[]
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error fetching user companies'
      console.error('Error fetching user companies:', err)
    } finally {
      loading.value = false
    }
  }

  async function getCompanyById(id: string): Promise<Company | null> {
    try {
      const { data, error: fetchError } = await supabase
        .from('companies')
        .select('*')
        .eq('id', id)
        .single()

      if (fetchError) throw fetchError

      return data
    } catch (err) {
      console.error('Error fetching company:', err)
      return null
    }
  }

  async function createCompany(companyData: CompanyInsert): Promise<Company | null> {
    loading.value = true
    error.value = null

    try {
      // Check if user has permission to create companies
      if (!canManageCompanies.value) {
        throw new Error('No tienes permisos para crear empresas')
      }

      // Validate RUC before creating
      const isValidRUC = await validateRUC(companyData.ruc || '')
      if (!isValidRUC) {
        throw new Error('RUC inválido o ya existe')
      }

      // Use direct insert instead of RPC for now
      const { data: insertData, error: insertError } = await supabase
        .from('companies')
        .insert({
          ...companyData,
          created_at: new Date().toISOString(),
          updated_at: new Date().toISOString(),
        })
        .select(
          `
          *,
          labor_regimes (
            id,
            name,
            abbreviated_name,
            remype_max_uit
          )
        `,
        )
        .single()

      if (insertError) throw insertError

      const newCompany = insertData as CompanyWithRegime
      companies.value.push(newCompany)

      // Refresh user companies to include the new one
      await fetchUserCompanies()

      return newCompany as Company
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error creating company'
      console.error('Error creating company:', err)
      return null
    } finally {
      loading.value = false
    }
  }

  async function updateCompany(id: string, updates: CompanyUpdate): Promise<Company | null> {
    loading.value = true
    error.value = null

    try {
      // Check if user has permission to update companies using local auth logic
      if (!authStore.hasPermission('manage_companies')) {
        throw new Error('No tienes permisos para actualizar esta empresa')
      }

      const { data, error: updateError } = await supabase
        .from('companies')
        .update({
          ...updates,
          updated_at: new Date().toISOString(),
        })
        .eq('id', id)
        .select(
          `
          *,
          labor_regimes (
            id,
            name,
            abbreviated_name,
            remype_max_uit
          )
        `,
        )
        .single()

      if (updateError) throw updateError

      // Update local state
      const index = companies.value.findIndex((c) => c.id === id)
      if (index !== -1) {
        companies.value[index] = data
      }

      return data
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error updating company'
      console.error('Error updating company:', err)
      return null
    } finally {
      loading.value = false
    }
  }

  async function deleteCompany(id: string): Promise<boolean> {
    loading.value = true
    error.value = null

    try {
      // Check if user has permission to delete companies using local auth logic
      if (!authStore.hasPermission('manage_companies')) {
        throw new Error('No tienes permisos para eliminar esta empresa')
      }

      // Soft delete by setting is_active to false
      const { error: deleteError } = await supabase
        .from('companies')
        .update({
          is_active: false,
          updated_at: new Date().toISOString(),
        })
        .eq('id', id)

      if (deleteError) throw deleteError

      // Remove from local state
      companies.value = companies.value.filter((c) => c.id !== id)
      return true
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error deleting company'
      console.error('Error deleting company:', err)
      return false
    } finally {
      loading.value = false
    }
  }

  async function validateRUC(ruc: string): Promise<boolean> {
    // Basic RUC validation for Peru
    if (!/^\d{11}$/.test(ruc)) {
      return false
    }

    // Check if RUC already exists
    try {
      const { data, error: checkError } = await supabase
        .from('companies')
        .select('id')
        .eq('ruc', ruc)
        .eq('is_active', true)

      if (checkError) throw checkError

      return data.length === 0
    } catch (err) {
      console.error('Error validating RUC:', err)
      return false
    }
  }

  async function setActiveCompany(companyId: string): Promise<boolean> {
    try {
      // Check if user has access to this company
      const userCompany = userCompanies.value.find(
        (uc) => uc.company_id === companyId && uc.is_active,
      )
      if (!userCompany) {
        throw new Error('No tienes acceso a esta empresa')
      }

      // Set the active company in auth store
      authStore.setCurrentCompany(companyId)
      return true
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error setting active company'
      console.error('Error setting active company:', err)
      return false
    }
  }

  async function validateREMYPELimits(companyId: string, annualSales: number): Promise<boolean> {
    try {
      const company = companies.value.find((c) => c.id === companyId)
      if (!company || !company.labor_regime_id) return true

      // Get labor regime info
      const { data: regime, error: regimeError } = await supabase
        .from('labor_regimes')
        .select('remype_max_uit, is_remype')
        .eq('id', company.labor_regime_id)
        .single()

      if (regimeError || !regime || !regime.is_remype) return true

      // Get current UIT value
      const { data: uitParam, error: uitError } = await supabase
        .from('legal_parameters')
        .select('parameter_value')
        .eq('parameter_key', 'UIT')
        .eq('is_active', true)
        .order('effective_date', { ascending: false })
        .limit(1)
        .single()

      if (uitError || !uitParam) return true

      const maxSales = uitParam.parameter_value * (regime.remype_max_uit || 0)
      return annualSales <= maxSales
    } catch (err) {
      console.error('Error validating REMYPE limits:', err)
      return false
    }
  }

  function clearError() {
    error.value = null
  }

  return {
    // State
    companies: readonly(companies),
    userCompanies: readonly(userCompanies),
    loading: readonly(loading),
    error: readonly(error),

    // Getters
    activeCompany,
    canManageCompanies,

    // Actions
    fetchCompanies,
    fetchUserCompanies,
    getCompanyById,
    createCompany,
    updateCompany,
    deleteCompany,
    setActiveCompany,
    validateRUC,
    validateREMYPELimits,
    clearError,
  }
})
