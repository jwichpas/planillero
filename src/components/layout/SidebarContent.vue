<template>
  <div class="flex flex-col flex-grow pt-5 overflow-y-auto bg-white dark:bg-gray-900 border-r border-gray-200 dark:border-gray-700 shadow-sm">
    <!-- Logo -->
    <div class="flex items-center flex-shrink-0 px-4 transition-all duration-300">
      <Transition
        name="fade"
        mode="out-in"
        enter-active-class="transition-all duration-300 ease-out"
        leave-active-class="transition-all duration-200 ease-in"
        enter-from-class="opacity-0 scale-95"
        enter-to-class="opacity-100 scale-100"
        leave-from-class="opacity-100 scale-100"
        leave-to-class="opacity-0 scale-95"
      >
        <h1 v-if="!props.isCollapsed" class="text-xl font-semibold text-gray-900 dark:text-white">
          Planillero
        </h1>
        <div v-else class="w-8 h-8 bg-gradient-to-br from-indigo-600 to-indigo-700 rounded-lg flex items-center justify-center shadow-md">
          <span class="text-white font-bold text-lg">P</span>
        </div>
      </Transition>
    </div>

    <!-- Collapse toggle button (only on desktop) -->
    <div v-if="!props.isMobile" class="flex justify-end px-2 mt-4">
      <button
        @click="$emit('toggle-collapse')"
        class="p-2 rounded-lg text-gray-400 dark:text-gray-500 hover:text-gray-600 dark:hover:text-gray-400 hover:bg-gray-100 dark:hover:bg-gray-800 focus:outline-none focus:ring-2 focus:ring-inset focus:ring-indigo-500 transition-all duration-200 group"
        :title="props.isCollapsed ? 'Expandir sidebar' : 'Colapsar sidebar'"
      >
        <Transition
          name="rotate"
          mode="out-in"
          enter-active-class="transition-transform duration-200"
          leave-active-class="transition-transform duration-200"
        >
          <PanelLeftClose v-if="!props.isCollapsed" class="h-4 w-4 group-hover:scale-110 transition-transform" />
          <PanelLeftOpen v-else class="h-4 w-4 group-hover:scale-110 transition-transform" />
        </Transition>
      </button>
    </div>

    <!-- Company Selector -->
    <Transition
      name="slide-fade"
      enter-active-class="transition-all duration-300 ease-out"
      leave-active-class="transition-all duration-200 ease-in"
      enter-from-class="opacity-0 transform translate-y-2"
      enter-to-class="opacity-100 transform translate-y-0"
      leave-from-class="opacity-100 transform translate-y-0"
      leave-to-class="opacity-0 transform translate-y-2"
    >
      <div v-if="!props.isCollapsed && authStore.userCompanies.length > 1" class="mt-6 px-4">
        <CompanySelector />
      </div>
    </Transition>

    <!-- Collapsed Company Indicator -->
    <Transition
      name="scale-fade"
      enter-active-class="transition-all duration-300 ease-out"
      leave-active-class="transition-all duration-200 ease-in"
      enter-from-class="opacity-0 scale-0"
      enter-to-class="opacity-100 scale-100"
      leave-from-class="opacity-100 scale-100"
      leave-to-class="opacity-0 scale-0"
    >
      <div v-if="props.isCollapsed && authStore.userCompanies.length > 1" class="mt-6 px-2">
        <div
          class="w-10 h-10 bg-gradient-to-br from-gray-100 to-gray-200 dark:from-gray-700 dark:to-gray-800 rounded-lg flex items-center justify-center mx-auto hover:from-gray-200 hover:to-gray-300 dark:hover:from-gray-600 dark:hover:to-gray-700 transition-all duration-200 cursor-pointer shadow-sm"
          :title="authStore.currentCompany?.company_name || 'Empresa'"
        >
          <Building2 class="h-5 w-5 text-gray-600 dark:text-gray-400" />
        </div>
      </div>
    </Transition>

    <!-- Navigation -->
    <nav class="mt-8 flex-1 px-2 space-y-1">
      <router-link
        v-for="item in filteredNavigation"
        :key="item.name"
        :to="item.href"
        class="group flex items-center rounded-lg transition-all duration-200 relative overflow-hidden"
        :class="[
          props.isCollapsed ? 'px-2 py-3 justify-center' : 'px-3 py-2.5',
          isActiveRoute(item.href)
            ? 'bg-gradient-to-r from-indigo-50 to-indigo-100 dark:from-indigo-900/50 dark:to-indigo-800/50 text-indigo-900 dark:text-indigo-100 shadow-sm border border-indigo-200 dark:border-indigo-700'
            : 'text-gray-600 dark:text-gray-400 hover:bg-gradient-to-r hover:from-gray-50 hover:to-gray-100 dark:hover:from-gray-800 dark:hover:to-gray-700 hover:text-gray-900 dark:hover:text-gray-100 hover:shadow-sm',
        ]"
        @click="$emit('close')"
        :title="props.isCollapsed ? item.name : undefined"
      >
        <!-- Active indicator bar -->
        <div
          v-if="isActiveRoute(item.href)"
          class="absolute left-0 top-0 bottom-0 w-1 bg-gradient-to-b from-indigo-500 to-indigo-600 rounded-r-full"
        ></div>

        <component
          :is="item.icon"
          :class="[
            'flex-shrink-0 transition-all duration-200',
            props.isCollapsed ? 'h-6 w-6' : 'h-5 w-5 mr-3',
            isActiveRoute(item.href)
              ? 'text-indigo-600 dark:text-indigo-400'
              : 'text-gray-400 dark:text-gray-500 group-hover:text-gray-600 dark:group-hover:text-gray-400 group-hover:scale-110',
          ]"
        />

        <Transition
          name="slide-fade"
          enter-active-class="transition-all duration-300 ease-out"
          leave-active-class="transition-all duration-200 ease-in"
          enter-from-class="opacity-0 transform translate-x-2"
          enter-to-class="opacity-100 transform translate-x-0"
          leave-from-class="opacity-100 transform translate-x-0"
          leave-to-class="opacity-0 transform translate-x-2"
        >
          <span
            v-if="!props.isCollapsed"
            class="text-sm font-medium"
          >
            {{ item.name }}
          </span>
        </Transition>

        <!-- Enhanced tooltip for collapsed state -->
        <Transition
          name="tooltip-fade"
          enter-active-class="transition-all duration-200 ease-out"
          leave-active-class="transition-all duration-150 ease-in"
          enter-from-class="opacity-0 scale-95 translate-x-2"
          enter-to-class="opacity-100 scale-100 translate-x-0"
          leave-from-class="opacity-100 scale-100 translate-x-0"
          leave-to-class="opacity-0 scale-95 translate-x-2"
        >
          <div
            v-if="props.isCollapsed"
            class="absolute left-full ml-3 px-3 py-2 bg-gray-900 dark:bg-gray-700 text-white dark:text-gray-200 text-sm rounded-lg opacity-0 group-hover:opacity-100 pointer-events-none z-50 whitespace-nowrap shadow-lg backdrop-blur-sm"
            style="transform: translateY(-50%); top: 50%;"
          >
            {{ item.name }}
            <!-- Tooltip arrow -->
            <div class="absolute right-full top-1/2 transform -translate-y-1/2 border-4 border-transparent border-r-gray-900 dark:border-r-gray-700"></div>
          </div>
        </Transition>
      </router-link>
    </nav>

    <!-- User menu and theme toggle -->
    <div class="flex-shrink-0 border-t border-gray-200 dark:border-gray-700 bg-gradient-to-r from-gray-50 to-white dark:from-gray-800 dark:to-gray-900">
      <!-- Theme Toggle Button -->
      <div class="px-4 pt-4">
        <Transition
          name="slide-fade"
          enter-active-class="transition-all duration-300 ease-out"
          leave-active-class="transition-all duration-200 ease-in"
          enter-from-class="opacity-0 transform translate-x-2"
          enter-to-class="opacity-100 transform translate-x-0"
          leave-from-class="opacity-100 transform translate-x-0"
          leave-to-class="opacity-0 transform translate-x-2"
        >
          <div v-if="!props.isCollapsed" class="mb-3">
            <label class="text-xs font-medium text-gray-600 dark:text-gray-400 mb-2 block">
              Tema
            </label>
            <div class="flex items-center space-x-2 bg-white dark:bg-gray-800 rounded-lg p-1 border border-gray-200 dark:border-gray-600 shadow-sm">
              <button
                v-for="themeOption in themeOptions"
                :key="themeOption.value"
                @click="setTheme(themeOption.value)"
                :class="[
                  'flex items-center justify-center p-2 rounded-md text-xs font-medium transition-all duration-200 flex-1',
                  theme === themeOption.value
                    ? 'bg-indigo-100 dark:bg-indigo-900 text-indigo-600 dark:text-indigo-400 shadow-sm'
                    : 'text-gray-600 dark:text-gray-400 hover:bg-gray-100 dark:hover:bg-gray-700 hover:text-gray-900 dark:hover:text-gray-300'
                ]"
                :title="themeOption.label"
              >
                <component
                  :is="themeOption.icon"
                  class="h-4 w-4"
                />
              </button>
            </div>
          </div>
        </Transition>

        <!-- Collapsed theme toggle -->
        <Transition
          name="scale-fade"
          enter-active-class="transition-all duration-300 ease-out"
          leave-active-class="transition-all duration-200 ease-in"
          enter-from-class="opacity-0 scale-0"
          enter-to-class="opacity-100 scale-100"
          leave-from-class="opacity-100 scale-100"
          leave-to-class="opacity-0 scale-0"
        >
          <div v-if="props.isCollapsed" class="flex justify-center mb-3">
            <button
              @click="toggleTheme"
              class="p-3 rounded-lg text-gray-600 dark:text-gray-400 hover:bg-gray-100 dark:hover:bg-gray-700 hover:text-gray-900 dark:hover:text-gray-300 focus:outline-none focus:ring-2 focus:ring-indigo-500 transition-all duration-200 group relative"
              :title="getCurrentThemeLabel()"
            >
              <component
                :is="getCurrentThemeIcon()"
                class="h-5 w-5 group-hover:scale-110 transition-transform"
              />

              <!-- Tooltip for collapsed state -->
              <div
                class="absolute left-full ml-3 px-3 py-2 bg-gray-900 dark:bg-gray-700 text-white dark:text-gray-200 text-sm rounded-lg opacity-0 group-hover:opacity-100 pointer-events-none z-50 whitespace-nowrap shadow-lg backdrop-blur-sm transition-opacity duration-200"
                style="transform: translateY(-50%); top: 50%;"
              >
                {{ getCurrentThemeLabel() }}
                <!-- Tooltip arrow -->
                <div class="absolute right-full top-1/2 transform -translate-y-1/2 border-4 border-transparent border-r-gray-900 dark:border-r-gray-700"></div>
              </div>
            </button>
          </div>
        </Transition>
      </div>

      <!-- User Menu -->
      <div class="p-4">
        <Menu as="div" class="relative w-full">
          <MenuButton
            class="w-full flex items-center text-sm rounded-lg focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500 hover:bg-white dark:hover:bg-gray-800 hover:shadow-sm transition-all duration-200 p-2"
            :class="props.isCollapsed ? 'justify-center' : ''"
          >
            <div :class="props.isCollapsed ? 'flex items-center' : 'flex items-center w-full'">
              <div class="relative">
                <div class="h-8 w-8 rounded-full bg-gradient-to-br from-indigo-500 to-indigo-600 flex items-center justify-center shadow-md">
                  <span class="text-sm font-medium text-white">
                    {{ userInitials }}
                  </span>
                </div>
                <!-- Online indicator -->
                <div class="absolute -bottom-0.5 -right-0.5 h-3 w-3 bg-green-400 border-2 border-white dark:border-gray-800 rounded-full"></div>
              </div>

              <Transition
                name="slide-fade"
                enter-active-class="transition-all duration-300 ease-out"
                leave-active-class="transition-all duration-200 ease-in"
                enter-from-class="opacity-0 transform translate-x-2"
                enter-to-class="opacity-100 transform translate-x-0"
                leave-from-class="opacity-100 transform translate-x-0"
                leave-to-class="opacity-0 transform translate-x-2"
              >
                <div v-if="!props.isCollapsed" class="ml-3 text-left flex-1 min-w-0">
                  <p class="text-sm font-medium text-gray-700 dark:text-gray-300 truncate">{{ authStore.user?.email }}</p>
                  <p class="text-xs text-gray-500 dark:text-gray-400 truncate">{{ authStore.currentCompany?.company_name }}</p>
                </div>
              </Transition>

              <Transition
                name="rotate-fade"
                enter-active-class="transition-all duration-300 ease-out"
                leave-active-class="transition-all duration-200 ease-in"
              >
                <ChevronUp v-if="!props.isCollapsed" class="ml-2 h-4 w-4 text-gray-400 dark:text-gray-500 group-hover:text-gray-600 dark:group-hover:text-gray-400 transition-colors" />
              </Transition>
            </div>
          </MenuButton>

          <Transition
            enter-active-class="transition ease-out duration-100"
            enter-from-class="transform opacity-0 scale-95"
            enter-to-class="transform opacity-100 scale-100"
            leave-active-class="transition ease-in duration-75"
            leave-from-class="transform opacity-100 scale-100"
            leave-to-class="transform opacity-0 scale-95"
          >
            <MenuItems
              :class="[
                'absolute bg-white dark:bg-gray-800 rounded-lg shadow-lg ring-1 ring-black ring-opacity-5 dark:ring-white dark:ring-opacity-10 focus:outline-none border border-gray-200 dark:border-gray-600 backdrop-blur-sm',
                props.isCollapsed
                  ? 'bottom-full left-full ml-3 mb-2 min-w-48'
                  : 'bottom-full left-0 w-full mb-2'
              ]"
            >
              <MenuItem v-slot="{ active }">
                <button
                  @click="handleLogout"
                  :class="[
                    active ? 'bg-red-50 dark:bg-red-900/20 text-red-700 dark:text-red-400' : 'text-gray-700 dark:text-gray-300',
                    'w-full text-left px-4 py-3 text-sm flex items-center transition-colors duration-150 rounded-lg m-1'
                  ]"
                >
                  <LogOut class="mr-3 h-4 w-4" />
                  Cerrar Sesión
                </button>
              </MenuItem>
            </MenuItems>
          </Transition>
        </Menu>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { Menu, MenuButton, MenuItems, MenuItem } from '@headlessui/vue'
