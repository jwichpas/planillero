<template>
  <div class="flex h-screen bg-gray-100 dark:bg-gray-900">
    <!-- Mobile sidebar overlay -->
    <div
      v-if="sidebarOpen"
      class="fixed inset-0 z-40 md:hidden"
      @click="sidebarOpen = false"
    >
      <div class="absolute inset-0 bg-gray-600 dark:bg-gray-800 opacity-75"></div>
    </div>

    <!-- Mobile sidebar -->
    <div
      :class="[
        'fixed inset-y-0 left-0 z-50 w-64 bg-white dark:bg-gray-900 border-r border-gray-200 dark:border-gray-700 transform transition-transform duration-300 ease-in-out md:hidden',
        sidebarOpen ? 'translate-x-0' : '-translate-x-full'
      ]"
    >
      <SidebarContent
        @close="sidebarOpen = false"
        :is-collapsed="false"
        :is-mobile="true"
      />
    </div>

    <!-- Desktop sidebar -->
    <div
      :class="[
        'hidden md:flex md:flex-col transition-all duration-300 ease-in-out',
        isCollapsed ? 'md:w-16' : 'md:w-64'
      ]"
    >
      <SidebarContent
        :is-collapsed="isCollapsed"
        :is-mobile="false"
        @toggle-collapse="toggleCollapse"
      />
    </div>

    <!-- Main content area -->
    <div class="flex flex-col flex-1 overflow-hidden">
      <!-- Mobile header -->
      <div class="md:hidden">
        <div class="flex items-center justify-between px-4 py-3 bg-white dark:bg-gray-900 border-b border-gray-200 dark:border-gray-700">
          <button
            @click="sidebarOpen = true"
            class="p-2 rounded-md text-gray-400 dark:text-gray-500 hover:text-gray-500 dark:hover:text-gray-400 hover:bg-gray-100 dark:hover:bg-gray-800 focus:outline-none focus:ring-2 focus:ring-inset focus:ring-indigo-500"
          >
            <Menu class="h-6 w-6" />
          </button>
          <h1 class="text-lg font-semibold text-gray-900 dark:text-white">Planillero</h1>
          <div class="w-10"></div> <!-- Spacer for centering -->
        </div>
      </div>

      <main class="flex-1 relative overflow-y-auto focus:outline-none">
        <slot />
      </main>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, onMounted } from 'vue'
import { Menu } from 'lucide-vue-next'
import SidebarContent from './SidebarContent.vue'

const sidebarOpen = ref(false)
const isCollapsed = ref(false)

// Load collapsed state from localStorage
onMounted(() => {
  const savedState = localStorage.getItem('sidebar-collapsed')
  if (savedState !== null) {
    isCollapsed.value = JSON.parse(savedState)
  }
})

// Toggle collapse and save to localStorage
const toggleCollapse = () => {
  isCollapsed.value = !isCollapsed.value
  localStorage.setItem('sidebar-collapsed', JSON.stringify(isCollapsed.value))
}
</script>
