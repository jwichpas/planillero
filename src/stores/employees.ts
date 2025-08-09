import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { useSupabase } from '@/composables/useSupabase'
import { useAuth } from '@/composables/useAuth'
import type { Database } from '@/utils/supabase'

type Employee = Database['public']['Tables']['employees']['Row']
type EmployeeInsert = Database['public']['Tables']['employees']['Insert']
type EmployeeUpdate = Database['public']['Tables']['employees']['Update']

// Catalog types
type DocumentType = Database['public']['Tables']['sunat_document_types']['Row']
type LaborRegime = Database['public']['Tables']['labor_regimes']['Row']
type PensionSystem = Database['public']['Tables']['pension_systems']['Row']
type HealthSystem = Database['public']['Tables']['health_systems']['Row']
type Country = Database['public']['Tables']['countries']['Row']
type FinancialEntity = Database['public']['Tables']['financial_entities']['Row']
type AccountType = Database['public']['Tables']['account_types']['Row']
type EmployeeLaborHistory = Database['public']['Tables']['employee_labor_history']['Row']

// Extended employee type with relations
interface EmployeeWithRelations extends Employee {
  labor_regimes?: Partial<LaborRegime>
  document_types?: Partial<DocumentType>
  pension_systems?: Partial<PensionSystem>
  health_systems?: Partial<HealthSystem>
  countries?: Partial<Country>
  financial_entities?: Partial<FinancialEntity>
  account_types?: Partial<AccountType>
}