import {
  LayoutDashboard,
  Building2,
  Users,
  Calculator,
  FileText,
  Gift,
  ChevronUp,
  LogOut,
  PanelLeftClose,
  PanelLeftOpen,
  Sun,
  Moon,
  Monitor
} from 'lucide-vue-next'
import { useAuthStore } from '@/stores/auth'
import { useTheme } from '@/composables/useTheme'
import CompanySelector from './CompanySelector.vue'

// Define props
interface Props {
  isCollapsed: boolean
  isMobile: boolean
}

const props = withDefaults(defineProps<Props>(), {
  isCollapsed: false,
  isMobile: false
})

// Define emits
defineEmits<{
  close: []
  'toggle-collapse': []
}>()

const route = useRoute()
const router = useRouter()
const authStore = useAuthStore()
const { theme, setTheme, toggleTheme } = useTheme()

// Theme options
const themeOptions = [
  { value: 'light' as const, icon: Sun, label: 'Modo Claro' },
  { value: 'dark' as const, icon: Moon, label: 'Modo Oscuro' },
  { value: 'system' as const, icon: Monitor, label: 'Sistema' }
]

// Get current theme icon and label
const getCurrentThemeIcon = () => {
  const option = themeOptions.find(opt => opt.value === theme.value)
  return option?.icon || Monitor
}

