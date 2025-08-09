import { supabase } from '@/utils/supabase'
import type { Database } from '@/utils/supabase'

export function useSupabase() {
  return {
    supabase,
    // Helper function to get current user
    getCurrentUser: () => supabase.auth.getUser(),

    // Helper function to get session
    getSession: () => supabase.auth.getSession(),

    // Helper function to sign out
    signOut: () => supabase.auth.signOut(),

    // Helper function to sign in with email and password
    signInWithPassword: (email: string, password: string) =>
      supabase.auth.signInWithPassword({ email, password }),

    // Helper function to get user companies using RPC
    getUserCompanies: async () => {
      const { data: { user } } = await supabase.auth.getUser()
      if (!user) {
        return { data: null, error: new Error('User not authenticated') }
      }
      return supabase.rpc('get_user_companies', { user_uuid: user.id })
    },

    // Helper function to check if user has permission for a company
    userHasPermission: async (companyId: string, resourceName: string, actionName: string) => {
      const { data: { user } } = await supabase.auth.getUser()
      if (!user) {
        return { data: null, error: new Error('User not authenticated') }
      }
      return supabase.rpc('user_has_permission', {
        user_uuid: user.id,
        company_uuid: companyId,
        resource_name: resourceName,
        action_name: actionName
      })
    },
  }
}

export type SupabaseClient = typeof supabase
export type { Database }
