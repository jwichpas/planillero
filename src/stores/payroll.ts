import { defineStore } from 'pinia'
import { ref, computed, readonly } from 'vue'
import { useSupabase } from '@/composables/useSupabase'
import { useAuth } from '@/composables/useAuth'

// Simplified type definitions to avoid recursion issues
interface PayrollPeriod {
  id: string
  company_id: string
  year: number
  month: number
  period_name: string
  start_date: string
  end_date: string
  payment_date?: string
  is_closed: boolean
  created_at: string
  updated_at: string
  created_by?: string
}

interface PayrollPeriodInsert {
  company_id?: string
  year: number
  month: number
  period_name: string
  start_date: string
  end_date: string
  payment_date?: string
  is_closed?: boolean
  created_by?: string
}

interface Payroll {
  id: string
  company_id: string
  payroll_period_id: string
  payroll_number: string
  description?: string | null
  status: PayrollStatus
  total_employees: number
  total_gross_amount: number
  total_net_amount: number
  total_deductions: number
  total_employer_contributions: number
  calculated_at?: string | null
  approved_at?: string | null
  paid_at?: string | null
  created_at: string | null
  updated_at: string | null
  created_by?: string | null
  approved_by?: string | null
}

interface PayrollInsert {
  company_id?: string
  payroll_period_id: string
  payroll_number: string
  description?: string | null
  status?: PayrollStatus
  total_employees?: number
  total_gross_amount?: number
  total_net_amount?: number
  total_deductions?: number
  total_employer_contributions?: number
  created_by?: string | null
}

interface PayrollUpdate {
  payroll_number?: string
  description?: string | null
  status?: PayrollStatus
  total_employees?: number
  total_gross_amount?: number
  total_net_amount?: number
  total_deductions?: number
  total_employer_contributions?: number
  calculated_at?: string | null
  approved_at?: string | null
  paid_at?: string | null
  updated_at?: string | null
  approved_by?: string | null
}

interface PayrollCalculation {
  id: string
  payroll_id: string
  employee_id: string
  period_year: number
  period_month: number
  employee_basic_salary: number
  employee_labor_regime_id: string
  employee_has_family_allowance: boolean
  attendance_summary_id?: string
  worked_days: number
  absent_days: number
  late_days: number
  overtime_hours: number
  basic_salary_amount: number
  family_allowance_amount: number
  overtime_amount: number
  bonuses_amount: number
  other_income_amount: number
  gross_salary: number
  pension_deduction: number
  health_deduction: number
  income_tax_deduction: number
  absence_deduction: number
  late_deduction: number
  advance_deduction: number
  other_deductions: number
  total_deductions: number
  net_salary: number
  essalud_contribution: number
  sctr_contribution: number
  senati_contribution: number
  sencico_contribution: number
  total_employer_contributions: number
  calculation_notes?: string | null
  validation_errors?: Record<string, unknown> | null
  is_valid: boolean
  needs_recalculation: boolean
  is_approved: boolean
  is_active: boolean
  calculated_at: string
  created_at: string
  updated_at: string
}

interface PayrollItem {
  id: string
  payroll_calculation_id: string
  concept_code: string
  concept_name: string
  concept_type: 'INCOME' | 'DEDUCTION' | 'CONTRIBUTION'
  calculated_amount: number
  paid_amount: number
  base_amount?: number
  rate?: number
  quantity?: number
  unit_value?: number
  calculation_formula?: string
  affects_cts: boolean
  affects_gratification: boolean
  is_taxable: boolean
  is_active: boolean
  created_at: string
  updated_at: string
}

type PayrollStatus = 'DRAFT' | 'CALCULATED' | 'APPROVED' | 'PAID' | 'CANCELLED'

interface LegalParameter {
  id: string
  parameter_key: string
  parameter_value: number
  description?: string | null
  legal_reference?: string | null
  effective_date: string
  is_active: boolean | null
  created_at: string | null
  updated_at: string | null
  category?: string | null
  created_by?: string | null
  end_date?: string | null
  parameter_name?: string | null
  priority?: number | null
}

