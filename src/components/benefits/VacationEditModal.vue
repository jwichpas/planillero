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
                  <div class="mx-auto flex h-12 w-12 items-center justify-center rounded-full bg-indigo-100">
                    <Pencil class="h-6 w-6 text-indigo-600" />
                  </div>
                  <div class="mt-3 text-center sm:mt-5">
                    <DialogTitle as="h3" class="text-base font-semibold leading-6 text-gray-900">
                      Editar Período Vacacional
                    </DialogTitle>
                    <div class="mt-2">
                      <p class="text-sm text-gray-500">
                        Modifica la información del período vacacional de
                        <strong>{{ vacationRecord?.employees?.full_name }}</strong>
                      </p>
                    </div>
                  </div>
                </div>

                <div v-if="vacationRecord" class="mt-6 space-y-4">
                  <!-- Employee Info (Read-only) -->
                  <div class="bg-gray-50 rounded-lg p-3">
                    <div class="text-sm">
                      <span class="font-medium text-gray-700">Empleado:</span>
                      <span class="ml-2">{{ vacationRecord.employees?.full_name }}</span>
                      <span class="mx-2">•</span>
                      <span class="font-medium text-gray-700">Año:</span>
                      <span class="ml-2">{{ vacationRecord.vacation_year }}</span>
                    </div>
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
                    />
                    <p class="mt-1 text-xs text-gray-500">
                      Días de vacaciones ganados según régimen laboral
                    </p>
                  </div>

                  <!-- Pending Days -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">
                      Días Pendientes
                    </label>
                    <input
                      v-model.number="form.pending_days"
                      type="number"
                      min="0"
                      :max="form.earned_days"
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                    />
                    <p class="mt-1 text-xs text-gray-500">
                      Días pendientes de tomar (se calcula automáticamente si se deja vacío)
                    </p>
                  </div>

                  <!-- Taken Days -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">
                      Días Tomados
                    </label>
                    <input
                      v-model.number="form.taken_days"
                      type="number"
                      min="0"
                      :max="form.earned_days"
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                    />
                  </div>

                  <!-- Status -->
                  <div>
                    <label class="block text-sm font-medium text-gray-700 mb-1">
                      Estado <span class="text-red-500">*</span>
                    </label>
                    <select
                      v-model="form.status"
                      required
                      class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                    >
                      <option value="PENDING">Pendiente</option>
                      <option value="TAKEN">Tomadas</option>
                      <option value="COMPENSATED">Compensadas</option>
                    </select>
                  </div>

                  <!-- Dates (if taken) -->
                  <div v-if="form.status === 'TAKEN'" class="space-y-4">
                    <div>
                      <label class="block text-sm font-medium text-gray-700 mb-1">
                        Fecha de Inicio
                      </label>
                      <input
                        v-model="form.start_date"
                        type="date"
                        class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                      />
                    </div>

                    <div>
                      <label class="block text-sm font-medium text-gray-700 mb-1">
                        Fecha de Fin
                      </label>
                      <input
                        v-model="form.end_date"
                        type="date"
                        :min="form.start_date"
                        class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                      />
                    </div>

                    <div>
                      <label class="block text-sm font-medium text-gray-700 mb-1">
                        Pago Vacacional (S/)
                      </label>
                      <input
                        v-model.number="form.vacation_pay"
                        type="number"
                        step="0.01"
                        min="0"
                        class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                      />
                    </div>

                    <div>
                      <label class="block text-sm font-medium text-gray-700 mb-1">
                        Tercio Adicional (S/)
                      </label>
                      <input
                        v-model.number="form.additional_third"
                        type="number"
                        step="0.01"
                        min="0"
                        class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                      />
                    </div>
                  </div>

                  <!-- Compensation (if compensated) -->
                  <div v-if="form.status === 'COMPENSATED'" class="space-y-4">
                    <div>
                      <label class="block text-sm font-medium text-gray-700 mb-1">
                        Compensación (S/)
                      </label>
                      <input
                        v-model.number="form.compensation_pay"
                        type="number"
                        step="0.01"
                        min="0"
                        class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                      />
                    </div>

                    <div>
                      <label class="block text-sm font-medium text-gray-700 mb-1">
                        Motivo de Compensación
                      </label>
                      <select
                        v-model="form.compensation_reason"
                        class="block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 text-sm"
                      >
                        <option value="">Seleccionar motivo...</option>
                        <option value="EXPIRY">Vencimiento del período</option>
                        <option value="TERMINATION">Cese del empleado</option>
                        <option value="EMPLOYEE_REQUEST">Solicitud del empleado</option>
                        <option value="COMPANY_NEEDS">Necesidades de la empresa</option>
                      </select>
                    </div>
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
                    {{ loading ? 'Guardando...' : 'Guardar Cambios' }}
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
import { ref, watch } from 'vue'
import { Dialog, DialogPanel, DialogTitle, TransitionChild, TransitionRoot } from '@headlessui/vue'
import { Pencil } from 'lucide-vue-next'
import { useBenefitsStore } from '@/stores/benefits'

