<template>
  <div class="payroll-diagnostic">
    <div class="diagnostic-header">
      <h3>🔍 Diagnóstico de Planilla</h3>
      <p>Herramienta para identificar problemas antes de calcular la planilla</p>
    </div>

    <div class="diagnostic-form">
      <div class="form-group">
        <label for="payrollId">ID de la Planilla a Diagnosticar:</label>
        <input
          id="payrollId"
          v-model="payrollId"
          type="text"
          placeholder="Ingrese el UUID de la planilla"
          class="form-input"
        />
      </div>

      <button
        @click="runDiagnostic"
        :disabled="!payrollId || loading"
        class="diagnostic-button"
      >
        {{ loading ? '🔄 Diagnosticando...' : '🔍 Ejecutar Diagnóstico' }}
      </button>
    </div>

    <div v-if="diagnosticResult" class="diagnostic-results">
      <div class="result-header">
        <h4>📋 Resultados del Diagnóstico</h4>
        <div :class="['status-badge', diagnosticResult.isValid ? 'success' : 'error']">
          {{ diagnosticResult.isValid ? '✅ LISTO PARA CALCULAR' : '❌ PROBLEMAS ENCONTRADOS' }}
        </div>
      </div>

      <div v-if="diagnosticResult.payrollInfo" class="payroll-info">
        <h5>📄 Información de la Planilla:</h5>
        <ul>
          <li><strong>Número:</strong> {{ diagnosticResult.payrollInfo.payroll_number }}</li>
          <li><strong>Estado:</strong> {{ diagnosticResult.payrollInfo.status }}</li>
          <li><strong>ID:</strong> {{ diagnosticResult.payrollInfo.id }}</li>
        </ul>
      </div>

      <div v-if="diagnosticResult.employeesCount !== undefined" class="employees-info">
        <h5>👥 Empleados:</h5>
        <div class="employee-count">
          <span class="count-number">{{ diagnosticResult.employeesCount }}</span>
          <span class="count-label">empleados activos encontrados</span>
        </div>
      </div>

      <div v-if="diagnosticResult.errors.length > 0" class="errors-section">
        <h5>🚨 Errores que Impiden el Cálculo:</h5>
        <ul class="error-list">
          <li v-for="error in diagnosticResult.errors" :key="error" class="error-item">
            {{ error }}
          </li>
        </ul>
      </div>

      <div v-if="diagnosticResult.warnings.length > 0" class="warnings-section">
        <h5>⚠️ Advertencias:</h5>
        <ul class="warning-list">
          <li v-for="warning in diagnosticResult.warnings" :key="warning" class="warning-item">
            {{ warning }}
          </li>
        </ul>
      </div>

      <div v-if="diagnosticResult.errors.length === 0" class="success-section">
        <h5>✅ Validaciones Exitosas:</h5>
        <ul class="success-list">
          <li>✓ La planilla existe y está en estado borrador</li>
          <li v-if="diagnosticResult.employeesCount && diagnosticResult.employeesCount > 0">
            ✓ Se encontraron {{ diagnosticResult.employeesCount }} empleados activos
          </li>
          <li>✓ La planilla está lista para ser calculada</li>
        </ul>

        <div class="action-buttons">
          <button
            @click="updateEmployeeCount"
            :disabled="updating"
            class="update-button"
          >
            {{ updating ? '🔄 Actualizando...' : '🔢 Actualizar Conteo en Vista Planilla' }}
          </button>
        </div>
      </div>
    </div>

    <div v-if="diagnosticResult && diagnosticResult.errors.length > 0" class="solutions-section">
      <h4>🛠️ Soluciones Sugeridas:</h4>
      <div class="solutions-grid">
        <div v-if="diagnosticResult.employeesCount === 0" class="solution-card">
          <h5>📝 Crear Empleados</h5>
          <p>No hay empleados activos en la empresa. Debe:</p>
          <ol>
            <li>Ir a la sección de Empleados</li>
            <li>Crear al menos un empleado</li>
            <li>Asignar salario básico válido</li>
            <li>Asignar régimen laboral</li>
            <li>Marcar como activo</li>
          </ol>
        </div>

        <div v-if="diagnosticResult.payrollInfo?.status !== 'DRAFT'" class="solution-card">
          <h5>📋 Estado de Planilla</h5>
          <p>La planilla no está en estado borrador. Solo se pueden calcular planillas en estado "DRAFT".</p>
        </div>
      </div>
    </div>

    <div class="tips-section">
      <h4>💡 Consejos:</h4>
      <ul>
        <li>Siempre ejecute este diagnóstico antes de calcular una planilla</li>
        <li>Resuelva todos los errores antes de proceder</li>
        <li>Las advertencias no impiden el cálculo pero pueden causar resultados incorrectos</li>
        <li>Mantenga actualizados los datos de empleados y parámetros legales</li>
      </ul>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { validatePayrollForCalculation, type PayrollValidationResult } from '@/utils/payrollValidation'
