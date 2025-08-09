<template>
  <div class="payroll-test">
    <h2>Payroll Calculation Test</h2>

    <div class="test-section">
      <h3>Test calculate_employee_payroll Function</h3>

      <form @submit.prevent="testPayrollCalculation">
        <div class="form-group">
          <label for="payrollId">Payroll ID (UUID):</label>
          <input
            id="payrollId"
            v-model="testData.payrollId"
            type="text"
            placeholder="Enter payroll UUID"
            required
          />
        </div>

        <div class="form-group">
          <label for="employeeId">Employee ID (UUID):</label>
          <input
            id="employeeId"
            v-model="testData.employeeId"
            type="text"
            placeholder="Enter employee UUID"
            required
          />
        </div>

        <button type="submit" :disabled="loading" class="test-button">
          {{ loading ? 'Testing...' : 'Test Payroll Calculation' }}
        </button>
      </form>

      <div v-if="testResults" class="test-results">
        <h4>Test Results:</h4>
        <div class="result-section">
          <strong>Status:</strong>
          <span :class="testResults.success ? 'success' : 'error'">
            {{ testResults.success ? 'SUCCESS' : 'ERROR' }}
          </span>
        </div>

        <div v-if="testResults.error" class="error-section">
          <strong>Error Details:</strong>
          <pre>{{ JSON.stringify(testResults.error, null, 2) }}</pre>
        </div>

        <div v-if="testResults.data" class="data-section">
          <strong>Calculation Result:</strong>
          <pre>{{ JSON.stringify(testResults.data, null, 2) }}</pre>
        </div>
      </div>

      <div class="info-section">
        <h4>Notes:</h4>
        <ul>
          <li>This test verifies that the "company_id" field error has been fixed</li>
          <li>The function should now properly extract company_id from the payroll record</li>
          <li>Database triggers should work without accessing non-existent fields</li>
        </ul>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, reactive } from 'vue'
import { usePayrollStore } from '@/stores/payroll'

const payrollStore = usePayrollStore()

const loading = ref(false)
const testData = reactive({
  payrollId: '',
  employeeId: ''
})

const testResults = ref<{
  success: boolean
  error?: {
    message: string
    details: unknown
  }
  data?: unknown
} | null>(null)

async function testPayrollCalculation() {
  loading.value = true
  testResults.value = null

  try {
    console.log('Testing payroll calculation with:', testData)

    const result = await payrollStore.calculateEmployeePayroll(
      testData.payrollId,
      testData.employeeId
    )

    testResults.value = {
      success: true,
      data: result
    }

    console.log('Test completed successfully:', result)
  } catch (error) {
    console.error('Test failed:', error)

    testResults.value = {
      success: false,
      error: {
        message: error instanceof Error ? error.message : 'Unknown error',
        details: error
      }
    }
  } finally {
    loading.value = false
  }
}
</script>

<style scoped>
.payroll-test {
  max-width: 800px;
  margin: 0 auto;
  padding: 20px;
}

.test-section {
  background: #f5f5f5;
  padding: 20px;
  border-radius: 8px;
  margin-bottom: 20px;
}

.form-group {
  margin-bottom: 15px;
}

.form-group label {
  display: block;
  margin-bottom: 5px;
  font-weight: bold;
}

.form-group input {
  width: 100%;
  padding: 8px;
  border: 1px solid #ddd;
  border-radius: 4px;
  font-family: monospace;
}

.test-button {
  background: #007bff;
  color: white;
  border: none;
  padding: 10px 20px;
  border-radius: 4px;
  cursor: pointer;
  font-size: 16px;
}

.test-button:disabled {
  background: #6c757d;
  cursor: not-allowed;
}

.test-results {
  margin-top: 20px;
  padding: 15px;
  border: 1px solid #ddd;
  border-radius: 4px;
  background: white;
}

.success {
  color: #28a745;
  font-weight: bold;
}

.error {
  color: #dc3545;
  font-weight: bold;
}

.error-section,
.data-section {
  margin-top: 10px;
}

.error-section pre,
.data-section pre {
  background: #f8f9fa;
  padding: 10px;
  border-radius: 4px;
  overflow-x: auto;
  font-size: 12px;
}

.info-section {
  margin-top: 20px;
  padding: 15px;
  background: #e9ecef;
  border-radius: 4px;
}

.info-section ul {
  margin: 10px 0;
  padding-left: 20px;
}
</style>
