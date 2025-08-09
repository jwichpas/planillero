import { useSupabase } from '@/composables/useSupabase'

export interface PayrollValidationResult {
  isValid: boolean
  errors: string[]
  warnings: string[]
  employeesCount?: number
  payrollInfo?: {
    id: string
    payroll_number: string
    company_id: string
    status: string
  }
}

export async function validatePayrollForCalculation(payrollId: string): Promise<PayrollValidationResult> {
  const { supabase } = useSupabase()
  const errors: string[] = []
  const warnings: string[] = []

  try {
    // 1. Verificar que la planilla existe
    const { data: payroll, error: payrollError } = await supabase
      .from('payrolls')
      .select('id, company_id, payroll_number, status')
      .eq('id', payrollId)
      .single()

    if (payrollError || !payroll) {
      errors.push('Planilla no encontrada')
      return { isValid: false, errors, warnings }
    }

    // 2. Verificar el estado de la planilla
    if (payroll.status !== 'DRAFT') {
      errors.push(`La planilla ${payroll.payroll_number} no está en estado borrador (estado actual: ${payroll.status})`)
    }

    // 3. Contar empleados activos en la empresa
    const { count: employeesCount, error: countError } = await supabase
      .from('employees')
      .select('id', { count: 'exact', head: true })
      .eq('company_id', payroll.company_id)
      .eq('is_active', true)
      .eq('status', '01') // Active status

    if (countError) {
      errors.push('Error al consultar empleados: ' + countError.message)
      return { isValid: false, errors, warnings }
    }

    // 4. Validar que hay empleados
    if (!employeesCount || employeesCount === 0) {
      errors.push(
        `No hay empleados activos en la empresa para procesar la planilla ${payroll.payroll_number}. ` +
        'Debe crear y activar al menos un empleado antes de calcular la planilla.'
      )
    }

    // 5. Validaciones adicionales (advertencias)
    if (employeesCount && employeesCount > 0) {
      // Verificar que los empleados tienen salarios válidos
      const { data: employeesWithoutSalary, error: salaryError } = await supabase
        .from('employees')
        .select('id, full_name, document_number, basic_salary')
        .eq('company_id', payroll.company_id)
        .eq('is_active', true)
        .eq('status', '01')
        .or('basic_salary.is.null,basic_salary.lte.0')

      if (salaryError) {
        warnings.push('No se pudo verificar los salarios de empleados: ' + salaryError.message)
      } else if (employeesWithoutSalary && employeesWithoutSalary.length > 0) {
        warnings.push(
          `${employeesWithoutSalary.length} empleados no tienen salario básico válido: ` +
          employeesWithoutSalary.map(emp => `${emp.full_name} (${emp.document_number})`).join(', ')
        )
      }

      // Verificar que los empleados tienen régimen laboral
      const { data: employeesWithoutRegime, error: regimeError } = await supabase
        .from('employees')
        .select('id, full_name, document_number, labor_regime_id')
        .eq('company_id', payroll.company_id)
        .eq('is_active', true)
        .eq('status', '01')
        .is('labor_regime_id', null)

      if (regimeError) {
        warnings.push('No se pudo verificar los regímenes laborales: ' + regimeError.message)
      } else if (employeesWithoutRegime && employeesWithoutRegime.length > 0) {
        warnings.push(
          `${employeesWithoutRegime.length} empleados no tienen régimen laboral asignado: ` +
          employeesWithoutRegime.map(emp => `${emp.full_name} (${emp.document_number})`).join(', ')
        )
      }
    }

    return {
      isValid: errors.length === 0,
      errors,
      warnings,
      employeesCount: employeesCount || 0,
      payrollInfo: {
        id: payroll.id,
        payroll_number: payroll.payroll_number,
        company_id: payroll.company_id,
        status: payroll.status
      }
    }

  } catch (error) {
    console.error('Error en validatePayrollForCalculation:', error)
    return {
      isValid: false,
      errors: ['Error interno al validar la planilla: ' + (error instanceof Error ? error.message : 'Error desconocido')],
      warnings
    }
  }
}

export async function getCompanyEmployeesCount(companyId: string): Promise<number> {
  const { supabase } = useSupabase()

  try {
    const { count, error } = await supabase
      .from('employees')
      .select('id', { count: 'exact', head: true })
      .eq('company_id', companyId)
      .eq('is_active', true)
      .eq('status', '01')

    if (error) {
      console.error('Error counting employees:', error)
      return 0
    }

    return count || 0
  } catch (error) {
    console.error('Error in getCompanyEmployeesCount:', error)
    return 0
  }
}