import { usePayrollStore } from '@/stores/payroll'

const payrollStore = usePayrollStore()

const payrollId = ref('')
const loading = ref(false)
const updating = ref(false)
const diagnosticResult = ref<PayrollValidationResult | null>(null)

async function runDiagnostic() {
  if (!payrollId.value.trim()) {
    alert('Por favor ingrese un ID de planilla válido')
    return
  }

  loading.value = true
  try {
    console.log('Ejecutando diagnóstico para planilla:', payrollId.value)
    diagnosticResult.value = await validatePayrollForCalculation(payrollId.value.trim())
    console.log('Resultado del diagnóstico:', diagnosticResult.value)
  } catch (error) {
    console.error('Error en el diagnóstico:', error)
    diagnosticResult.value = {
      isValid: false,
      errors: ['Error ejecutando el diagnóstico: ' + (error instanceof Error ? error.message : 'Error desconocido')],
      warnings: []
    }
  } finally {
    loading.value = false
  }
}

async function updateEmployeeCount() {
  if (!payrollId.value.trim()) {
    alert('Por favor ingrese un ID de planilla válido')
    return
  }

  updating.value = true
  try {
    console.log('Actualizando conteo de empleados para planilla:', payrollId.value)

    const success = await payrollStore.updatePayrollEmployeeCount(payrollId.value.trim())

    if (success) {
      alert('✅ Conteo de empleados actualizado correctamente. Recarga la vista de planilla para ver los cambios.')

      // Refresh the payrolls data
      await payrollStore.fetchPayrolls()

      // Re-run diagnostic to show updated state
      await runDiagnostic()
    } else {
      alert('❌ Error al actualizar el conteo de empleados. Revisa la consola para más detalles.')
    }
  } catch (error) {
    console.error('Error actualizando conteo:', error)
    alert('❌ Error al actualizar el conteo de empleados: ' + (error instanceof Error ? error.message : 'Error desconocido'))
  } finally {
    updating.value = false
  }
}
</script>

<style scoped>
.payroll-diagnostic {
  max-width: 900px;
  margin: 0 auto;
  padding: 20px;
}

.diagnostic-header {
  text-align: center;
  margin-bottom: 30px;
  padding: 20px;
  background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
  color: white;
  border-radius: 12px;
}

.diagnostic-header h3 {
  margin: 0 0 10px 0;
  font-size: 24px;
}

.diagnostic-form {
  background: #f8f9fa;
  padding: 20px;
  border-radius: 8px;
  margin-bottom: 30px;
}

.form-group {
  margin-bottom: 15px;
}

.form-group label {
  display: block;
  margin-bottom: 5px;
  font-weight: bold;
  color: #495057;
}

.form-input {
  width: 100%;
  padding: 12px;
  border: 2px solid #ced4da;
  border-radius: 6px;
  font-family: monospace;
  font-size: 14px;
  transition: border-color 0.3s;
}

.form-input:focus {
  outline: none;
  border-color: #667eea;
  box-shadow: 0 0 0 3px rgba(102, 126, 234, 0.1);
}

