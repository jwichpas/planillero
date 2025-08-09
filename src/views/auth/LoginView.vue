<template>
  <LoginForm
    :loading="loading"
    :error="error"
    @submit="handleLogin"
    @forgot-password="handleForgotPassword"
    @register="handleRegister"
  />
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { useAuth } from '@/composables/useAuth'
import LoginForm from '@/components/forms/LoginForm.vue'
import type { LoginCredentials } from '@/composables/useAuth'

const router = useRouter()
const { login, loading, isAuthenticated, initialize } = useAuth()

const error = ref<string | null>(null)

// Initialize auth state on component mount
onMounted(async () => {
  await initialize()

  // Redirect if already authenticated
  if (isAuthenticated.value) {
    await router.push('/dashboard')
  }
})

async function handleLogin(credentials: LoginCredentials) {
  error.value = null

  try {
    const result = await login(credentials)

    if (result.success) {
      // Redirect to dashboard after successful login
      await router.push('/dashboard')
    } else {
      // Handle login error
      if (result.error) {
        error.value = getErrorMessage(result.error)
      }
    }
  } catch (err) {
    error.value = 'Ocurrió un error inesperado. Por favor, intenta nuevamente.'
    console.error('Login error:', err)
  }
}

function handleForgotPassword() {
  // TODO: Implement forgot password functionality
  console.log('Forgot password clicked')
  // For now, just show an alert
  alert('Funcionalidad de recuperación de contraseña próximamente disponible. Contacta al administrador.')
}

function handleRegister() {
  // TODO: Implement register functionality or redirect to contact
  console.log('Register clicked')
  // For now, just show an alert
  alert('Para obtener acceso al sistema, contacta al administrador de tu empresa.')
}

function getErrorMessage(error: Error | any): string {
  // Handle specific Supabase auth errors
  if (error?.message) {
    const message = error.message.toLowerCase()

    if (message.includes('invalid login credentials') || message.includes('invalid email or password')) {
      return 'Credenciales incorrectas. Verifica tu email y contraseña.'
    }

    if (message.includes('email not confirmed')) {
      return 'Tu cuenta no ha sido confirmada. Revisa tu correo electrónico.'
    }

    if (message.includes('too many requests')) {
      return 'Demasiados intentos de inicio de sesión. Espera unos minutos antes de intentar nuevamente.'
    }

    if (message.includes('network')) {
      return 'Error de conexión. Verifica tu conexión a internet.'
    }

    // Return the original message for other errors
    return error.message
  }

  return 'Error de autenticación. Por favor, intenta nuevamente.'
}
</script>
