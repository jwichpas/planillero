import * as XLSX from 'xlsx'
import jsPDF from 'jspdf'
import autoTable from 'jspdf-autotable'

// Extend jsPDF interface for autoTable properties
interface ExtendedJsPDF extends jsPDF {
  lastAutoTable?: {
    finalY: number
  }
}

export interface PayrollExportData {
  payroll: {
    payroll_number: string
    description?: string
    period_name: string
    total_employees: number
    total_gross_amount: number
    total_net_amount: number
    total_deductions: number
    total_employer_contributions: number
    status: string
    created_at: string
  }
  calculations: Array<{
    employee_name: string
    document_number: string
    regime: string
    basic_salary: number
    family_allowance: number
    overtime: number
    bonuses: number
    gross_salary: number
    pension_deduction: number
    health_deduction: number
    income_tax: number
    other_deductions: number
    total_deductions: number
    net_salary: number
    essalud_contribution: number
    total_employer_contributions: number
  }>
}

export function exportPayrollToExcel(data: PayrollExportData): void {
  try {
    // Create workbook
    const wb = XLSX.utils.book_new()

    // Summary sheet
    const summaryData = [
      ['RESUMEN DE PLANILLA'],
      [''],
      ['Número de Planilla:', data.payroll.payroll_number],
      ['Período:', data.payroll.period_name],
      ['Descripción:', data.payroll.description || ''],
      ['Estado:', getStatusText(data.payroll.status)],
      ['Fecha de Creación:', formatDate(data.payroll.created_at)],
      [''],
      ['TOTALES'],
      ['Total Empleados:', data.payroll.total_employees],
      ['Total Bruto:', `S/ ${formatCurrency(data.payroll.total_gross_amount)}`],
      ['Total Descuentos:', `S/ ${formatCurrency(data.payroll.total_deductions)}`],
      ['Total Neto:', `S/ ${formatCurrency(data.payroll.total_net_amount)}`],
      [
        'Total Contribuciones Empleador:',
        `S/ ${formatCurrency(data.payroll.total_employer_contributions)}`,
      ],
    ]

    const summaryWs = XLSX.utils.aoa_to_sheet(summaryData)
    XLSX.utils.book_append_sheet(wb, summaryWs, 'Resumen')

    // Detailed calculations sheet
    if (data.calculations.length > 0) {
      const detailHeaders = [
        'Empleado',
        'Documento',
        'Régimen',
        'Básico',
        'Asig. Familiar',
        'H. Extras',
        'Bonificaciones',
        'Total Bruto',
        'Desc. Pensión',
        'Desc. Salud',
        'Imp. Renta',
        'Otros Desc.',
        'Total Desc.',
        'Total Neto',
        'EsSalud',
        'Total Contrib.',
      ]

      const detailData = data.calculations.map((calc) => [
        calc.employee_name,
        calc.document_number,
        calc.regime,
        calc.basic_salary,
        calc.family_allowance,
        calc.overtime,
        calc.bonuses,
        calc.gross_salary,
        calc.pension_deduction,
        calc.health_deduction,
        calc.income_tax,
        calc.other_deductions,
        calc.total_deductions,
        calc.net_salary,
        calc.essalud_contribution,
        calc.total_employer_contributions,
      ])

      const detailWs = XLSX.utils.aoa_to_sheet([detailHeaders, ...detailData])

      // Set column widths
      const colWidths = [
        { wch: 25 }, // Empleado
        { wch: 12 }, // Documento
        { wch: 15 }, // Régimen
        { wch: 10 }, // Básico
        { wch: 12 }, // Asig. Familiar
        { wch: 10 }, // H. Extras
        { wch: 12 }, // Bonificaciones
        { wch: 12 }, // Total Bruto
        { wch: 12 }, // Desc. Pensión
        { wch: 12 }, // Desc. Salud
        { wch: 10 }, // Imp. Renta
        { wch: 10 }, // Otros Desc.
        { wch: 12 }, // Total Desc.
        { wch: 12 }, // Total Neto
        { wch: 10 }, // EsSalud
        { wch: 12 }, // Total Contrib.
      ]
      detailWs['!cols'] = colWidths

      XLSX.utils.book_append_sheet(wb, detailWs, 'Detalle')
    }

    // Generate filename
    const filename = `planilla_${data.payroll.payroll_number.replace(/[^a-zA-Z0-9]/g, '_')}_${new Date().toISOString().split('T')[0]}.xlsx`

    // Save file
    XLSX.writeFile(wb, filename)
  } catch (error) {
    console.error('Error exporting to Excel:', error)
    throw new Error('Error al exportar a Excel')
  }
}

