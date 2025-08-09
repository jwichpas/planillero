import './assets/main.css'

import { createApp } from 'vue'
import { createPinia } from 'pinia'
import VueApexCharts from 'vue3-apexcharts'

import App from './App.vue'
import router from './router'

const app = createApp(App)
const pinia = createPinia()

app.use(pinia)
app.use(router)
app.component('apexchart', VueApexCharts)

// Initialize auth store after pinia is set up
import { useAuthStore } from '@/stores/auth'
const authStore = useAuthStore()
authStore.initialize()

// Initialize theme
import { useTheme } from '@/composables/useTheme'
useTheme()

app.mount('#app')
