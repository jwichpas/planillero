<template>
  <div class="min-h-screen flex items-center justify-center bg-gray-50 py-12 px-4 sm:px-6 lg:px-8">
    <div class="max-w-md w-full space-y-8">
      <!-- Header -->
      <div class="text-center">
        <div class="mx-auto h-12 w-12 flex items-center justify-center rounded-full bg-indigo-100">
          <Building2 class="h-6 w-6 text-indigo-600" />
        </div>
        <h2 class="mt-6 text-3xl font-extrabold text-gray-900">
          Sistema de Planillas
        </h2>
        <p class="mt-2 text-sm text-gray-600">
          Ingresa a tu cuenta para continuar
        </p>
      </div>

      <!-- Form -->
      <form class="mt-8 space-y-6" @submit.prevent="handleSubmit">
        <div class="space-y-4">
          <!-- Email Field -->
          <div>
            <label for="email" class="block text-sm font-medium text-gray-700">
              Correo electrónico
            </label>
            <div class="mt-1 relative">
              <input
                id="email"
                v-model="form.email"
                type="email"
                autocomplete="email"
                required
                :disabled="loading"
                class="appearance-none relative block w-full px-3 py-2 border border-gray-300 placeholder-gray-500 text-gray-900 rounded-md focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 focus:z-10 sm:text-sm disabled:bg-gray-100 disabled:cursor-not-allowed"
                :class="{
                  'border-red-300 focus:border-red-500 focus:ring-red-500': errors.email,
                  'pr-10': errors.email
                }"
                placeholder="tu@empresa.com"
              />
              <div v-if="errors.email" class="absolute inset-y-0 right-0 pr-3 flex items-center pointer-events-none">
                <AlertCircle class="h-5 w-5 text-red-500" />
              </div>
            </div>
            <p v-if="errors.email" class="mt-1 text-sm text-red-600">
              {{ errors.email }}
            </p>
          </div>

          <!-- Password Field -->
          <div>
            <label for="password" class="block text-sm font-medium text-gray-700">
              Contraseña
            </label>
            <div class="mt-1 relative">
              <input
                id="password"
                v-model="form.password"
                :type="showPassword ? 'text' : 'password'"
                autocomplete="current-password"
                required
                :disabled="loading"
                class="appearance-none relative block w-full px-3 py-2 pr-10 border border-gray-300 placeholder-gray-500 text-gray-900 rounded-md focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 focus:z-10 sm:text-sm disabled:bg-gray-100 disabled:cursor-not-allowed"
                :class="{
                  'border-red-300 focus:border-red-500 focus:ring-red-500': errors.password
                }"
                placeholder="••••••••"
              />
              <button
                type="button"
                @click="togglePasswordVisibility"
                :disabled="loading"
                class="absolute inset-y-0 right-0 pr-3 flex items-center disabled:cursor-not-allowed"
              >
                <Eye v-if="!showPassword" class="h-5 w-5 text-gray-400 hover:text-gray-500" />
                <EyeOff v-else class="h-5 w-5 text-gray-400 hover:text-gray-500" />
              </button>
            </div>
            <p v-if="errors.password" class="mt-1 text-sm text-red-600">
              {{ errors.password }}
            </p>
          </div>
        </div>

        <!-- Remember me -->
        <div class="flex items-center justify-between">
          <div class="flex items-center">
            <input
              id="remember-me"
              v-model="form.rememberMe"
              type="checkbox"
              :disabled="loading"
              class="h-4 w-4 text-indigo-600 focus:ring-indigo-500 border-gray-300 rounded disabled:cursor-not-allowed"
            />
            <label for="remember-me" class="ml-2 block text-sm text-gray-900">
              Recordarme
            </label>
          </div>

          <div class="text-sm">
            <a
              href="#"
              class="font-medium text-indigo-600 hover:text-indigo-500 focus:outline-none focus:underline transition duration-150 ease-in-out"
              @click.prevent="$emit('forgot-password')"
            >
              ¿Olvidaste tu contraseña?
            </a>
          </div>
        </div>

        <!-- Error Message -->
        <div v-if="generalError" class="rounded-md bg-red-50 p-4">
          <div class="flex">
            <div class="flex-shrink-0">
              <AlertCircle class="h-5 w-5 text-red-400" />
            </div>
            <div class="ml-3">
              <h3 class="text-sm font-medium text-red-800">
                Error de autenticación
              </h3>
              <div class="mt-2 text-sm text-red-700">
                <p>{{ generalError }}</p>
              </div>
            </div>
          </div>
        </div>

        <!-- Submit Button -->
        <div>
          <button
            type="submit"
            :disabled="loading || !isFormValid"
            class="group relative w-full flex justify-center py-2 px-4 border border-transparent text-sm font-medium rounded-md text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500 disabled:opacity-50 disabled:cursor-not-allowed transition duration-150 ease-in-out"
          >
            <span v-if="loading" class="absolute left-0 inset-y-0 flex items-center pl-3">
              <Loader2 class="h-5 w-5 text-indigo-500 animate-spin" />
            </span>
            <span v-if="loading">Iniciando sesión...</span>
            <span v-else>Iniciar sesión</span>
          </button>
        </div>

        <!-- Additional Links -->
        <div class="text-center">
          <p class="text-sm text-gray-600">
            ¿No tienes una cuenta?
            <a
              href="#"
              class="font-medium text-indigo-600 hover:text-indigo-500 focus:outline-none focus:underline transition duration-150 ease-in-out"
              @click.prevent="$emit('register')"
            >
              Contacta al administrador
            </a>
          </p>
        </div>
      </form>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, reactive } from 'vue'
