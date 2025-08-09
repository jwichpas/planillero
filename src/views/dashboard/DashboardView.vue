<template>
  <div class="p-6">
    <div class="mb-6">
      <h1 class="text-2xl font-bold text-gray-900">Dashboard</h1>
      <p class="text-gray-600">Bienvenido al sistema de planillas</p>
    </div>

    <div v-if="currentCompany" class="mb-6 bg-white rounded-lg shadow p-6">
      <h2 class="text-lg font-semibold text-gray-900 mb-2">Empresa Actual</h2>
      <p class="text-gray-700">{{ currentCompany.company_name }}</p>
      <p class="text-sm text-gray-500">Rol: {{ currentCompany.role }}</p>
    </div>

    <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
      <div class="bg-white rounded-lg shadow p-6">
        <h3 class="text-lg font-semibold text-gray-900 mb-2">Empleados</h3>
        <p class="text-3xl font-bold text-indigo-600">-</p>
        <p class="text-sm text-gray-500">Total empleados activos</p>
      </div>

      <div class="bg-white rounded-lg shadow p-6">
        <h3 class="text-lg font-semibold text-gray-900 mb-2">Planillas</h3>
        <p class="text-3xl font-bold text-green-600">-</p>
        <p class="text-sm text-gray-500">Planillas del mes</p>
      </div>

      <div class="bg-white rounded-lg shadow p-6">
        <h3 class="text-lg font-semibold text-gray-900 mb-2">Beneficios</h3>
        <p class="text-3xl font-bold text-yellow-600">-</p>
        <p class="text-sm text-gray-500">Beneficios pendientes</p>
      </div>

      <div class="bg-white rounded-lg shadow p-6">
        <h3 class="text-lg font-semibold text-gray-900 mb-2">Reportes</h3>
        <p class="text-3xl font-bold text-purple-600">-</p>
        <p class="text-sm text-gray-500">Reportes generados</p>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { useAuth } from '@/composables/useAuth'

const { currentCompany } = useAuth()
</script>
