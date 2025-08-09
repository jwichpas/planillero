import { defineStore } from 'pinia'
import { ref, computed } from 'vue'
import { useSupabase } from '@/composables/useSupabase'
import { useAuth } from '@/composables/useAuth'
import type { Database } from '@/utils/supabase'

// CTS Types
type CTSCalculation = Database['public']['Tables']['cts_calculations']['Row']
type CTSCalculationInsert = Database['public']['Tables']['cts_calculations']['Insert']
type CTSCalculationUpdate = Database['public']['Tables']['cts_calculations']['Update']

// Gratification Types
type GratificationCalculation = Database['public']['Tables']['gratification_calculations']['Row']
type GratificationCalculationInsert =
  Database['public']['Tables']['gratification_calculations']['Insert']
type GratificationCalculationUpdate =
  Database['public']['Tables']['gratification_calculations']['Update']

// Vacation Types
type VacationBalance = Database['public']['Tables']['vacation_balances']['Row']
type VacationBalanceInsert = Database['public']['Tables']['vacation_balances']['Insert']
type VacationBalanceUpdate = Database['public']['Tables']['vacation_balances']['Update']

type VacationUsage = Database['public']['Tables']['vacation_usage']['Row']
type VacationUsageInsert = Database['public']['Tables']['vacation_usage']['Insert']
type VacationUsageUpdate = Database['public']['Tables']['vacation_usage']['Update']

// Liquidation Types
type Liquidation = Database['public']['Tables']['liquidations']['Row']
type LiquidationInsert = Database['public']['Tables']['liquidations']['Insert']
type LiquidationUpdate = Database['public']['Tables']['liquidations']['Update']

// Extended types with relations
interface CTSCalculationWithRelations extends CTSCalculation {
  employees?: {
    id: string
    full_name: string | null
    document_number: string | null
    basic_salary: number | null
  }
  labor_regimes?: {
    id: string
    name: string | null
    cts_months: number | null
  }
}

interface GratificationCalculationWithRelations extends GratificationCalculation {
  employees?: {
    id: string
    full_name: string | null
    document_number: string | null
    basic_salary: number | null
  }
  labor_regimes?: {
    id: string
    name: string | null
    gratification_months: number | null
  }
}

interface VacationBalanceWithRelations extends VacationBalance {
  employees?: {
    id: string
    full_name: string
    document_number: string
    hire_date: string
    labor_regime_id: string
  }
  labor_regimes?: {
    id: string
    name: string
    vacation_days: number
  }
  vacation_usage?: VacationUsage[]
}

interface LiquidationWithRelations extends Liquidation {
  employees?: {
    id: string
    full_name: string
    document_number: string
    termination_date: string
  }
  labor_regimes?: {
    id: string
    name: string
    indemnification_days: number
  }
}

