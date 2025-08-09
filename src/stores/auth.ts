import { defineStore } from 'pinia'
import { ref, computed, readonly } from 'vue'
import type { User, Session } from '@supabase/supabase-js'
import { useSupabase } from '@/composables/useSupabase'

interface UserCompany {
  company_id: string
  company_name: string
  role: string
  is_active: boolean
}

export const useAuthStore = defineStore('auth', () => {
  const { supabase } = useSupabase()

  // State
  const user = ref<User | null>(null)
  const session = ref<Session | null>(null)
  const userCompanies = ref<UserCompany[]>([])
  const currentCompanyId = ref<string | null>(null)
  const loading = ref(false)
  const initialized = ref(false)

  // Getters
  const isAuthenticated = computed(() => !!user.value && !!session.value)
  const currentCompany = computed(() =>
    userCompanies.value.find(company => company.company_id === currentCompanyId.value)
  )
  const hasActiveCompanies = computed(() =>
    userCompanies.value.some(company => company.is_active)
  )

  // Actions
  async function initialize() {
    if (initialized.value) return

    loading.value = true
    try {
      // Get initial session
      const { data: { session: initialSession } } = await supabase.auth.getSession()

      if (initialSession) {
        session.value = initialSession
        user.value = initialSession.user
        await loadUserCompanies()
      }

      // Listen for auth changes
      supabase.auth.onAuthStateChange(async (event, newSession) => {
        session.value = newSession
        user.value = newSession?.user ?? null

        if (event === 'SIGNED_IN' && newSession?.user) {
          await loadUserCompanies()
        } else if (event === 'SIGNED_OUT') {
          clearUserData()
        }
      })

      initialized.value = true
    } catch (error) {
      console.error('Error initializing auth:', error)
    } finally {
      loading.value = false
    }
  }

  async function signIn(email: string, password: string) {
    loading.value = true
    try {
      const { data, error } = await supabase.auth.signInWithPassword({
        email,
        password
      })

      if (error) throw error

      // User companies will be loaded automatically via onAuthStateChange
      return { data, error: null }
    } catch (error) {
      console.error('Sign in error:', error)
      return { data: null, error }
    } finally {
      loading.value = false
    }
  }

  async function signOut() {
    loading.value = true
    try {
      const { error } = await supabase.auth.signOut()
      if (error) throw error

      // Clear user data will be handled by onAuthStateChange
      return { error: null }
    } catch (error) {
      console.error('Sign out error:', error)
      return { error }
    } finally {
      loading.value = false
    }
  }

  async function loadUserCompanies() {
    try {
      const { getUserCompanies } = useSupabase()
      const { data, error } = await getUserCompanies()

      if (error) {
        console.error('Error loading user companies:', error)
        return
      }

      userCompanies.value = data || []

      // Set current company to the first active company if none is set
      if (!currentCompanyId.value && userCompanies.value.length > 0) {
        const activeCompany = userCompanies.value.find(company => company.is_active)
        if (activeCompany) {
          currentCompanyId.value = activeCompany.company_id
        }
      }
    } catch (error) {
      console.error('Error loading user companies:', error)
    }
  }

  function setCurrentCompany(companyId: string) {
    const company = userCompanies.value.find(c => c.company_id === companyId && c.is_active)
    if (company) {
      currentCompanyId.value = companyId
      // Store in localStorage for persistence
      localStorage.setItem('currentCompanyId', companyId)
    }
  }

  function clearUserData() {
    user.value = null
    session.value = null
    userCompanies.value = []
    currentCompanyId.value = null
    localStorage.removeItem('currentCompanyId')
  }

  // Check if user has permission for current company
  function hasPermission(permission: string): boolean {
    if (!currentCompany.value) return false

    const role = currentCompany.value.role

    // Define role hierarchy and permissions
    const rolePermissions: Record<string, string[]> = {
      'OWNER': ['*'], // Owner has all permissions
      'ADMIN': ['manage_employees', 'manage_payroll', 'view_reports', 'manage_companies'],
      'HR_MANAGER': ['manage_employees', 'manage_payroll', 'view_reports'],
      'HR_ASSISTANT': ['manage_employees', 'view_reports'],
      'VIEWER': ['view_reports']
    }

    const permissions = rolePermissions[role] || []
    return permissions.includes('*') || permissions.includes(permission)
  }

  // Restore current company from localStorage on initialization
  function restoreCurrentCompany() {
    const savedCompanyId = localStorage.getItem('currentCompanyId')
    if (savedCompanyId && userCompanies.value.some(c => c.company_id === savedCompanyId && c.is_active)) {
      currentCompanyId.value = savedCompanyId
    }
  }

  return {
    // State
    user: readonly(user),
    session: readonly(session),
    userCompanies: readonly(userCompanies),
    currentCompanyId: readonly(currentCompanyId),
    loading: readonly(loading),
    initialized: readonly(initialized),

    // Getters
    isAuthenticated,
    currentCompany,
    hasActiveCompanies,

    // Actions
    initialize,
    signIn,
    signOut,
    loadUserCompanies,
    setCurrentCompany,
    hasPermission,
    restoreCurrentCompany
  }
})