export const useEmployeesStore = defineStore('employees', () => {
  const { supabase } = useSupabase()
  const { currentCompanyId } = useAuth()

  // State
  const employees = ref<EmployeeWithRelations[]>([])
  const loading = ref(false)
  const error = ref<string | null>(null)

  // Catalog state
  const documentTypes = ref<DocumentType[]>([])
  const laborRegimes = ref<LaborRegime[]>([])
  const pensionSystems = ref<PensionSystem[]>([])
  const healthSystems = ref<HealthSystem[]>([])
  const countries = ref<Country[]>([])
  const financialEntities = ref<FinancialEntity[]>([])
  const accountTypes = ref<AccountType[]>([])
  const catalogsLoaded = ref(false)

  // Getters
  const activeEmployees = computed(() =>
    employees.value.filter((emp) => emp.is_active && emp.status === '01'),
  )

  const employeesByRegime = computed(() => {
    const grouped: Record<string, EmployeeWithRelations[]> = {}
    activeEmployees.value.forEach((emp) => {
      if (!grouped[emp.labor_regime_id]) {
        grouped[emp.labor_regime_id] = []
      }
      grouped[emp.labor_regime_id].push(emp)
    })
    return grouped
  })

  const employeesWithFamilyAllowance = computed(() =>
    activeEmployees.value.filter(
      (emp) => emp.has_family_allowance && (emp.family_allowance_children || 0) > 0,
    ),
  )

  const remypeEmployees = computed(() =>
    activeEmployees.value.filter((emp) => emp.labor_regimes?.is_remype),
  )

  // Actions
  async function loadCatalogs() {
    if (catalogsLoaded.value) return

    try {
      const [
        documentTypesResult,
        laborRegimesResult,
        pensionSystemsResult,
        healthSystemsResult,
        countriesResult,
        financialEntitiesResult,
        accountTypesResult,
      ] = await Promise.all([
        supabase.from('sunat_document_types').select('*').eq('is_active', true).order('code'),
        supabase.from('labor_regimes').select('*').eq('is_active', true).order('code'),
        supabase.from('pension_systems').select('*').eq('is_active', true).order('code'),
        supabase.from('health_systems').select('*').eq('is_active', true).order('code'),
        supabase.from('countries').select('*').order('name'),
        supabase.from('financial_entities').select('*').eq('is_active', true).order('name'),
        supabase.from('account_types').select('*').eq('is_active', true).order('code'),
      ])

      if (documentTypesResult.error) throw documentTypesResult.error
      if (laborRegimesResult.error) throw laborRegimesResult.error
      if (pensionSystemsResult.error) throw pensionSystemsResult.error
      if (healthSystemsResult.error) throw healthSystemsResult.error
      if (countriesResult.error) throw countriesResult.error
      if (financialEntitiesResult.error) throw financialEntitiesResult.error
      if (accountTypesResult.error) throw accountTypesResult.error

      documentTypes.value = documentTypesResult.data || []
      laborRegimes.value = laborRegimesResult.data || []
      pensionSystems.value = pensionSystemsResult.data || []
      healthSystems.value = healthSystemsResult.data || []
      countries.value = countriesResult.data || []
      financialEntities.value = financialEntitiesResult.data || []
      accountTypes.value = accountTypesResult.data || []

      catalogsLoaded.value = true
    } catch (err) {
      console.error('Error loading catalogs:', err)
      error.value = err instanceof Error ? err.message : 'Error loading catalogs'
    }
  }
  async function fetchEmployees() {
    if (!currentCompanyId.value) {
      console.warn('No current company selected')
      return
    }

    loading.value = true
    error.value = null

    try {
      const { data, error: fetchError } = await supabase
        .from('employees')
        .select(
          `
          *,
          labor_regimes:labor_regime_id (
            id,
            code,
            name,
            abbreviated_name,
            vacation_days,
            gratification_months,
            cts_months,
            is_remype,
            remype_max_uit
          ),
          document_types:document_type_id (
            id,
            code,
            description
          ),
          pension_systems:pension_system_id (
            id,
            code,
            name,
            contribution_rate
          ),
          health_systems:health_system_id (
            id,
            code,
            name,
            contribution_rate
          ),
          countries:country_id (
            id,
            code,
            name
          ),
          financial_entities:financial_entity_id (
            id,
            code,
            name,
            type
          ),
          account_types:account_type_id (
            id,
            code,
            name
          )
        `,
        )
        .eq('company_id', currentCompanyId.value)
        .eq('is_active', true)
        .order('last_name')

      if (fetchError) throw fetchError

      employees.value = (data as EmployeeWithRelations[]) || []
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error fetching employees'
      console.error('Error fetching employees:', err)
    } finally {
      loading.value = false
    }
  }

  async function getEmployeeById(id: string): Promise<Employee | null> {
    try {
      const { data, error: fetchError } = await supabase
        .from('employees')
        .select(
          `
          *,
          labor_regimes:labor_regime_id (
            id,
            name,
            abbreviated_name,
            vacation_days,
            gratification_months,
            cts_months
          ),
          document_types:document_type_id (
            id,
            code,
            description
          ),
          pension_systems:pension_system_id (
            id,
            name,
            contribution_rate
          ),
          health_systems:health_system_id (
            id,
            name,
            contribution_rate
          )
        `,
        )
        .eq('id', id)
        .single()

      if (fetchError) throw fetchError

      return data
    } catch (err) {
      console.error('Error fetching employee:', err)
      return null
    }
  }

  async function createEmployee(employeeData: EmployeeInsert): Promise<Employee | null> {
    if (!currentCompanyId.value) {
      error.value = 'No current company selected'
      return null
    }

    loading.value = true
    error.value = null

    try {
      // Get current user
      const { data: { user } } = await supabase.auth.getUser()
      if (!user) throw new Error('User not authenticated')

      // Ensure company_id and created_by are set
      const dataWithCompany = {
        ...employeeData,
        company_id: currentCompanyId.value,
        created_by: user.id
      }

      const { data, error: createError } = await supabase
        .from('employees')
        .insert(dataWithCompany)
        .select()
        .single()

      if (createError) throw createError

      const newEmployee = data as Employee
      employees.value.push(newEmployee)
      return newEmployee
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error creating employee'
      console.error('Error creating employee:', err)
      return null
    } finally {
      loading.value = false
    }
  }

  async function updateEmployee(id: string, updates: EmployeeUpdate): Promise<Employee | null> {
    loading.value = true
    error.value = null

    try {
      const { data, error: updateError } = await supabase
        .from('employees')
        .update({
          ...updates,
          updated_at: new Date().toISOString(),
        })
        .eq('id', id)
        .select()
        .single()

      if (updateError) throw updateError

      // Update local state
      const index = employees.value.findIndex((e) => e.id === id)
      if (index !== -1) {
        employees.value[index] = data
      }

      return data
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error updating employee'
      console.error('Error updating employee:', err)
      return null
    } finally {
      loading.value = false
    }
  }

  async function deleteEmployee(id: string): Promise<boolean> {
    loading.value = true
    error.value = null

    try {
      // Soft delete by setting is_active to false
      const { error: deleteError } = await supabase
        .from('employees')
        .update({
          is_active: false,
          updated_at: new Date().toISOString(),
        })
        .eq('id', id)

      if (deleteError) throw deleteError

      // Remove from local state
      employees.value = employees.value.filter((e) => e.id !== id)
      return true
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error deleting employee'
      console.error('Error deleting employee:', err)
      return false
    } finally {
      loading.value = false
    }
  }

  async function validateDocumentNumber(
    documentTypeId: string,
    documentNumber: string,
    excludeId?: string,
  ): Promise<boolean> {
    if (!currentCompanyId.value) return false

    try {
      let query = supabase
        .from('employees')
        .select('id')
        .eq('company_id', currentCompanyId.value)
        .eq('document_type_id', documentTypeId)
        .eq('document_number', documentNumber)
        .eq('is_active', true)

      if (excludeId) {
        query = query.neq('id', excludeId)
      }

      const { data, error: checkError } = await query

      if (checkError) throw checkError

      return data.length === 0
    } catch (err) {
      console.error('Error validating document number:', err)
      return false
    }
  }

  async function searchEmployees(searchTerm: string): Promise<Employee[]> {
    if (!currentCompanyId.value || !searchTerm.trim()) {
      return employees.value
    }

    try {
      const { data, error: searchError } = await supabase
        .from('employees')
        .select('*')
        .eq('company_id', currentCompanyId.value)
        .eq('is_active', true)
        .or(
          `full_name.ilike.%${searchTerm}%,document_number.ilike.%${searchTerm}%,email.ilike.%${searchTerm}%`,
        )
        .order('last_name')

      if (searchError) throw searchError

      return data || []
    } catch (err) {
      console.error('Error searching employees:', err)
      return []
    }
  }

  async function getEmployeeTRegistroData(employeeId: string) {
    try {
      const { data, error: fetchError } = await supabase.rpc('get_employee_t_registro_data', {
        employee_uuid: employeeId,
      })

      if (fetchError) throw fetchError

      return data
    } catch (err) {
      console.error('Error getting T-Registro data:', err)
      return null
    }
  }

  async function calculateFamilyAllowance(employeeId: string): Promise<number> {
    try {
      const { data, error: calcError } = await supabase.rpc('calculate_family_allowance', {
        employee_uuid: employeeId,
      })

      if (calcError) throw calcError

      return data || 0
    } catch (err) {
      console.error('Error calculating family allowance:', err)
      return 0
    }
  }

  async function getEmployeeLaborHistory(employeeId: string): Promise<EmployeeLaborHistory[]> {
    try {
      const { data, error: historyError } = await supabase
        .from('employee_labor_history')
        .select(
          `
          *,
          labor_regimes:labor_regime_id (
            id,
            code,
            name,
            abbreviated_name
          )
        `,
        )
        .eq('employee_id', employeeId)
        .order('effective_date', { ascending: false })

      if (historyError) throw historyError

      return data || []
    } catch (err) {
      console.error('Error fetching labor history:', err)
      return []
    }
  }

  async function canChangeLaborRegime(employeeId: string, newRegimeCode: string): Promise<boolean> {
    try {
      const { data, error: checkError } = await supabase.rpc('can_change_labor_regime', {
        employee_uuid: employeeId,
        new_regime_code: newRegimeCode,
      })

      if (checkError) throw checkError

      return data || false
    } catch (err) {
      console.error('Error checking labor regime change:', err)
      return false
    }
  }

  async function changeLaborRegime(
    employeeId: string,
    newRegimeId: string,
    effectiveDate: string,
    reason?: string,
    preserveBenefits: boolean = false,
  ): Promise<boolean> {
    loading.value = true
    error.value = null

    try {
      // Update employee's current regime
      const { error: updateError } = await supabase
        .from('employees')
        .update({
          labor_regime_id: newRegimeId,
          updated_at: new Date().toISOString(),
        })
        .eq('id', employeeId)

      if (updateError) throw updateError

      // Add to labor history (trigger will handle this automatically)
      // But we can also manually insert if needed
      const { error: historyError } = await supabase.from('employee_labor_history').insert({
        employee_id: employeeId,
        labor_regime_id: newRegimeId,
        effective_date: effectiveDate,
        reason: reason || 'Cambio de régimen laboral',
        preserve_benefits: preserveBenefits,
      })

      if (historyError) throw historyError

      // Refresh employees data
      await fetchEmployees()

      return true
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error changing labor regime'
      console.error('Error changing labor regime:', err)
      return false
    } finally {
      loading.value = false
    }
  }

  async function filterEmployeesByRegime(regimeId: string): Promise<EmployeeWithRelations[]> {
    if (!currentCompanyId.value) return []

    try {
      const { data, error: filterError } = await supabase
        .from('employees')
        .select(
          `
          *,
          labor_regimes:labor_regime_id (
            id,
            code,
            name,
            abbreviated_name,
            is_remype
          ),
          document_types:document_type_id (
            id,
            code,
            description
          )
        `,
        )
        .eq('company_id', currentCompanyId.value)
        .eq('labor_regime_id', regimeId)
        .eq('is_active', true)
        .order('last_name')

      if (filterError) throw filterError

      return (data as EmployeeWithRelations[]) || []
    } catch (err) {
      console.error('Error filtering employees by regime:', err)
      return []
    }
  }

  async function getEmployeesByStatus(status: string): Promise<EmployeeWithRelations[]> {
    if (!currentCompanyId.value) return []

    try {
      const { data, error: statusError } = await supabase
        .from('employees')
        .select(
          `
          *,
          labor_regimes:labor_regime_id (
            id,
            code,
            name,
            abbreviated_name
          ),
          document_types:document_type_id (
            id,
            code,
            description
          )
        `,
        )
        .eq('company_id', currentCompanyId.value)
        .eq('status', status)
        .eq('is_active', true)
        .order('last_name')

      if (statusError) throw statusError

      return (data as EmployeeWithRelations[]) || []
    } catch (err) {
      console.error('Error getting employees by status:', err)
      return []
    }
  }

  function clearError() {
    error.value = null
  }

  return {
    // State
    employees,
    loading,
    error,

    // Catalog state
    documentTypes,
    laborRegimes,
    pensionSystems,
    healthSystems,
    countries,
    financialEntities,
    accountTypes,
    catalogsLoaded,

    // Getters
    activeEmployees,
    employeesByRegime,
    employeesWithFamilyAllowance,
    remypeEmployees,

    // Actions
    loadCatalogs,
    fetchEmployees,
    getEmployeeById,
    createEmployee,
    updateEmployee,
    deleteEmployee,
    validateDocumentNumber,
    searchEmployees,
    getEmployeeTRegistroData,
    calculateFamilyAllowance,
    getEmployeeLaborHistory,
    canChangeLaborRegime,
    changeLaborRegime,
    filterEmployeesByRegime,
    getEmployeesByStatus,
    clearError,
  }
})