const getCurrentThemeLabel = () => {
  const option = themeOptions.find(opt => opt.value === theme.value)
  return option?.label || 'Sistema'
}

// Navigation items
const navigation = [
  {
    name: 'Dashboard',
    href: '/dashboard',
    icon: LayoutDashboard,
    permission: null
  },
  {
    name: 'Empresas',
    href: '/companies',
    icon: Building2,
    permission: 'manage_companies'
  },
  {
    name: 'Empleados',
    href: '/employees',
    icon: Users,
    permission: 'manage_employees'
  },
  {
    name: 'Planillas',
    href: '/payroll',
    icon: Calculator,
    permission: 'manage_payroll'
  },
  {
    name: 'Beneficios',
    href: '/benefits',
    icon: Gift,
    permission: 'manage_payroll'
  },
  {
    name: 'Reportes',
    href: '/reports',
    icon: FileText,
    permission: 'view_reports'
  }
]

// Filter navigation based on user permissions
const filteredNavigation = computed(() => {
  return navigation.filter(item => {
    if (!item.permission) return true
    return authStore.hasPermission(item.permission)
  })
})

// Check if route is active
const isActiveRoute = (href: string) => {
  return route.path.startsWith(href)
}

// User initials for avatar
const userInitials = computed(() => {
  const email = authStore.user?.email || ''
  return email.substring(0, 2).toUpperCase()
})