.diagnostic-button {
  background: #667eea;
  color: white;
  border: none;
  padding: 12px 24px;
  border-radius: 6px;
  font-size: 16px;
  cursor: pointer;
  transition: background-color 0.3s;
}

.diagnostic-button:hover:not(:disabled) {
  background: #5a6fd8;
}

.diagnostic-button:disabled {
  background: #adb5bd;
  cursor: not-allowed;
}

.diagnostic-results {
  background: white;
  border: 1px solid #dee2e6;
  border-radius: 8px;
  overflow: hidden;
  margin-bottom: 30px;
}

.result-header {
  background: #f8f9fa;
  padding: 20px;
  border-bottom: 1px solid #dee2e6;
  display: flex;
  justify-content: space-between;
  align-items: center;
}

.result-header h4 {
  margin: 0;
  color: #495057;
}

.status-badge {
  padding: 8px 16px;
  border-radius: 20px;
  font-weight: bold;
  font-size: 14px;
}

.status-badge.success {
  background: #d4edda;
  color: #155724;
  border: 1px solid #c3e6cb;
}

.status-badge.error {
  background: #f8d7da;
  color: #721c24;
  border: 1px solid #f5c6cb;
}

.payroll-info,
.employees-info {
  padding: 20px;
  border-bottom: 1px solid #dee2e6;
}

.payroll-info h5,
.employees-info h5 {
  margin: 0 0 10px 0;
  color: #6c757d;
}

.payroll-info ul {
  margin: 0;
  padding-left: 20px;
}

.employee-count {
  display: flex;
  align-items: center;
  gap: 10px;
}

.count-number {
  font-size: 24px;
  font-weight: bold;
  color: #667eea;
}

.errors-section,
.warnings-section,
.success-section {
  padding: 20px;
}

.errors-section h5 {
  color: #dc3545;
  margin: 0 0 15px 0;
}

.warnings-section h5 {
  color: #ffc107;
  margin: 0 0 15px 0;
}

.success-section h5 {
  color: #28a745;
  margin: 0 0 15px 0;
}

.error-list,
.warning-list,
.success-list {
  margin: 0;
  padding-left: 20px;
}

.error-item {
  color: #dc3545;
  margin-bottom: 8px;
}

.warning-item {
  color: #856404;
  margin-bottom: 8px;
}

.success-list li {
  color: #155724;
  margin-bottom: 8px;
}

.action-buttons {
  margin-top: 20px;
  padding-top: 15px;
  border-top: 1px solid #c3e6cb;
}

.update-button {
  background: #28a745;
  color: white;
  border: none;
  padding: 10px 20px;
  border-radius: 6px;
  font-size: 14px;
  cursor: pointer;
  transition: background-color 0.3s;
  display: flex;
  align-items: center;
  gap: 8px;
}

.update-button:hover:not(:disabled) {
  background: #218838;
}

.update-button:disabled {
  background: #6c757d;
  cursor: not-allowed;
}

.solutions-section {
  background: #fff3cd;
  border: 1px solid #ffeaa7;
  border-radius: 8px;
  padding: 20px;
  margin-bottom: 30px;
}

.solutions-section h4 {
  margin: 0 0 15px 0;
  color: #856404;
}

.solutions-grid {
  display: grid;
  gap: 15px;
  grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
}

.solution-card {
  background: white;
  padding: 15px;
  border-radius: 6px;
  border: 1px solid #ffeaa7;
}

.solution-card h5 {
  margin: 0 0 10px 0;
  color: #495057;
}

.solution-card ol {
  margin: 10px 0 0 0;
  padding-left: 20px;
}

.tips-section {
  background: #e7f3ff;
  border: 1px solid #bee5eb;
  border-radius: 8px;
  padding: 20px;
}

.tips-section h4 {
  margin: 0 0 15px 0;
  color: #0c5460;
}

.tips-section ul {
  margin: 0;
  padding-left: 20px;
}

.tips-section li {
  color: #0c5460;
  margin-bottom: 8px;
}
</style>