// Extended types with relations
interface PayrollPeriodWithPayrolls extends PayrollPeriod {
  payrolls?: Partial<Payroll>[]
}

interface PayrollWithRelations extends Payroll {
  payroll_periods?: Partial<PayrollPeriod>
  payroll_calculations?: PayrollCalculationWithRelations[]
}

interface PayrollCalculationWithRelations extends PayrollCalculation {
  employees?: {
    id: string
    full_name: string
    document_number: string
    basic_salary: number
  }
  labor_regimes?: {
    id: string
    name: string
    abbreviated_name: string
  }
  payroll_items?: PayrollItem[]
}

export const usePayrollStore = defineStore('payroll', () => {
  const { supabase } = useSupabase()
  const { currentCompanyId, user } = useAuth()

  // State
  const payrollPeriods = ref<PayrollPeriodWithPayrolls[]>([])
  const payrolls = ref<PayrollWithRelations[]>([])
  const payrollCalculations = ref<PayrollCalculationWithRelations[]>([])
  const currentPayroll = ref<PayrollWithRelations | null>(null)
  const legalParameters = ref<LegalParameter[]>([])
  const loading = ref(false)
  const error = ref<string | null>(null)

  // Getters
  const currentPeriod = computed(() => {
    const now = new Date()
    const currentYear = now.getFullYear()
    const currentMonth = now.getMonth() + 1

    return payrollPeriods.value.find(
      (period) => period.year === currentYear && period.month === currentMonth,
    )
  })

  const draftPayrolls = computed(() =>
    payrolls.value.filter((payroll) => payroll.status === 'DRAFT'),
  )

  const calculatedPayrolls = computed(() =>
    payrolls.value.filter((payroll) => payroll.status === 'CALCULATED'),
  )

  const approvedPayrolls = computed(() =>
    payrolls.value.filter((payroll) => payroll.status === 'APPROVED'),
  )

  const paidPayrolls = computed(() => payrolls.value.filter((payroll) => payroll.status === 'PAID'))

  const payrollsByPeriod = computed(() => {
    const grouped: Record<string, PayrollWithRelations[]> = {}
    payrolls.value.forEach((payroll) => {
      if (!grouped[payroll.payroll_period_id]) {
        grouped[payroll.payroll_period_id] = []
      }
      grouped[payroll.payroll_period_id].push(payroll)
    })
    return grouped
  })

  const totalEmployeesInPayroll = computed(() => {
    if (!currentPayroll.value) return 0
    return currentPayroll.value.total_employees
  })

  const totalGrossAmount = computed(() => {
    if (!currentPayroll.value) return 0
    return currentPayroll.value.total_gross_amount
  })

  const totalNetAmount = computed(() => {
    if (!currentPayroll.value) return 0
    return currentPayroll.value.total_net_amount
  })

  const totalDeductions = computed(() => {
    if (!currentPayroll.value) return 0
    return currentPayroll.value.total_deductions
  })

  const totalEmployerContributions = computed(() => {
    if (!currentPayroll.value) return 0
    return currentPayroll.value.total_employer_contributions
  })

  // Actions
  async function loadLegalParameters() {
    try {
      const { data, error: fetchError } = await supabase
        .from('legal_parameters')
        .select('*')
        .eq('is_active', true)
        .order('effective_date', { ascending: false })

      if (fetchError) throw fetchError

      legalParameters.value = data || []
    } catch (err) {
      console.error('Error loading legal parameters:', err)
      error.value = err instanceof Error ? err.message : 'Error loading legal parameters'
    }
  }

  async function getLegalParameter(parameterKey: string): Promise<number> {
    try {
      const { data, error: fetchError } = await supabase.rpc('get_legal_parameter', {
        param_key: parameterKey,
      })

      if (fetchError) throw fetchError

      return data || 0
    } catch (err) {
      console.error('Error getting legal parameter:', err)
      return 0
    }
  }

  async function fetchPayrollPeriods() {
    if (!currentCompanyId.value) {
      console.warn('No current company selected')
      return
    }

    loading.value = true
    error.value = null

    try {
      const { data, error: fetchError } = await supabase
        .from('payroll_periods')
        .select(
          `
          *,
          payrolls (
            id,
            payroll_number,
            status,
            total_employees,
            total_gross_amount,
            total_net_amount
          )
        `,
        )
        .eq('company_id', currentCompanyId.value)
        .order('year', { ascending: false })
        .order('month', { ascending: false })

      if (fetchError) throw fetchError

      payrollPeriods.value = (data as PayrollPeriodWithPayrolls[]) || []
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error fetching payroll periods'
      console.error('Error fetching payroll periods:', err)
    } finally {
      loading.value = false
    }
  }

  async function fetchPayrolls(periodId?: string) {
    if (!currentCompanyId.value) {
      console.warn('No current company selected')
      return
    }

    loading.value = true
    error.value = null

    try {
      let query = supabase
        .from('payrolls')
        .select(
          `
          *,
          payroll_periods (
            id,
            period_name,
            year,
            month,
            start_date,
            end_date
          ),
          payroll_calculations (
            id,
            employee_id,
            basic_salary_amount,
            gross_salary,
            net_salary,
            total_deductions,
            total_employer_contributions,
            employees (
              id,
              full_name,
              document_number,
              basic_salary
            ),
            labor_regimes:employee_labor_regime_id (
              id,
              name,
              abbreviated_name
            )
          )
        `,
        )
        .eq('company_id', currentCompanyId.value!)

      if (periodId) {
        query = query.eq('payroll_period_id', periodId)
      }

      const { data, error: fetchError } = await query.order('created_at', { ascending: false })

      if (fetchError) throw fetchError

      payrolls.value = (data as PayrollWithRelations[]) || []

      // Update employee count for DRAFT payrolls that have 0 employees
      const draftPayrollsToUpdate = payrolls.value.filter(
        p => p.status === 'DRAFT' && p.total_employees === 0
      )

      if (draftPayrollsToUpdate.length > 0) {
        console.log(`Actualizando conteo de empleados para ${draftPayrollsToUpdate.length} planillas en borrador`)

        // Update employee counts in parallel
        const updatePromises = draftPayrollsToUpdate.map(async (payroll) => {
          const success = await updatePayrollEmployeeCount(payroll.id)
          if (success) {
            // Refresh this specific payroll data
            const { data: updatedPayroll } = await supabase
              .from('payrolls')
              .select('total_employees')
              .eq('id', payroll.id)
              .single()

            if (updatedPayroll) {
              // Update local state
              const index = payrolls.value.findIndex(p => p.id === payroll.id)
              if (index !== -1) {
                payrolls.value[index].total_employees = updatedPayroll.total_employees
              }
            }
          }
          return success
        })

        const results = await Promise.all(updatePromises)
        const successCount = results.filter(Boolean).length
        console.log(`Conteo actualizado para ${successCount}/${draftPayrollsToUpdate.length} planillas`)
      }
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error fetching payrolls'
      console.error('Error fetching payrolls:', err)
    } finally {
      loading.value = false
    }
  }

  // Function to fetch all payrolls for trend analysis
  async function fetchAllPayrollsForTrend() {
    if (!currentCompanyId.value) {
      return []
    }

    try {
      const { data, error: fetchError } = await supabase
        .from('payrolls')
        .select(
          `
          id,
          status,
          total_net_amount,
          total_gross_amount,
          payroll_period_id,
          payroll_periods (
            year,
            month
          )
        `,
        )
        .eq('company_id', currentCompanyId.value!)
        .order('created_at', { ascending: false })

      if (fetchError) throw fetchError

      return (data as Array<{
        id: string
        status: string
        total_net_amount: number
        total_gross_amount: number
        payroll_period_id: string
        payroll_periods: {
          year: number
          month: number
        }
      }>) || []
    } catch (err) {
      console.error('Error fetching payrolls for trend:', err)
      return []
    }
  }

  async function fetchPayrollCalculations(payrollId: string) {
    loading.value = true
    error.value = null

    try {
      const { data, error: fetchError } = await supabase
        .from('payroll_calculations')
        .select(
          `
          *,
          employees (
            id,
            full_name,
            document_number,
            basic_salary
          ),
          labor_regimes:employee_labor_regime_id (
            id,
            name,
            abbreviated_name
          ),
          payroll_items (
            id,
            concept_code,
            concept_name,
            concept_type,
            calculated_amount,
            paid_amount,
            affects_cts,
            affects_gratification,
            is_taxable
          )
        `,
        )
        .eq('payroll_id', payrollId)
        .eq('is_active', true)
        .order('created_at')

      if (fetchError) throw fetchError

      payrollCalculations.value = (data as PayrollCalculationWithRelations[]) || []
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error fetching payroll calculations'
      console.error('Error fetching payroll calculations:', err)
    } finally {
      loading.value = false
    }
  }

  async function createPayrollPeriod(
    periodData: PayrollPeriodInsert,
  ): Promise<PayrollPeriod | null> {
    if (!currentCompanyId.value) {
      error.value = 'No current company selected'
      return null
    }

    loading.value = true
    error.value = null

    try {
      const dataWithCompany = {
        ...periodData,
        company_id: currentCompanyId.value,
        created_by: user.value?.id,
      }

      const { data, error: createError } = await supabase
        .from('payroll_periods')
        .insert(dataWithCompany)
        .select()
        .single()

      if (createError) throw createError

      const newPeriod = data as PayrollPeriod
      payrollPeriods.value.unshift(newPeriod)
      return newPeriod
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error creating payroll period'
      console.error('Error creating payroll period:', err)
      return null
    } finally {
      loading.value = false
    }
  }

  async function createPayroll(payrollData: PayrollInsert): Promise<Payroll | null> {
    if (!currentCompanyId.value) {
      error.value = 'No current company selected'
      return null
    }

    loading.value = true
    error.value = null

    try {
      const dataWithCompany = {
        ...payrollData,
        company_id: currentCompanyId.value,
        created_by: user.value?.id,
        status: 'DRAFT' as PayrollStatus,
      }

      const { data, error: createError } = await supabase
        .from('payrolls')
        .insert(dataWithCompany)
        .select()
        .single()

      if (createError) throw createError

      const newPayroll = data as Payroll
      payrolls.value.unshift(newPayroll)
      return newPayroll
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error creating payroll'
      console.error('Error creating payroll:', err)
      return null
    } finally {
      loading.value = false
    }
  }

  async function calculateEmployeePayroll(
    payrollId: string,
    employeeId: string,
  ): Promise<PayrollCalculation | null> {
    loading.value = true
    error.value = null

    try {
      // Verify that payroll and employee exist before calculation
      const { data: payrollExists } = await supabase
        .from('payrolls')
        .select('id, company_id, payroll_number, payroll_period_id')
        .eq('id', payrollId)
        .single()

      if (!payrollExists) {
        throw new Error(`Planilla con ID ${payrollId} no encontrada`)
      }

      const { data: employeeExists } = await supabase
        .from('employees')
        .select('id, company_id, full_name, document_number, basic_salary, labor_regime_id, has_family_allowance, family_allowance_children')
        .eq('id', employeeId)
        .eq('is_active', true)
        .single()

      if (!employeeExists) {
        throw new Error(`Empleado con ID ${employeeId} no encontrado o inactivo`)
      }

      // Verify employee belongs to the same company as payroll
      if (employeeExists.company_id !== payrollExists.company_id) {
        throw new Error(
          `El empleado ${employeeExists.full_name} no pertenece a la misma empresa que la planilla ${payrollExists.payroll_number}`
        )
      }

      // Validate employee has basic salary
      if (!employeeExists.basic_salary || employeeExists.basic_salary <= 0) {
        throw new Error(
          `El empleado ${employeeExists.full_name} (${employeeExists.document_number}) no tiene salario básico válido`
        )
      }

      console.log('Calculando planilla para empleado:', {
        payrollNumber: payrollExists.payroll_number,
        employeeName: employeeExists.full_name,
        employeeDocument: employeeExists.document_number,
        basicSalary: employeeExists.basic_salary,
        companyId: payrollExists.company_id,
        laborRegimeId: employeeExists.labor_regime_id,
        hasFamilyAllowance: employeeExists.has_family_allowance,
        familyAllowanceChildren: employeeExists.family_allowance_children
      })

      console.log('Llamando RPC calculate_employee_payroll con parámetros:', {
        payroll_uuid: payrollId,
        employee_uuid: employeeId
      })

      const { data, error: calcError } = await supabase.rpc('calculate_employee_payroll', {
        payroll_uuid: payrollId,
        employee_uuid: employeeId,
      })

      if (calcError) {
        console.error('Error detallado en RPC calculate_employee_payroll:', {
          code: calcError.code,
          message: calcError.message,
          details: calcError.details,
          hint: calcError.hint,
          employee: `${employeeExists.full_name} (${employeeExists.document_number})`,
          payroll: payrollExists.payroll_number,
          employeeData: {
            id: employeeExists.id,
            basicSalary: employeeExists.basic_salary,
            laborRegimeId: employeeExists.labor_regime_id,
            hasFamilyAllowance: employeeExists.has_family_allowance,
            familyAllowanceChildren: employeeExists.family_allowance_children,
            companyId: employeeExists.company_id
          },
          payrollData: {
            id: payrollExists.id,
            companyId: payrollExists.company_id,
            payrollPeriodId: payrollExists.payroll_period_id
          }
        })
        throw new Error(
          `Error calculando planilla para ${employeeExists.full_name}: ${calcError.message} (${calcError.code})`
        )
      }

      console.log(`Cálculo exitoso para ${employeeExists.full_name}, ID de cálculo:`, data)
      return data as unknown as PayrollCalculation
    } catch (err) {
      const errorMessage = err instanceof Error ? err.message : 'Error calculating employee payroll'
      error.value = errorMessage
      console.error('Error en calculateEmployeePayroll:', {
        error: err,
        payrollId,
        employeeId,
        companyId: currentCompanyId.value
      })
      return null
    } finally {
      loading.value = false
    }
  }

  async function getActiveEmployeesCount(companyId?: string): Promise<number> {
    try {
      const targetCompanyId = companyId || currentCompanyId.value
      if (!targetCompanyId) {
        return 0
      }

      const { count, error } = await supabase
        .from('employees')
        .select('id', { count: 'exact', head: true })
        .eq('company_id', targetCompanyId)
        .eq('is_active', true)
        .eq('status', '01') // Active status

      if (error) {
        console.error('Error counting active employees:', error)
        return 0
      }

      return count || 0
    } catch (err) {
      console.error('Error in getActiveEmployeesCount:', err)
      return 0
    }
  }

  async function validatePayrollForCalculation(payrollId: string): Promise<{
    isValid: boolean
    errors: string[]
    payroll?: {
      id: string
      company_id: string
      payroll_number: string
      status: string
    }
    employeesCount?: number
  }> {
    const errors: string[] = []

    try {
      // Check if payroll exists
      const { data: payroll, error: payrollError } = await supabase
        .from('payrolls')
        .select('id, company_id, payroll_number, status')
        .eq('id', payrollId)
        .single()

      if (payrollError || !payroll) {
        errors.push('Planilla no encontrada')
        return { isValid: false, errors }
      }

      // Check payroll status
      if (payroll.status !== 'DRAFT') {
        errors.push(`La planilla ${payroll.payroll_number} no está en estado borrador (estado actual: ${payroll.status})`)
      }

      // Count active employees
      const employeesCount = await getActiveEmployeesCount(payroll.company_id)

      if (employeesCount === 0) {
        errors.push('No hay empleados activos en la empresa para procesar en esta planilla')
      }

      return {
        isValid: errors.length === 0,
        errors,
        payroll,
        employeesCount
      }
    } catch (err) {
      console.error('Error validating payroll:', err)
      return {
        isValid: false,
        errors: ['Error validando la planilla para cálculo']
      }
    }
  }

  async function calculatePayroll(payrollId: string): Promise<boolean> {
    loading.value = true
    error.value = null

    try {
      // Validate payroll before calculation
      const validation = await validatePayrollForCalculation(payrollId)

      if (!validation.isValid) {
        throw new Error(validation.errors.join('; '))
      }

      const { payroll, employeesCount } = validation

      console.log(`Iniciando cálculo de planilla ${payroll!.payroll_number} para ${employeesCount} empleados`)

      // Get all active employees for the company
      const { data: employees, error: employeesError } = await supabase
        .from('employees')
        .select('id, full_name, document_number')
        .eq('company_id', payroll!.company_id)
        .eq('is_active', true)
        .eq('status', '01') // Active status

      if (employeesError) throw employeesError

      // Calculate payroll for each employee
      const calculations = await Promise.all(
        employees.map((employee) => calculateEmployeePayroll(payrollId, employee.id)),
      )

      // Filter out failed calculations
      const successfulCalculations = calculations.filter((calc) => calc !== null)
      const failedCalculations = calculations.length - successfulCalculations.length

      if (successfulCalculations.length === 0) {
        throw new Error(
          `No se pudieron calcular las planillas de ningún empleado. ` +
          `${failedCalculations} cálculos fallaron. Revise los datos de los empleados y parámetros legales.`
        )
      }

      if (failedCalculations > 0) {
        console.warn(`${failedCalculations} de ${calculations.length} cálculos fallaron`)
      }

      // Update payroll totals
      await updatePayrollTotals(payrollId)

      // Update payroll status to CALCULATED
      await updatePayrollStatus(payrollId, 'CALCULATED')

      // Refresh payrolls data
      await fetchPayrolls()

      console.log(`Planilla calculada exitosamente: ${successfulCalculations.length}/${employees.length} empleados procesados`)
      return true
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error calculating payroll'
      console.error('Error calculating payroll:', err)
      return false
    } finally {
      loading.value = false
    }
  }

  async function updatePayrollTotals(payrollId: string): Promise<boolean> {
    try {
      const { error: updateError } = await supabase.rpc('update_payroll_totals', {
        payroll_uuid: payrollId,
      })

      if (updateError) throw updateError

      return true
    } catch (err) {
      console.error('Error updating payroll totals:', err)
      return false
    }
  }

  async function updatePayrollEmployeeCount(payrollId: string): Promise<boolean> {
    try {
      // Get payroll company_id
      const { data: payroll, error: payrollError } = await supabase
        .from('payrolls')
        .select('company_id')
        .eq('id', payrollId)
        .single()

      if (payrollError || !payroll) {
        console.error('Error getting payroll:', payrollError)
        return false
      }

      // Count active employees in the company
      const { count: employeesCount, error: countError } = await supabase
        .from('employees')
        .select('id', { count: 'exact', head: true })
        .eq('company_id', payroll.company_id)
        .eq('is_active', true)
        .eq('status', '01')

      if (countError) {
        console.error('Error counting employees:', countError)
        return false
      }

      // Update the payroll with actual employee count
      const { error: updateError } = await supabase
        .from('payrolls')
        .update({
          total_employees: employeesCount || 0,
          updated_at: new Date().toISOString()
        })
        .eq('id', payrollId)

      if (updateError) {
        console.error('Error updating payroll employee count:', updateError)
        return false
      }

      console.log(`Updated payroll ${payrollId} with ${employeesCount || 0} employees`)
      return true
    } catch (err) {
      console.error('Error in updatePayrollEmployeeCount:', err)
      return false
    }
  }

  async function updatePayrollStatus(payrollId: string, status: PayrollStatus): Promise<boolean> {
    loading.value = true
    error.value = null

    try {
      const updateData: PayrollUpdate = {
        status,
        updated_at: new Date().toISOString(),
      }

      // Add timestamp fields based on status
      if (status === 'CALCULATED') {
        updateData.calculated_at = new Date().toISOString()
      } else if (status === 'APPROVED') {
        updateData.approved_at = new Date().toISOString()
        updateData.approved_by = user.value?.id
      } else if (status === 'PAID') {
        updateData.paid_at = new Date().toISOString()
      }

      const { data, error: updateError } = await supabase
        .from('payrolls')
        .update(updateData)
        .eq('id', payrollId)
        .select()
        .single()

      if (updateError) throw updateError

      // Update local state
      const index = payrolls.value.findIndex((p) => p.id === payrollId)
      if (index !== -1) {
        payrolls.value[index] = { ...payrolls.value[index], ...data }
      }

      if (currentPayroll.value?.id === payrollId) {
        currentPayroll.value = { ...currentPayroll.value, ...data }
      }

      return true
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error updating payroll status'
      console.error('Error updating payroll status:', err)
      return false
    } finally {
      loading.value = false
    }
  }

  async function approvePayroll(payrollId: string): Promise<boolean> {
    return await updatePayrollStatus(payrollId, 'APPROVED')
  }

  async function markPayrollAsPaid(payrollId: string): Promise<boolean> {
    return await updatePayrollStatus(payrollId, 'PAID')
  }

  async function cancelPayroll(payrollId: string): Promise<boolean> {
    return await updatePayrollStatus(payrollId, 'CANCELLED')
  }

  async function deletePayroll(payrollId: string): Promise<boolean> {
    loading.value = true
    error.value = null

    try {
      // Only allow deletion of DRAFT payrolls
      const payroll = payrolls.value.find((p) => p.id === payrollId)
      if (!payroll || payroll.status !== 'DRAFT') {
        throw new Error('Solo se pueden eliminar planillas en estado borrador')
      }

      const { error: deleteError } = await supabase.from('payrolls').delete().eq('id', payrollId)

      if (deleteError) throw deleteError

      // Remove from local state
      payrolls.value = payrolls.value.filter((p) => p.id !== payrollId)

      if (currentPayroll.value?.id === payrollId) {
        currentPayroll.value = null
      }

      return true
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error deleting payroll'
      console.error('Error deleting payroll:', err)
      return false
    } finally {
      loading.value = false
    }
  }

  async function getPayrollById(payrollId: string): Promise<PayrollWithRelations | null> {
    try {
      const { data, error: fetchError } = await supabase
        .from('payrolls')
        .select(
          `
          *,
          payroll_periods (
            id,
            period_name,
            year,
            month,
            start_date,
            end_date
          ),
          payroll_calculations (
            id,
            employee_id,
            basic_salary_amount,
            gross_salary,
            net_salary,
            total_deductions,
            total_employer_contributions,
            employees (
              id,
              full_name,
              document_number,
              basic_salary
            ),
            labor_regimes:employee_labor_regime_id (
              id,
              name,
              abbreviated_name
            )
          )
        `,
        )
        .eq('id', payrollId)
        .single()

      if (fetchError) throw fetchError

      currentPayroll.value = data as PayrollWithRelations
      return currentPayroll.value
    } catch (err) {
      console.error('Error fetching payroll:', err)
      return null
    }
  }

  async function duplicatePayroll(payrollId: string, newPeriodId: string): Promise<Payroll | null> {
    loading.value = true
    error.value = null

    try {
      const originalPayroll = await getPayrollById(payrollId)
      if (!originalPayroll) {
        throw new Error('Planilla original no encontrada')
      }

      // Create new payroll with same data but different period
      const newPayrollData: PayrollInsert = {
        company_id: originalPayroll.company_id,
        payroll_period_id: newPeriodId,
        payroll_number: `${originalPayroll.payroll_number}-COPY`,
        description: `Copia de ${originalPayroll.description || originalPayroll.payroll_number}`,
        status: 'DRAFT',
        total_employees: 0,
        total_gross_amount: 0,
        total_net_amount: 0,
        total_deductions: 0,
        total_employer_contributions: 0,
      }

      return await createPayroll(newPayrollData)
    } catch (err) {
      error.value = err instanceof Error ? err.message : 'Error duplicating payroll'
      console.error('Error duplicating payroll:', err)
      return null
    } finally {
      loading.value = false
    }
  }

  async function getPayrollSummary(payrollId: string) {
    try {
      const { data, error: summaryError } = await supabase
        .from('payroll_calculations')
        .select(
          `
          basic_salary_amount,
          family_allowance_amount,
          overtime_amount,
          bonuses_amount,
          other_income_amount,
          gross_salary,
          pension_deduction,
          health_deduction,
          income_tax_deduction,
          absence_deduction,
          late_deduction,
          advance_deduction,
          other_deductions,
          total_deductions,
          net_salary,
          essalud_contribution,
          sctr_contribution,
          senati_contribution,
          sencico_contribution,
          total_employer_contributions
        `,
        )
        .eq('payroll_id', payrollId)
        .eq('is_active', true)

      if (summaryError) throw summaryError

      // Calculate totals
      const summary = {
        totalBasicSalary: 0,
        totalFamilyAllowance: 0,
        totalOvertime: 0,
        totalBonuses: 0,
        totalOtherIncome: 0,
        totalGrossSalary: 0,
        totalPensionDeduction: 0,
        totalHealthDeduction: 0,
        totalIncomeTaxDeduction: 0,
        totalAbsenceDeduction: 0,
        totalLateDeduction: 0,
        totalAdvanceDeduction: 0,
        totalOtherDeductions: 0,
        totalDeductions: 0,
        totalNetSalary: 0,
        totalEssaludContribution: 0,
        totalSctrContribution: 0,
        totalSenatiContribution: 0,
        totalSencicoContribution: 0,
        totalEmployerContributions: 0,
        employeeCount: data.length,
      }

      data.forEach((calc) => {
        summary.totalBasicSalary += calc.basic_salary_amount
        summary.totalFamilyAllowance += calc.family_allowance_amount
        summary.totalOvertime += calc.overtime_amount
        summary.totalBonuses += calc.bonuses_amount
        summary.totalOtherIncome += calc.other_income_amount
        summary.totalGrossSalary += calc.gross_salary
        summary.totalPensionDeduction += calc.pension_deduction
        summary.totalHealthDeduction += calc.health_deduction
        summary.totalIncomeTaxDeduction += calc.income_tax_deduction
        summary.totalAbsenceDeduction += calc.absence_deduction
        summary.totalLateDeduction += calc.late_deduction
        summary.totalAdvanceDeduction += calc.advance_deduction
        summary.totalOtherDeductions += calc.other_deductions
        summary.totalDeductions += calc.total_deductions
        summary.totalNetSalary += calc.net_salary
        summary.totalEssaludContribution += calc.essalud_contribution
        summary.totalSctrContribution += calc.sctr_contribution
        summary.totalSenatiContribution += calc.senati_contribution
        summary.totalSencicoContribution += calc.sencico_contribution
        summary.totalEmployerContributions += calc.total_employer_contributions
      })

      return summary
    } catch (err) {
      console.error('Error getting payroll summary:', err)
      return null
    }
  }

  function clearError() {
    error.value = null
  }

  function setCurrentPayroll(payroll: PayrollWithRelations | null) {
    currentPayroll.value = payroll
  }

  return {
    // State
    payrollPeriods: readonly(payrollPeriods),
    payrolls: readonly(payrolls),
    payrollCalculations: readonly(payrollCalculations),
    currentPayroll: readonly(currentPayroll),
    legalParameters: readonly(legalParameters),
    loading: readonly(loading),
    error: readonly(error),

    // Getters
    currentPeriod,
    draftPayrolls,
    calculatedPayrolls,
    approvedPayrolls,
    paidPayrolls,
    payrollsByPeriod,
    totalEmployeesInPayroll,
    totalGrossAmount,
    totalNetAmount,
    totalDeductions,
    totalEmployerContributions,

    // Actions
    loadLegalParameters,
    getLegalParameter,
    fetchPayrollPeriods,
    fetchPayrolls,
    fetchAllPayrollsForTrend,
    fetchPayrollCalculations,
    createPayrollPeriod,
    createPayroll,
    calculateEmployeePayroll,
    calculatePayroll,
    updatePayrollTotals,
    updatePayrollEmployeeCount,
    updatePayrollStatus,
    approvePayroll,
    markPayrollAsPaid,
    cancelPayroll,
    deletePayroll,
    getPayrollById,
    duplicatePayroll,
    getPayrollSummary,
    setCurrentPayroll,
    clearError,
    getActiveEmployeesCount,
    validatePayrollForCalculation,
  }
})