export function exportPayrollToPDF(data: PayrollExportData): void {
  try {
    const doc = new jsPDF()

    // Title
    doc.setFontSize(16)
    doc.text('PLANILLA DE REMUNERACIONES', 105, 20, { align: 'center' })

    // Payroll info
    doc.setFontSize(12)
    doc.text(`Planilla: ${data.payroll.payroll_number}`, 20, 35)
    doc.text(`Período: ${data.payroll.period_name}`, 20, 45)
    doc.text(`Estado: ${getStatusText(data.payroll.status)}`, 20, 55)
    doc.text(`Fecha: ${formatDate(data.payroll.created_at)}`, 20, 65)

    // Summary table
    autoTable(doc, {
      startY: 75,
      head: [['Concepto', 'Valor']],
      body: [
        ['Total Empleados', data.payroll.total_employees.toString()],
        ['Total Bruto', `S/ ${formatCurrency(data.payroll.total_gross_amount)}`],
        ['Total Descuentos', `S/ ${formatCurrency(data.payroll.total_deductions)}`],
        ['Total Neto', `S/ ${formatCurrency(data.payroll.total_net_amount)}`],
        ['Total Contribuciones', `S/ ${formatCurrency(data.payroll.total_employer_contributions)}`],
      ],
      theme: 'grid',
      styles: { fontSize: 10 },
      columnStyles: {
        0: { cellWidth: 80 },
        1: { cellWidth: 60, halign: 'right' },
      },
    })

    // Employee details table (if data exists)
    if (data.calculations.length > 0) {
      const finalY = (doc as ExtendedJsPDF).lastAutoTable?.finalY || 120

      autoTable(doc, {
        startY: finalY + 10,
        head: [['Empleado', 'Documento', 'Básico', 'Total Bruto', 'Descuentos', 'Total Neto']],
        body: data.calculations.map((calc) => [
          calc.employee_name,
          calc.document_number,
          `S/ ${formatCurrency(calc.basic_salary)}`,
          `S/ ${formatCurrency(calc.gross_salary)}`,
          `S/ ${formatCurrency(calc.total_deductions)}`,
          `S/ ${formatCurrency(calc.net_salary)}`,
        ]),
        theme: 'grid',
        styles: { fontSize: 8 },
        columnStyles: {
          0: { cellWidth: 50 },
          1: { cellWidth: 25 },
          2: { cellWidth: 25, halign: 'right' },
          3: { cellWidth: 25, halign: 'right' },
          4: { cellWidth: 25, halign: 'right' },
          5: { cellWidth: 25, halign: 'right' },
        },
      })
    }

    // Generate filename
    const filename = `planilla_${data.payroll.payroll_number.replace(/[^a-zA-Z0-9]/g, '_')}_${new Date().toISOString().split('T')[0]}.pdf`

    // Save file
    doc.save(filename)
  } catch (error) {
    console.error('Error exporting to PDF:', error)
    throw new Error('Error al exportar a PDF')
  }
}

// Helper functions
function formatCurrency(amount: number): string {
  return new Intl.NumberFormat('es-PE', {
    minimumFractionDigits: 2,
    maximumFractionDigits: 2,
  }).format(amount)
}

function formatDate(dateString: string): string {
  return new Date(dateString).toLocaleDateString('es-PE', {
    year: 'numeric',
    month: 'short',
    day: 'numeric',
  })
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
