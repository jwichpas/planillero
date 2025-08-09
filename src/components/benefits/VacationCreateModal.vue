<template>
  <TransitionRoot as="template" :show="show">
    <Dialog as="div" class="relative z-10" @close="$emit('close')">
      <TransitionChild
        as="template"
        enter="ease-out duration-300"
        enter-from="opacity-0"
        enter-to="opacity-100"
        leave="ease-in duration-200"
        leave-from="opacity-100"
        leave-to="opacity-0"
      >
        <div class="fixed inset-0 bg-gray-500 bg-opacity-75 transition-opacity" />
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
            <DialogPanel
              class="relative transform overflow-hidden rounded-lg bg-white px-4 pb-4 pt-5 text-left shadow-xl transition-all sm:my-8 sm:w-full sm:max-w-lg sm:p-6"
            >
              <form @submit.prevent="handleSubmit">
                <div>
                  <div class="mx-auto flex h-12 w-12 items-center justify-center rounded-full bg-green-100">
                    <Calendar class="h-6 w-6 text-green-600" />
                  </div>
                  <div class="mt-3 text-center sm:mt-5">
                    <DialogTitle as="h3" class="text-base font-semibold leading-6 text-gray-900">
                      Crear Período Vacacional
                    </DialogTitle>
                    <div class="mt-2">
                      <p class="text-sm text-gray-500">
                        Registra un nuevo período vacacional para el empleado seleccionado
                      </p>
                    </div>
                  </div>
                </div>

                <div class="mt-6 space-y-4">
                  <!-- Employee Selection -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">
                      Empleado <span class="text-red-500">*</span>
                    </label>
                    <select
                      v-model="form.employee_id"
                      required
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                    >
                      <option value="">Seleccionar empleado...</option>
                      <option v-for="employee in employees" :key="employee.id" :value="employee.id">
                        {{ employee.full_name }} - {{ employee.document_number }}
                      </option>
                    </select>
                  </div>

                  <!-- Vacation Year -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">
                      Año Vacacional <span class="text-red-500">*</span>
                    </label>
                    <select
                      v-model="form.vacation_year"
                      required
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                    >
                      <option value="">Seleccionar año...</option>
                      <option v-for="year in availableYears" :key="year" :value="year">
                        {{ year }}
                      </option>
                    </select>
                  </div>

                  <!-- Earned Days -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">
                      Días Ganados <span class="text-red-500">*</span>
                    </label>
                    <input
                      v-model.number="form.earned_days"
                      type="number"
                      min="1"
                      max="30"
                      required
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                      placeholder="Días de vacaciones ganados"
                    />
                    <p class="mt-1 text-xs text-gray-500">
                      Régimen general: 30 días, REMYPE: 15 días
                    </p>
                  </div>

                  <!-- Expiry Date -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">
                      Fecha de Vencimiento
                    </label>
                    <input
                      v-model="form.expiry_date"
                      type="date"
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                    />
                    <p class="mt-1 text-xs text-gray-500">
                      Fecha límite para tomar las vacaciones (opcional)
                    </p>
                  </div>

                  <!-- Notes -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">Notas</label>
                    <textarea
                      v-model="form.notes"
                      rows="3"
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                      placeholder="Observaciones adicionales..."
                    ></textarea>
                  </div>
                </div>

                <div class="mt-6 sm:mt-6 sm:grid sm:grid-flow-row-dense sm:grid-cols-2 sm:gap-3">
                  <button
                    type="submit"
                    :disabled="loading"
                    class="inline-flex w-full justify-center rounded-md bg-indigo-600 px-3 py-2 text-sm font-semibold text-white shadow-sm hover:bg-indigo-500 focus-visible:outline focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-indigo-600 disabled:opacity-50 sm:col-start-2"
                  >
                    {{ loading ? 'Creando...' : 'Crear Período' }}
                  </button>
                  <button
                    type="button"
                    @click="$emit('close')"
                    class="mt-3 inline-flex w-full justify-center rounded-md bg-white px-3 py-2 text-sm font-semibold text-gray-900 shadow-sm ring-1 ring-inset ring-gray-300 hover:bg-gray-50 sm:col-start-1 sm:mt-0"
                  >
                    Cancelar
                  </button>
                </div>
              </form>
            </DialogPanel>
          </TransitionChild>
        </div>
      </div>
    </Dialog>
  </TransitionRoot>
</template>

<script setup lang="ts">
import { ref, computed, watch } from 'vue'
import { Dialog, DialogPanel, DialogTitle, TransitionChild, TransitionRoot } from '@headlessui/vue'
import { Calendar } from 'lucide-vue-next'
import { useBenefitsStore } from '@/stores/benefits'

interface Props {
  show: boolean
  employees: unknown[]
}

interface Emits {
  (e: 'close'): void
  (e: 'created'): void
}

const props = defineProps<Props>()
const emit = defineEmits<Emits>()

const benefitsStore = useBenefitsStore()

// Form state
const form = ref({
  employee_id: '',
  vacation_year: null as number | null,
  earned_days: null as number | null,
  expiry_date: '',
  notes: '',
})

const loading = ref(false)

// Computed
const availableYears = computed(() => {
  const currentYear = new Date().getFullYear()
  const years = []
  for (let i = currentYear - 2; i <= currentYear + 1; i++) {
    years.push(i)
  }
  return years
})

// Methods
const resetForm = () => {
  form.value = {
    employee_id: '',
    vacation_year: null,
    earned_days: null,
    expiry_date: '',
    notes: '',
  }
}

const handleSubmit = async () => {
  if (!form.value.employee_id || !form.value.vacation_year) {
    return
  }

  loading.value = true

  try {
    // Calculate vacation balance for the employee and year
    await benefitsStore.calculateVacationBalance(form.value.employee_id, form.value.vacation_year)

    emit('created')
    resetForm()
  } catch (error) {
    console.error('Error creating vacation balance:', error)
  } finally {
    loading.value = false
  }
}

// Watch for modal close to reset form
watch(
  () => props.show,
  (newValue) => {
    if (!newValue) {
      resetForm()
    }
  },
)
</script>