interface Props {
  show: boolean
  vacationRecord: unknown
}

interface Emits {
  (e: 'close'): void
  (e: 'updated'): void
}

const props = defineProps<Props>()
const emit = defineEmits<Emits>()

const benefitsStore = useBenefitsStore()

// Form state
const form = ref({
  earned_days: null as number | null,
  pending_days: null as number | null,
  taken_days: null as number | null,
  status: 'PENDING' as 'PENDING' | 'TAKEN' | 'COMPENSATED',
  start_date: '',
  end_date: '',
  vacation_pay: null as number | null,
  additional_third: null as number | null,
  compensation_pay: null as number | null,
  compensation_reason: '',
  expiry_date: '',
  notes: '',
})

const loading = ref(false)

// Methods
const resetForm = () => {
  if (props.vacationRecord) {
    form.value = {
      earned_days: props.vacationRecord.earned_days,
      pending_days: props.vacationRecord.pending_days,
      taken_days: props.vacationRecord.taken_days || 0,
      status: props.vacationRecord.status,
      start_date: props.vacationRecord.start_date || '',
      end_date: props.vacationRecord.end_date || '',
      vacation_pay: props.vacationRecord.vacation_pay,
      additional_third: props.vacationRecord.additional_third,
      compensation_pay: props.vacationRecord.compensation_pay,
      compensation_reason: props.vacationRecord.compensation_reason || '',
      expiry_date: props.vacationRecord.expiry_date || '',
      notes: props.vacationRecord.notes || '',
    }
  }
}

const handleSubmit = async () => {
  if (!props.vacationRecord || !form.value.earned_days) {
    return
  }

  loading.value = true

  try {
    // Calculate pending days if not provided
    const pendingDays = form.value.pending_days ?? (form.value.earned_days - (form.value.taken_days || 0))

    const updates = {
      earned_days: form.value.earned_days,
      pending_days: pendingDays,
      taken_days: form.value.taken_days || 0,
      status: form.value.status,
      start_date: form.value.start_date || null,
      end_date: form.value.end_date || null,
      vacation_pay: form.value.vacation_pay || null,
      additional_third: form.value.additional_third || null,
      compensation_pay: form.value.compensation_pay || null,
      compensation_reason: form.value.compensation_reason || null,
      expiry_date: form.value.expiry_date || null,
      notes: form.value.notes || null,
    }

    await benefitsStore.updateVacationRecord(props.vacationRecord.id, updates)

    emit('updated')
  } catch (error) {
    console.error('Error updating vacation record:', error)
  } finally {
    loading.value = false
  }
}

// Watch for modal show/hide and vacation record changes
watch(
  () => [props.show, props.vacationRecord],
  ([show, record]) => {
    if (show && record) {
      resetForm()
    }
  },
  { immediate: true },
)
</script>
