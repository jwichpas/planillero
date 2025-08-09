import { computed } from 'vue'
import { useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'
import type { AuthError } from '@supabase/supabase-js'

interface LoginCredentials {
  email: string
  password: string
}

interface AuthResult {
  success: boolean
  error?: AuthError | Error | null
}

export function useAuth() {
  const authStore = useAuthStore()
  const router = useRouter()

  // Reactive state from store
  const user = computed(() => authStore.user)
  const session = computed(() => authStore.session)
  const userCompanies = computed(() => authStore.userCompanies)
  const currentCompany = computed(() => authStore.currentCompany)
  const currentCompanyId = computed(() => authStore.currentCompanyId)
  const loading = computed(() => authStore.loading)
  const isAuthenticated = computed(() => authStore.isAuthenticated)
  const hasActiveCompanies = computed(() => authStore.hasActiveCompanies)
  const initialized = computed(() => authStore.initialized)

  // Initialize auth state
  async function initialize(): Promise<void> {
    await authStore.initialize()

    // Restore current company from localStorage if available
    if (isAuthenticated.value && userCompanies.value.length > 0) {
      authStore.restoreCurrentCompany()
    }
  }

  // Login function
  async function login(credentials: LoginCredentials): Promise<AuthResult> {
    try {
      const { data, error } = await authStore.signIn(credentials.email, credentials.password)

      if (error) {
        return {
          success: false,
          error: error as AuthError,
        }
      }

      // Wait for user companies to load
      await authStore.loadUserCompanies()

      // Check if user has access to any active companies
      if (!hasActiveCompanies.value) {
        await logout()
        return {
          success: false,
          error: new Error('No tienes acceso a ninguna empresa activa. Contacta al administrador.'),
        }
      }

      return {
        success: true,
        error: null,
      }
    } catch (error) {
      return {
        success: false,
        error: error as Error,
      }
    }
  }

  // Logout function
  async function logout(): Promise<AuthResult> {
    try {
      const { error } = await authStore.signOut()

      if (error) {
        return {
          success: false,
          error: error as AuthError,
        }
      }

      // Redirect to login page
      await router.push('/login')

      return {
        success: true,
        error: null,
      }
    } catch (error) {
      return {
        success: false,
        error: error as Error,
      }
    }
  }

  // Set current company
  function setCurrentCompany(companyId: string): boolean {
    const company = userCompanies.value.find((c) => c.company_id === companyId && c.is_active)

    if (!company) {
      return false
    }

    authStore.setCurrentCompany(companyId)
    return true
  }

  // Check permissions
  function hasPermission(permission: string): boolean {
    return authStore.hasPermission(permission)
  }

  // Check if user can access a specific company
  function canAccessCompany(companyId: string): boolean {
    return userCompanies.value.some(
      (company) => company.company_id === companyId && company.is_active,
    )
  }

  // Get user role for current company
  function getCurrentUserRole(): string | null {
    return currentCompany.value?.role || null
  }

  // Check if user is owner of current company
  function isOwner(): boolean {
    return getCurrentUserRole() === 'OWNER'
  }

  // Check if user is admin or owner of current company
  function isAdminOrOwner(): boolean {
    const role = getCurrentUserRole()
    return role === 'OWNER' || role === 'ADMIN'
  }

  // Refresh user companies (useful after company changes)
  async function refreshUserCompanies(): Promise<void> {
    await authStore.loadUserCompanies()
  }

  // Get formatted user display name
  function getUserDisplayName(): string {
    if (!user.value) return ''

    // Try to get name from user metadata first
    const metadata = user.value.user_metadata
    if (metadata?.full_name) return metadata.full_name
    if (metadata?.first_name && metadata?.last_name) {
      return `${metadata.first_name} ${metadata.last_name}`
    }

    // Fallback to email
    return user.value.email || 'Usuario'
  }

  // Get user initials for avatar
  function getUserInitials(): string {
    const displayName = getUserDisplayName()

    if (displayName === 'Usuario') {
      return user.value?.email?.charAt(0).toUpperCase() || 'U'
    }

    const names = displayName.split(' ')
    if (names.length >= 2) {
      return `${names[0].charAt(0)}${names[1].charAt(0)}`.toUpperCase()
    }

    return names[0]?.charAt(0).toUpperCase() || 'U'
  }

  // Validate authentication state and redirect if needed
  async function requireAuth(): Promise<boolean> {
    if (!initialized.value) {
      await initialize()
    }

    if (!isAuthenticated.value) {
      await router.push('/login')
      return false
    }

    if (!hasActiveCompanies.value) {
      await logout()
      return false
    }

    return true
  }

  // Check if current route requires authentication
  function requiresAuth(routeName?: string): boolean {
    const publicRoutes = ['login', 'register', 'forgot-password']
    return !publicRoutes.includes(routeName || '')
  }

  return {
    // State
    user,
    session,
    userCompanies,
    currentCompany,
    currentCompanyId,
    loading,
    isAuthenticated,
    hasActiveCompanies,
    initialized,

    // Actions
    initialize,
    login,
    logout,
    setCurrentCompany,
    hasPermission,
    canAccessCompany,
    getCurrentUserRole,
    isOwner,
    isAdminOrOwner,
    refreshUserCompanies,
    getUserDisplayName,
    getUserInitials,
    requireAuth,
    requiresAuth,
  }
}

// Export types for use in components
export type { LoginCredentials, AuthResult }