// Handle logout with confirmation
const handleLogout = async () => {
  if (confirm('¿Estás seguro que deseas cerrar sesión?')) {
    const { error } = await authStore.signOut()
    if (!error) {
      router.push('/login')
    }
  }
}
</script>

<style scoped>
/* Custom transition animations */
.fade-enter-active, .fade-leave-active {
  transition: all 0.3s ease;
}
.fade-enter-from, .fade-leave-to {
  opacity: 0;
  transform: scale(0.95);
}

.slide-fade-enter-active {
  transition: all 0.3s ease-out;
}
.slide-fade-leave-active {
  transition: all 0.2s ease-in;
}
.slide-fade-enter-from {
  opacity: 0;
  transform: translateX(8px);
}
.slide-fade-leave-to {
  opacity: 0;
  transform: translateX(8px);
}

.scale-fade-enter-active {
  transition: all 0.3s ease-out;
}
.scale-fade-leave-active {
  transition: all 0.2s ease-in;
}
.scale-fade-enter-from {
  opacity: 0;
  transform: scale(0);
}
.scale-fade-leave-to {
  opacity: 0;
  transform: scale(0);
}

.tooltip-fade-enter-active {
  transition: all 0.2s ease-out;
}
.tooltip-fade-leave-active {
  transition: all 0.15s ease-in;
}
.tooltip-fade-enter-from {
  opacity: 0;
  transform: scale(0.95) translateX(8px);
}
.tooltip-fade-leave-to {
  opacity: 0;
  transform: scale(0.95) translateX(8px);
}

.rotate-enter-active, .rotate-leave-active {
  transition: transform 0.2s ease;
}
.rotate-enter-from {
  transform: rotate(-90deg);
}
.rotate-leave-to {
  transform: rotate(90deg);
}

.rotate-fade-enter-active, .rotate-fade-leave-active {
  transition: all 0.3s ease;
}
.rotate-fade-enter-from, .rotate-fade-leave-to {
  opacity: 0;
  transform: rotate(180deg);
}

/* Enhanced hover effects */
.group:hover .group-hover\:scale-110 {
  transform: scale(1.1);
}

/* Smooth scrollbar for navigation */
nav::-webkit-scrollbar {
  width: 4px;
}
nav::-webkit-scrollbar-track {
  background: transparent;
}
nav::-webkit-scrollbar-thumb {
  background: rgba(156, 163, 175, 0.3);
  border-radius: 2px;
}
nav::-webkit-scrollbar-thumb:hover {
  background: rgba(156, 163, 175, 0.5);
}
</style>
