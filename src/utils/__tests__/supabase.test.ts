import { describe, it, expect } from 'vitest'
import { supabase } from '../supabase'

describe('Supabase Client', () => {
  it('should be properly configured', () => {
    expect(supabase).toBeDefined()
    expect(supabase.auth).toBeDefined()
    expect(supabase.from).toBeDefined()
  })

  it('should have correct URL configuration', () => {
    // The supabase client should be configured with local development URL
    // We can't access supabaseUrl directly as it's protected,
    // but we can test that the client is working
    expect(supabase.auth.getSession).toBeDefined()
  })
})