import { Building2, Eye, EyeOff, AlertCircle, Loader2 } from 'lucide-vue-next'

interface LoginFormData {
  email: string
  password: string
  rememberMe: boolean
}

interface FormErrors {
  email?: string
  password?: string
}

// Props
interface Props {
  loading?: boolean
  error?: string | null
}

const props = withDefaults(defineProps<Props>(), {
  loading: false,
  error: null
})

// Emits
interface Emits {
  submit: [credentials: { email: string; password: string; rememberMe: boolean }]
  'forgot-password': []
  register: []
}

const emit = defineEmits<Emits>()

// Form state
const form = reactive<LoginFormData>({
  email: '',
  password: '',
  rememberMe: false
})

const errors = reactive<FormErrors>({})
const showPassword = ref(false)

// Computed
const generalError = computed(() => props.error)

const isFormValid = computed(() => {
  return (
    form.email.trim() !== '' &&
    form.password.trim() !== '' &&
    isValidEmail(form.email) &&
    Object.keys(errors).length === 0
  )
})

// Methods
function isValidEmail(email: string): boolean {
  const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/
  return emailRegex.test(email)
}

function validateField(field: keyof FormErrors): void {
  switch (field) {
    case 'email':
      if (!form.email.trim()) {
        errors.email = 'El correo electrónico es requerido'
      } else if (!isValidEmail(form.email)) {
        errors.email = 'Ingresa un correo electrónico válido'
      } else {
        delete errors.email
      }
      break
    case 'password':
      if (!form.password.trim()) {
        errors.password = 'La contraseña es requerida'
      } else if (form.password.length < 6) {
        errors.password = 'La contraseña debe tener al menos 6 caracteres'
      } else {
        delete errors.password
      }
      break
  }
}

function validateForm(): boolean {
  validateField('email')
  validateField('password')
  return Object.keys(errors).length === 0
}

function togglePasswordVisibility(): void {
  showPassword.value = !showPassword.value
}

function handleSubmit(): void {
  if (!validateForm()) {
    return
  }

  emit('submit', {
    email: form.email.trim(),
    password: form.password,
    rememberMe: form.rememberMe
  })
}

// Watch for field changes to clear errors
import { watch } from 'vue'

watch(() => form.email, () => {
  if (errors.email) {
    validateField('email')
  }
})

watch(() => form.password, () => {
  if (errors.password) {
    validateField('password')
  }
})

// Clear general error when form changes
watch([() => form.email, () => form.password], () => {
  // This will be handled by the parent component
})
</script>

<style scoped>
/* Additional custom styles if needed */
.animate-spin {
  animation: spin 1s linear infinite;
}

@keyframes spin {
  from {
    transform: rotate(0deg);
  }
  to {
    transform: rotate(360deg);
  }
}
</style>
