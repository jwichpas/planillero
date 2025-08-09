import { ref, onMounted, watch, getCurrentInstance } from 'vue'

export type Theme = 'light' | 'dark' | 'system'

const isDark = ref(false)
const theme = ref<Theme>('system')
let initialized = false
let mediaQuery: MediaQueryList | null = null

// Initialize theme immediately for SSR compatibility
if (typeof window !== 'undefined') {
  const savedTheme = localStorage.getItem('theme') as Theme || 'system'
  theme.value = savedTheme
}

export function useTheme() {
  // Initialize only once
  if (!initialized && typeof window !== 'undefined') {
    initialized = true
    mediaQuery = window.matchMedia('(prefers-color-scheme: dark)')

    // Set up media query listener
    mediaQuery.addEventListener('change', () => {
      if (theme.value === 'system') {
        updateTheme()
      }
    })

    // Initial theme update
    updateTheme()
  }

  // If we're in a component context, use onMounted for additional setup
  const instance = getCurrentInstance()
  if (instance) {
    onMounted(() => {
      if (!initialized && typeof window !== 'undefined') {
        initialized = true
        mediaQuery = window.matchMedia('(prefers-color-scheme: dark)')

        mediaQuery.addEventListener('change', () => {
          if (theme.value === 'system') {
            updateTheme()
          }
        })

        updateTheme()
      }
    })
  }

  // Watch for theme changes
  watch(theme, () => {
    updateTheme()
    if (typeof window !== 'undefined') {
      localStorage.setItem('theme', theme.value)
    }
  })

  function updateTheme() {
    if (typeof window === 'undefined') return

    const root = document.documentElement

    if (theme.value === 'dark') {
      isDark.value = true
      root.classList.add('dark')
    } else if (theme.value === 'light') {
      isDark.value = false
      root.classList.remove('dark')
    } else {
      // System theme
      const prefersDark = mediaQuery ? mediaQuery.matches : false
      isDark.value = prefersDark
      if (prefersDark) {
        root.classList.add('dark')
      } else {
        root.classList.remove('dark')
      }
    }
  }

  function setTheme(newTheme: Theme) {
    theme.value = newTheme
  }

  function toggleTheme() {
    if (theme.value === 'light') {
      setTheme('dark')
    } else if (theme.value === 'dark') {
      setTheme('system')
    } else {
      setTheme('light')
    }
  }

  return {
    theme,
    isDark,
    setTheme,
    toggleTheme
  }
}
