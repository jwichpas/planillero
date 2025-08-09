<template>
  <div class="min-h-screen bg-gray-50">
    <!-- Header -->
    <div class="bg-white shadow">
      <div class="px-4 sm:px-6 lg:px-8">
        <div class="py-6">
          <div class="flex items-center justify-between">
            <div>
              <h1 class="text-2xl font-bold text-gray-900">Beneficios Sociales</h1>
              <p class="mt-1 text-sm text-gray-500">
                Gestión de CTS, gratificaciones, vacaciones y liquidaciones
              </p>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Content -->
    <div class="px-4 sm:px-6 lg:px-8 py-8">
      <!-- Tabs -->
      <div class="mb-8">
        <nav class="flex space-x-8" aria-label="Tabs">
          <button
            v-for="tab in tabs"
            :key="tab.id"
            @click="activeTab = tab.id"
            :class="[
              activeTab === tab.id
                ? 'border-indigo-500 text-indigo-600'
                : 'border-transparent text-gray-500 hover:text-gray-700 hover:border-gray-300',
              'whitespace-nowrap py-2 px-1 border-b-2 font-medium text-sm'
            ]"
          >
            <component :is="tab.icon" class="h-5 w-5 mr-2 inline" />
            {{ tab.name }}
          </button>
        </nav>
      </div>

      <!-- Tab Content -->
      <div class="space-y-6">
        <!-- CTS Tab -->
        <div v-if="activeTab === 'cts'">
          <CTSCalculator />
        </div>

        <!-- Gratifications Tab -->
        <div v-else-if="activeTab === 'gratifications'">
          <GratificationCalculator />
        </div>

        <!-- Vacations Tab -->
        <div v-else-if="activeTab === 'vacations'">
          <VacationManager />
        </div>

        <!-- Liquidations Tab -->
        <div v-else-if="activeTab === 'liquidations'">
          <LiquidationCalculator />
        </div>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { Calculator, Gift, Plane, FileText } from 'lucide-vue-next'
import CTSCalculator from '@/components/benefits/CTSCalculator.vue'
import GratificationCalculator from '@/components/benefits/GratificationCalculator.vue'
import VacationManager from '@/components/benefits/VacationManager.vue'
import LiquidationCalculator from '@/components/benefits/LiquidationCalculator.vue'

// State
const activeTab = ref('cts')

// Tabs configuration
const tabs = [
  {
    id: 'cts',
    name: 'CTS',
    icon: Calculator
  },
  {
    id: 'gratifications',
    name: 'Gratificaciones',
    icon: Gift
  },
  {
    id: 'vacations',
    name: 'Vacaciones',
    icon: Plane
  },
  {
    id: 'liquidations',
    name: 'Liquidaciones',
    icon: FileText
  }
]
</script>