export const useBenefitsStore = defineStore('benefits', () => {
  const { supabase } = useSupabase()
  const { currentCompanyId } = useAuth()

  // CTS State
  const ctsCalculations = ref<CTSCalculationWithRelations[]>([])
  const ctsLoading = ref(false)
  const ctsError = ref<string | null>(null)

  // Gratification State
  const gratificationCalculations = ref<GratificationCalculationWithRelations[]>([])
  const gratificationLoading = ref(false)
  const gratificationError = ref<string | null>(null)

  // Vacation State
  const vacationBalances = ref<VacationBalanceWithRelations[]>([])
  const vacationUsage = ref<VacationUsage[]>([])
  const vacationLoading = ref(false)
  const vacationError = ref<string | null>(null)

  // Liquidation State
  const liquidations = ref<LiquidationWithRelations[]>([])
  const liquidationLoading = ref(false)
  const liquidationError = ref<string | null>(null)

  // Computed
  const activeCTSCalculations = computed(() =>
    ctsCalculations.value.filter((calc) => calc.status !== 'CANCELLED'),
  )

  const pendingCTSDeposits = computed(() =>
    ctsCalculations.value.filter(
      (calc) =>
        calc.status === 'CALCULATED' &&
        calc.deposit_date &&
        new Date(calc.deposit_date) <= new Date(),
    ),
  )

  const activeGratificationCalculations = computed(() =>
    gratificationCalculations.value.filter((calc) => calc.status !== 'CANCELLED'),
  )

  const pendingGratificationPayments = computed(() =>
    gratificationCalculations.value.filter(
      (calc) =>
        calc.status === 'CALCULATED' &&
        calc.payment_date &&
        new Date(calc.payment_date) <= new Date(),
    ),
  )

  // Vacation Computed
  const activeVacationBalances = computed(() =>
    vacationBalances.value.filter((balance) => balance.is_current),
  )

  const pendingVacations = computed(() =>
    vacationBalances.value.filter((balance) => balance.remaining_days > 0),
  )

  const expiredVacations = computed(() =>
    vacationBalances.value.filter(
      (balance) =>
        balance.remaining_days > 0 &&
        balance.year_end_date &&
        new Date(balance.year_end_date) <= new Date(),
    ),
  )

  // Create a computed property that mimics vacation_records for backward compatibility
  const vacationRecords = computed(() =>
    vacationBalances.value.map((balance) => ({
      id: balance.id,
      employee_id: balance.employee_id,
      vacation_year: balance.vacation_year,
      earned_days: balance.earned_days,
      taken_days: balance.used_days,
      pending_days: balance.remaining_days,
      start_date: null,
      end_date: null,
      vacation_pay: balance.monetary_value,
      additional_third: null,
      compensation_pay: balance.total_compensation,
      status: balance.remaining_days > 0 ? 'PENDING' : 'TAKEN',
      notes: null,
      created_at: balance.created_at,
      employees: balance.employees,
      labor_regimes: balance.labor_regimes,
    })),
  )

  // CTS Actions
  const fetchCTSCalculations = async (filters?: {
    employeeId?: string
    year?: number
    period?: 'MAY' | 'NOVEMBER'
    status?: string
  }) => {
    if (!currentCompanyId.value) return

    ctsLoading.value = true
    ctsError.value = null

    try {
      let query = supabase
        .from('cts_calculations')
        .select(
          `
          *,
          employees!inner (
            id,
            full_name,
            document_number,
            basic_salary
          ),
          labor_regimes!inner (
            id,
            name,
            cts_months
          )
        `,
        )
        .eq('company_id', currentCompanyId.value)
        .order('year', { ascending: false })
        .order('period', { ascending: false })
        .order('created_at', { ascending: false })

      if (filters?.employeeId) {
        query = query.eq('employee_id', filters.employeeId)
      }
      if (filters?.year) {
        query = query.eq('year', filters.year)
      }
      if (filters?.period) {
        query = query.eq('period', filters.period)
      }
      if (filters?.status) {
        query = query.eq('status', filters.status as any)
      }

      const { data, error } = await query

      if (error) throw error

      ctsCalculations.value = data || []
    } catch (err) {
      console.error('Error fetching CTS calculations:', err)
      ctsError.value = err instanceof Error ? err.message : 'Error desconocido'
    } finally {
      ctsLoading.value = false
    }
  }

  const calculateCTS = async (employeeId: string, year: number, period: 'MAY' | 'NOVEMBER') => {
    if (!currentCompanyId.value) throw new Error('No company selected')

    ctsLoading.value = true
    ctsError.value = null

    try {
      const { data, error } = await supabase.rpc('calculate_cts', {
        employee_uuid: employeeId,
        year_param: year,
        period_param: period,
      })

      if (error) throw error

      // Refresh calculations after creating new one
      await fetchCTSCalculations()

      return data
    } catch (err) {
      console.error('Error calculating CTS:', err)
      ctsError.value = err instanceof Error ? err.message : 'Error al calcular CTS'
      throw err
    } finally {
      ctsLoading.value = false
    }
  }

  const updateCTSStatus = async (calculationId: string, status: string, notes?: string) => {
    ctsLoading.value = true
    ctsError.value = null

    try {
      const updateData: CTSCalculationUpdate = {
        status: status as any,
        updated_at: new Date().toISOString(),
      }

      if (notes) {
        updateData.calculation_notes = notes
      }

      if (status === 'APPROVED') {
        updateData.approved_at = new Date().toISOString()
      } else if (status === 'PAID') {
        updateData.paid_at = new Date().toISOString()
      }

      const { error } = await supabase
        .from('cts_calculations')
        .update(updateData)
        .eq('id', calculationId)

      if (error) throw error

      // Refresh calculations
      await fetchCTSCalculations()
    } catch (err) {
      console.error('Error updating CTS status:', err)
      ctsError.value = err instanceof Error ? err.message : 'Error al actualizar estado'
      throw err
    } finally {
      ctsLoading.value = false
    }
  }

  const deleteCTSCalculation = async (calculationId: string) => {
    ctsLoading.value = true
    ctsError.value = null

    try {
      const { error } = await supabase.from('cts_calculations').delete().eq('id', calculationId)

      if (error) throw error

      // Remove from local state
      ctsCalculations.value = ctsCalculations.value.filter((calc) => calc.id !== calculationId)
    } catch (err) {
      console.error('Error deleting CTS calculation:', err)
      ctsError.value = err instanceof Error ? err.message : 'Error al eliminar cálculo'
      throw err
    } finally {
      ctsLoading.value = false
    }
  }

  // Utility functions
  const getCTSCalculationById = (id: string) => {
    return ctsCalculations.value.find((calc) => calc.id === id)
  }

  const getCTSCalculationsByEmployee = (employeeId: string) => {
    return ctsCalculations.value.filter((calc) => calc.employee_id === employeeId)
  }

  const getCTSCalculationByPeriod = (
    employeeId: string,
    year: number,
    period: 'MAY' | 'NOVEMBER',
  ) => {
    return ctsCalculations.value.find(
      (calc) => calc.employee_id === employeeId && calc.year === year && calc.period === period,
    )
  }

  // Gratification Actions
  const fetchGratificationCalculations = async (filters?: {
    employeeId?: string
    year?: number
    period?: 'JULY' | 'DECEMBER'
    status?: string
  }) => {
    if (!currentCompanyId.value) return

    gratificationLoading.value = true
    gratificationError.value = null

    try {
      let query = supabase
        .from('gratification_calculations')
        .select(
          `
          *,
          employees!inner (
            id,
            full_name,
            document_number,
            basic_salary
          ),
          labor_regimes!inner (
            id,
            name,
            gratification_months
          )
        `,
        )
        .eq('company_id', currentCompanyId.value)
        .order('year', { ascending: false })
        .order('period', { ascending: false })
        .order('created_at', { ascending: false })

      if (filters?.employeeId) {
        query = query.eq('employee_id', filters.employeeId)
      }
      if (filters?.year) {
        query = query.eq('year', filters.year)
      }
      if (filters?.period) {
        query = query.eq('period', filters.period)
      }
      if (filters?.status) {
        query = query.eq('status', filters.status as any)
      }

      const { data, error } = await query

      if (error) throw error

      gratificationCalculations.value = data || []
    } catch (err) {
      console.error('Error fetching gratification calculations:', err)
      gratificationError.value = err instanceof Error ? err.message : 'Error desconocido'
    } finally {
      gratificationLoading.value = false
    }
  }

  const calculateGratification = async (
    employeeId: string,
    year: number,
    period: 'JULY' | 'DECEMBER',
  ) => {
    if (!currentCompanyId.value) throw new Error('No company selected')

    gratificationLoading.value = true
    gratificationError.value = null

    try {
      const { data, error } = await supabase.rpc('calculate_gratification', {
        employee_uuid: employeeId,
        year_param: year,
        period_param: period,
      })

      if (error) throw error

      // Refresh calculations after creating new one
      await fetchGratificationCalculations()

      return data
    } catch (err) {
      console.error('Error calculating gratification:', err)
      gratificationError.value =
        err instanceof Error ? err.message : 'Error al calcular gratificación'
      throw err
    } finally {
      gratificationLoading.value = false
    }
  }

  const updateGratificationStatus = async (
    calculationId: string,
    status: string,
    notes?: string,
  ) => {
    gratificationLoading.value = true
    gratificationError.value = null

    try {
      const updateData: GratificationCalculationUpdate = {
        status: status as any,
        updated_at: new Date().toISOString(),
      }

      if (notes) {
        updateData.calculation_notes = notes
      }

      if (status === 'APPROVED') {
        updateData.approved_at = new Date().toISOString()
      } else if (status === 'PAID') {
        updateData.paid_at = new Date().toISOString()
      }

      const { error } = await supabase
        .from('gratification_calculations')
        .update(updateData)
        .eq('id', calculationId)

      if (error) throw error

      // Refresh calculations
      await fetchGratificationCalculations()
    } catch (err) {
      console.error('Error updating gratification status:', err)
      gratificationError.value = err instanceof Error ? err.message : 'Error al actualizar estado'
      throw err
    } finally {
      gratificationLoading.value = false
    }
  }

  const deleteGratificationCalculation = async (calculationId: string) => {
    gratificationLoading.value = true
    gratificationError.value = null

    try {
      const { error } = await supabase
        .from('gratification_calculations')
        .delete()
        .eq('id', calculationId)

      if (error) throw error

      // Remove from local state
      gratificationCalculations.value = gratificationCalculations.value.filter(
        (calc) => calc.id !== calculationId,
      )
    } catch (err) {
      console.error('Error deleting gratification calculation:', err)
      gratificationError.value = err instanceof Error ? err.message : 'Error al eliminar cálculo'
      throw err
    } finally {
      gratificationLoading.value = false
    }
  }

  // Gratification Utilities
  const getGratificationCalculationById = (id: string) => {
    return gratificationCalculations.value.find((calc) => calc.id === id)
  }

  const getGratificationCalculationsByEmployee = (employeeId: string) => {
    return gratificationCalculations.value.filter((calc) => calc.employee_id === employeeId)
  }

  const getGratificationCalculationByPeriod = (
    employeeId: string,
    year: number,
    period: 'JULY' | 'DECEMBER',
  ) => {
    return gratificationCalculations.value.find(
      (calc) => calc.employee_id === employeeId && calc.year === year && calc.period === period,
    )
  }

  // Vacation Actions
  const fetchVacationBalances = async (filters?: { employeeId?: string; year?: number }) => {
    if (!currentCompanyId.value) return

    vacationLoading.value = true
    vacationError.value = null

    try {
      let query = supabase
        .from('vacation_balances')
        .select(
          `
          *,
          employees!inner (
            id,
            full_name,
            document_number,
            hire_date,
            labor_regime_id
          ),
          labor_regimes!inner (
            id,
            name,
            vacation_days
          ),
          vacation_usage (
            id,
            start_date,
            end_date,
            days_used,
            usage_type,
            total_amount,
            status
          )
        `,
        )
        .eq('company_id', currentCompanyId.value)
        .order('vacation_year', { ascending: false })
        .order('created_at', { ascending: false })

      if (filters?.employeeId) {
        query = query.eq('employee_id', filters.employeeId)
      }
      if (filters?.year) {
        query = query.eq('vacation_year', filters.year)
      }

      const { data, error } = await query

      if (error) throw error

      vacationBalances.value = data || []
    } catch (err) {
      console.error('Error fetching vacation balances:', err)
      vacationError.value = err instanceof Error ? err.message : 'Error desconocido'
    } finally {
      vacationLoading.value = false
    }
  }

  const calculateVacationPay = async (employeeId: string, vacationYear: number) => {
    if (!currentCompanyId.value) throw new Error('No company selected')

    vacationLoading.value = true
    vacationError.value = null

    try {
      const { data, error } = await supabase.rpc('calculate_regime_vacation', {
        p_employee_id: employeeId,
        p_vacation_year: vacationYear,
        p_company_id: currentCompanyId.value,
      })

      if (error) throw error

      return data
    } catch (err) {
      console.error('Error calculating vacation pay:', err)
      vacationError.value = err instanceof Error ? err.message : 'Error al calcular vacaciones'
      throw err
    } finally {
      vacationLoading.value = false
    }
  }

  const calculateVacationBalance = async (employeeId: string, vacationYear: number) => {
    if (!currentCompanyId.value) throw new Error('No company selected')

    vacationLoading.value = true
    vacationError.value = null

    try {
      const { data, error } = await supabase.rpc('calculate_vacation_balance', {
        employee_uuid: employeeId,
        vacation_year_param: vacationYear,
      })

      if (error) throw error

      // Refresh balances after calculation
      await fetchVacationBalances()

      return data
    } catch (err) {
      console.error('Error calculating vacation balance:', err)
      vacationError.value =
        err instanceof Error ? err.message : 'Error al calcular balance vacacional'
      throw err
    } finally {
      vacationLoading.value = false
    }
  }

  const createVacationUsage = async (usageData: VacationUsageInsert) => {
    vacationLoading.value = true
    vacationError.value = null

    try {
      const { data, error } = await supabase
        .from('vacation_usage')
        .insert(usageData)
        .select()
        .single()

      if (error) throw error

      // Refresh balances after creating usage
      await fetchVacationBalances()

      return data
    } catch (err) {
      console.error('Error creating vacation usage:', err)
      vacationError.value = err instanceof Error ? err.message : 'Error al crear uso de vacaciones'
      throw err
    } finally {
      vacationLoading.value = false
    }
  }

  const updateVacationUsage = async (usageId: string, updates: VacationUsageUpdate) => {
    vacationLoading.value = true
    vacationError.value = null

    try {
      const { error } = await supabase
        .from('vacation_usage')
        .update({
          ...updates,
          updated_at: new Date().toISOString(),
        })
        .eq('id', usageId)

      if (error) throw error

      // Refresh balances after updating usage
      await fetchVacationBalances()
    } catch (err) {
      console.error('Error updating vacation usage:', err)
      vacationError.value =
        err instanceof Error ? err.message : 'Error al actualizar uso de vacaciones'
      throw err
    } finally {
      vacationLoading.value = false
    }
  }

  const takeVacation = async (
    balanceId: string,
    startDate: string,
    endDate: string,
    daysTaken: number,
  ) => {
    vacationLoading.value = true
    vacationError.value = null

    try {
      // Get the vacation balance to calculate daily rate
      const balance = vacationBalances.value.find((b) => b.id === balanceId)
      if (!balance) throw new Error('Balance vacacional no encontrado')

      const totalAmount = balance.daily_vacation_rate * daysTaken

      const usageData: VacationUsageInsert = {
        vacation_balance_id: balanceId,
        employee_id: balance.employee_id,
        start_date: startDate,
        end_date: endDate,
        days_used: daysTaken,
        usage_type: 'VACATION',
        daily_rate: balance.daily_vacation_rate,
        total_amount: totalAmount,
        status: 'CALCULATED',
      }

      await createVacationUsage(usageData)
    } catch (err) {
      console.error('Error taking vacation:', err)
      vacationError.value = err instanceof Error ? err.message : 'Error al tomar vacaciones'
      throw err
    } finally {
      vacationLoading.value = false
    }
  }

  const compensateVacation = async (balanceId: string, daysToCompensate: number) => {
    vacationLoading.value = true
    vacationError.value = null

    try {
      // Get the vacation balance to calculate compensation
      const balance = vacationBalances.value.find((b) => b.id === balanceId)
      if (!balance) throw new Error('Balance vacacional no encontrado')

      // Compensation is typically triple pay (1 + 1/3 + 1 for not taking)
      const compensationRate = balance.daily_vacation_rate * 3
      const totalAmount = compensationRate * daysToCompensate

      const usageData: VacationUsageInsert = {
        vacation_balance_id: balanceId,
        employee_id: balance.employee_id,
        start_date: new Date().toISOString().split('T')[0],
        end_date: new Date().toISOString().split('T')[0],
        days_used: daysToCompensate,
        usage_type: 'COMPENSATION',
        daily_rate: compensationRate,
        total_amount: totalAmount,
        status: 'CALCULATED',
      }

      await createVacationUsage(usageData)
    } catch (err) {
      console.error('Error compensating vacation:', err)
      vacationError.value = err instanceof Error ? err.message : 'Error al compensar vacaciones'
      throw err
    } finally {
      vacationLoading.value = false
    }
  }

  const deleteVacationUsage = async (usageId: string) => {
    vacationLoading.value = true
    vacationError.value = null

    try {
      const { error } = await supabase.from('vacation_usage').delete().eq('id', usageId)

      if (error) throw error

      // Refresh balances after deleting usage
      await fetchVacationBalances()
    } catch (err) {
      console.error('Error deleting vacation usage:', err)
      vacationError.value =
        err instanceof Error ? err.message : 'Error al eliminar uso de vacaciones'
      throw err
    } finally {
      vacationLoading.value = false
    }
  }

  // Alias for backward compatibility
  const fetchVacationRecords = fetchVacationBalances
  const createVacationRecord = calculateVacationBalance
  const updateVacationRecord = updateVacationUsage
  const deleteVacationRecord = deleteVacationUsage

  // Vacation Utilities
  const getVacationBalanceById = (id: string) => {
    return vacationBalances.value.find((balance) => balance.id === id)
  }

  const getVacationBalancesByEmployee = (employeeId: string) => {
    return vacationBalances.value.filter((balance) => balance.employee_id === employeeId)
  }

  const getVacationBalanceByYear = (employeeId: string, year: number) => {
    return vacationBalances.value.find(
      (balance) => balance.employee_id === employeeId && balance.vacation_year === year,
    )
  }

  const getPendingVacationDays = (employeeId: string) => {
    return vacationBalances.value
      .filter((balance) => balance.employee_id === employeeId && balance.is_current)
      .reduce((total, balance) => total + (balance.remaining_days || 0), 0)
  }

  // Liquidation Actions
  const fetchLiquidations = async (filters?: {
    employeeId?: string
    status?: string
    terminationDateFrom?: string
    terminationDateTo?: string
  }) => {
    if (!currentCompanyId.value) return

    liquidationLoading.value = true
    liquidationError.value = null

    try {
      let query = supabase
        .from('liquidations')
        .select(
          `
          *,
          employees!inner (
            id,
            full_name,
            document_number,
            termination_date,
            basic_salary
          ),
          labor_regimes!inner (
            id,
            name,
            indemnification_days
          )
        `,
        )
        .eq('company_id', currentCompanyId.value)
        .order('termination_date', { ascending: false })
        .order('created_at', { ascending: false })

      if (filters?.employeeId) {
        query = query.eq('employee_id', filters.employeeId)
      }
      if (filters?.status) {
        query = query.eq('status', filters.status as any)
      }
      if (filters?.terminationDateFrom) {
        query = query.gte('termination_date', filters.terminationDateFrom)
      }
      if (filters?.terminationDateTo) {
        query = query.lte('termination_date', filters.terminationDateTo)
      }

      const { data, error } = await query

      if (error) throw error

      liquidations.value = (data as any) || []
    } catch (err) {
      console.error('Error fetching liquidations:', err)
      liquidationError.value = err instanceof Error ? err.message : 'Error desconocido'
    } finally {
      liquidationLoading.value = false
    }
  }

  const calculateLiquidation = async (
    employeeId: string,
    terminationDate: string,
    terminationReason: string,
  ) => {
    if (!currentCompanyId.value) throw new Error('No company selected')

    liquidationLoading.value = true
    liquidationError.value = null

    try {
      // For now, we'll create a mock calculation since the RPC function may not exist yet
      // TODO: Replace with actual RPC call when database function is implemented
      const mockCalculation = {
        id: crypto.randomUUID(),
        employee_id: employeeId,
        termination_date: terminationDate,
        termination_reason: terminationReason,
        cts_amount: 1500,
        gratification_amount: 1200,
        vacation_amount: 800,
        vacation_compensation: 400,
        total_benefits: 3900,
        indemnification_days: 45,
        indemnification_amount: 2250,
        total_deductions: 0,
        total_amount: 6150,
        status: 'CALCULATED',
        calculated_at: new Date().toISOString(),
        company_id: currentCompanyId.value,
      }

      // Insert the mock calculation
      const { data, error } = await supabase
        .from('liquidations')
        .insert(mockCalculation)
        .select()
        .single()

      if (error) throw error

      // Refresh liquidations after creating new one
      await fetchLiquidations()

      return data
    } catch (err) {
      console.error('Error calculating liquidation:', err)
      liquidationError.value = err instanceof Error ? err.message : 'Error al calcular liquidación'
      throw err
    } finally {
      liquidationLoading.value = false
    }
  }

  const updateLiquidationStatus = async (liquidationId: string, status: string, notes?: string) => {
    liquidationLoading.value = true
    liquidationError.value = null

    try {
      const updateData: any = {
        status: status,
        updated_at: new Date().toISOString(),
      }

      if (notes) {
        updateData.calculation_notes = notes
      }

      if (status === 'APPROVED') {
        updateData.approved_at = new Date().toISOString()
      } else if (status === 'PAID') {
        updateData.paid_at = new Date().toISOString()
      }

      const { error } = await supabase
        .from('liquidations')
        .update(updateData)
        .eq('id', liquidationId)

      if (error) throw error

      // Refresh liquidations
      await fetchLiquidations()
    } catch (err) {
      console.error('Error updating liquidation status:', err)
      liquidationError.value = err instanceof Error ? err.message : 'Error al actualizar estado'
      throw err
    } finally {
      liquidationLoading.value = false
    }
  }

  const deleteLiquidation = async (liquidationId: string) => {
    liquidationLoading.value = true
    liquidationError.value = null

    try {
      const { error } = await supabase.from('liquidations').delete().eq('id', liquidationId)

      if (error) throw error

      // Remove from local state
      liquidations.value = liquidations.value.filter((liq) => liq.id !== liquidationId)
    } catch (err) {
      console.error('Error deleting liquidation:', err)
      liquidationError.value = err instanceof Error ? err.message : 'Error al eliminar liquidación'
      throw err
    } finally {
      liquidationLoading.value = false
    }
  }

  // Liquidation Utilities
  const getLiquidationById = (id: string) => {
    return liquidations.value.find((liq) => liq.id === id)
  }

  const getLiquidationsByEmployee = (employeeId: string) => {
    return liquidations.value.filter((liq) => liq.employee_id === employeeId)
  }

  return {
    // CTS State
    ctsCalculations,
    ctsLoading,
    ctsError,
    activeCTSCalculations,
    pendingCTSDeposits,

    // CTS Actions
    fetchCTSCalculations,
    calculateCTS,
    updateCTSStatus,
    deleteCTSCalculation,

    // CTS Utilities
    getCTSCalculationById,
    getCTSCalculationsByEmployee,
    getCTSCalculationByPeriod,

    // Gratification State
    gratificationCalculations,
    gratificationLoading,
    gratificationError,
    activeGratificationCalculations,
    pendingGratificationPayments,

    // Gratification Actions
    fetchGratificationCalculations,
    calculateGratification,
    updateGratificationStatus,
    deleteGratificationCalculation,

    // Gratification Utilities
    getGratificationCalculationById,
    getGratificationCalculationsByEmployee,
    getGratificationCalculationByPeriod,

    // Vacation State
    vacationBalances,
    vacationUsage,
    vacationLoading,
    vacationError,
    activeVacationBalances,
    pendingVacations,
    expiredVacations,
    vacationRecords, // Computed property for backward compatibility

    // Vacation Actions
    fetchVacationBalances,
    fetchVacationRecords, // Alias for backward compatibility
    calculateVacationPay,
    calculateVacationBalance,
    createVacationUsage,
    createVacationRecord, // Alias for backward compatibility
    updateVacationUsage,
    updateVacationRecord, // Alias for backward compatibility
    takeVacation,
    compensateVacation,
    deleteVacationUsage,
    deleteVacationRecord, // Alias for backward compatibility

    // Vacation Utilities
    getVacationBalanceById,
    getVacationBalancesByEmployee,
    getVacationBalanceByYear,
    getPendingVacationDays,

    // Liquidation State
    liquidations,
    liquidationLoading,
    liquidationError,

    // Liquidation Actions
    fetchLiquidations,
    calculateLiquidation,
    updateLiquidationStatus,
    deleteLiquidation,

    // Liquidation Utilities
    getLiquidationById,
    getLiquidationsByEmployee,
  }
})
