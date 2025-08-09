<template>
  <div class="min-h-screen bg-gradient-to-br from-gray-50 via-white to-gray-100 dark:from-gray-900 dark:via-gray-800 dark:to-gray-900">
    <div class="max-h-[90vh] overflow-y-auto px-4 py-6 sm:px-6 lg:px-8">
      <div class="mx-auto max-w-4xl">
        <!-- Header Section -->
        <div class="mb-8 text-center">
          <div class="mx-auto flex h-16 w-16 items-center justify-center rounded-full bg-gradient-to-r from-indigo-500 to-purple-600 shadow-lg">
            <Building2 class="h-8 w-8 text-white" />
          </div>
          <h1 class="mt-4 text-3xl font-bold tracking-tight text-gray-900 dark:text-white sm:text-4xl">
            {{ isEditing ? 'Editar Empresa' : 'Nueva Empresa' }}
          </h1>
          <p class="mt-2 text-lg text-gray-600 dark:text-gray-300">
            {{ isEditing ? 'Actualiza la información de la empresa' : 'Registra una nueva empresa en el sistema' }}
          </p>
        </div>

        <form @submit.prevent="handleSubmit" class="space-y-8">
          <!-- Progress Indicator -->
          <div class="mb-8">
            <div class="flex items-center justify-between text-sm font-medium text-gray-500 dark:text-gray-400">
              <span class="flex items-center">
                <span class="flex h-8 w-8 items-center justify-center rounded-full bg-indigo-600 text-white">1</span>
                <span class="ml-2 hidden sm:block">Información Básica</span>
              </span>
              <span class="flex items-center">
                <span class="flex h-8 w-8 items-center justify-center rounded-full bg-gray-300 dark:bg-gray-600 text-gray-600 dark:text-gray-300">2</span>
                <span class="ml-2 hidden sm:block">Dirección</span>
              </span>
              <span class="flex items-center">
                <span class="flex h-8 w-8 items-center justify-center rounded-full bg-gray-300 dark:bg-gray-600 text-gray-600 dark:text-gray-300">3</span>
                <span class="ml-2 hidden sm:block">Contacto</span>
              </span>
              <span class="flex items-center">
                <span class="flex h-8 w-8 items-center justify-center rounded-full bg-gray-300 dark:bg-gray-600 text-gray-600 dark:text-gray-300">4</span>
                <span class="ml-2 hidden sm:block">Régimen</span>
              </span>
            </div>
            <div class="mt-4 h-2 w-full rounded-full bg-gray-200 dark:bg-gray-700">
              <div class="h-2 w-1/4 rounded-full bg-gradient-to-r from-indigo-500 to-purple-600 transition-all duration-300"></div>
            </div>
          </div>
          <!-- Enhanced Basic Information Section -->
          <div class="rounded-2xl border border-gray-200 dark:border-white/10 bg-white dark:bg-white/5 p-6 backdrop-blur-sm transition-all duration-300 hover:bg-gray-50 dark:hover:bg-white/10 sm:p-8">
            <div class="mb-6 flex items-center space-x-3">
              <div class="flex h-10 w-10 items-center justify-center rounded-lg bg-gradient-to-r from-blue-500 to-indigo-600">
                <Building2 class="h-5 w-5 text-white" />
              </div>
              <div>
                <h2 class="text-xl font-semibold text-gray-900 dark:text-white">Información Básica</h2>
                <p class="text-sm text-gray-600 dark:text-gray-400">Datos principales según registro SUNAT</p>
              </div>
            </div>

            <div class="grid grid-cols-1 gap-6 sm:grid-cols-2 lg:grid-cols-3">
              <!-- RUC -->
              <div class="sm:col-span-2 lg:col-span-1">
                <label for="ruc" class="mb-2 block text-sm font-medium text-gray-900 dark:text-white">
                  RUC <span class="text-red-500 dark:text-red-400">*</span>
                </label>
                <div class="relative">
                  <input
                    id="ruc"
                    v-model="form.ruc"
                    type="text"
                    required
                    maxlength="11"
                    pattern="[0-9]{11}"
                    :disabled="isEditing"
                    class="block w-full rounded-xl border-0 bg-gray-50 dark:bg-white/10 px-4 py-3 text-gray-900 dark:text-white placeholder:text-gray-500 dark:placeholder:text-gray-400 focus:bg-white dark:focus:bg-white/20 focus:ring-2 focus:ring-indigo-500 disabled:opacity-50 sm:text-sm"
                    :class="{'ring-2 ring-red-500 bg-red-50 dark:bg-red-500/10': rucError}"
                    placeholder="20123456789"
                    @blur="validateRUC"
                  />
                  <div v-if="rucError" class="absolute inset-y-0 right-0 flex items-center pr-3">
                    <AlertCircle class="h-5 w-5 text-red-500 dark:text-red-400" />
                  </div>
                </div>
                <p v-if="rucError" class="mt-2 flex items-center text-sm text-red-600 dark:text-red-400">
                  <AlertCircle class="mr-1 h-4 w-4" />
                  {{ rucError }}
                </p>
                <p v-else class="mt-2 text-xs text-gray-500 dark:text-gray-400">
                  Número de RUC de 11 dígitos
                </p>
              </div>

              <!-- Business Name -->
              <div class="sm:col-span-2">
                <label for="business_name" class="mb-2 block text-sm font-medium text-gray-900 dark:text-white">
                  Razón Social <span class="text-red-500 dark:text-red-400">*</span>
                </label>
                <input
                  id="business_name"
                  v-model="form.business_name"
                  type="text"
                  required
                  maxlength="100"
                  class="block w-full rounded-xl border-0 bg-gray-50 dark:bg-white/10 px-4 py-3 text-gray-900 dark:text-white placeholder:text-gray-500 dark:placeholder:text-gray-400 focus:bg-white dark:focus:bg-white/20 focus:ring-2 focus:ring-indigo-500 sm:text-sm"
                  placeholder="EMPRESA EJEMPLO S.A.C."
                />
              </div>

              <!-- Trade Name -->
              <div class="sm:col-span-2 lg:col-span-3">
                <label for="trade_name" class="mb-2 block text-sm font-medium text-gray-900 dark:text-white">
                  Nombre Comercial
                </label>
                <input
                  id="trade_name"
                  v-model="form.trade_name"
                  type="text"
                  maxlength="100"
                  class="block w-full rounded-xl border-0 bg-gray-50 dark:bg-white/10 px-4 py-3 text-gray-900 dark:text-white placeholder:text-gray-500 dark:placeholder:text-gray-400 focus:bg-white dark:focus:bg-white/20 focus:ring-2 focus:ring-indigo-500 sm:text-sm"
                  placeholder="Nombre comercial (opcional)"
                />
                <p class="mt-2 text-xs text-gray-500 dark:text-gray-400">
                  El nombre comercial es opcional y puede ser diferente a la razón social
                </p>
              </div>
            </div>
          </div>

          <!-- Enhanced Address Information Section -->
          <div class="rounded-2xl border border-gray-200 dark:border-white/10 bg-white dark:bg-white/5 p-6 backdrop-blur-sm transition-all duration-300 hover:bg-gray-50 dark:hover:bg-white/10 sm:p-8">
            <div class="mb-6 flex items-center space-x-3">
              <div class="flex h-10 w-10 items-center justify-center rounded-lg bg-gradient-to-r from-green-500 to-emerald-600">
                <MapPin class="h-5 w-5 text-white" />
              </div>
              <div>
                <h2 class="text-xl font-semibold text-gray-900 dark:text-white">Dirección Fiscal</h2>
                <p class="text-sm text-gray-600 dark:text-gray-400">Ubicación registrada de la empresa</p>
              </div>
            </div>

            <div class="grid grid-cols-1 gap-6 sm:grid-cols-2 lg:grid-cols-3">
              <!-- Address -->
              <div class="sm:col-span-2 lg:col-span-3">
                <label for="address" class="mb-2 block text-sm font-medium text-gray-900 dark:text-white">
                  Dirección <span class="text-red-500 dark:text-red-400">*</span>
                </label>
                <input
                  id="address"
                  v-model="form.address"
                  type="text"
                  required
                  maxlength="200"
                  class="block w-full rounded-xl border-0 bg-gray-50 dark:bg-white/10 px-4 py-3 text-gray-900 dark:text-white placeholder:text-gray-500 dark:placeholder:text-gray-400 focus:bg-white dark:focus:bg-white/20 focus:ring-2 focus:ring-indigo-500 sm:text-sm"
                  placeholder="Av. Ejemplo 123, Oficina 456"
                />
              </div>

              <!-- District -->
              <div>
                <label for="district" class="mb-2 block text-sm font-medium text-gray-900 dark:text-white">
                  Distrito <span class="text-red-500 dark:text-red-400">*</span>
                </label>
                <input
                  id="district"
                  v-model="form.district"
                  type="text"
                  required
                  maxlength="50"
                  class="block w-full rounded-xl border-0 bg-gray-50 dark:bg-white/10 px-4 py-3 text-gray-900 dark:text-white placeholder:text-gray-500 dark:placeholder:text-gray-400 focus:bg-white dark:focus:bg-white/20 focus:ring-2 focus:ring-indigo-500 sm:text-sm"
                  placeholder="Miraflores"
                />
              </div>

              <!-- Province -->
              <div>
                <label for="province" class="mb-2 block text-sm font-medium text-gray-900 dark:text-white">
                  Provincia <span class="text-red-500 dark:text-red-400">*</span>
                </label>
                <input
                  id="province"
                  v-model="form.province"
                  type="text"
                  required
                  maxlength="50"
                  class="block w-full rounded-xl border-0 bg-gray-50 dark:bg-white/10 px-4 py-3 text-gray-900 dark:text-white placeholder:text-gray-500 dark:placeholder:text-gray-400 focus:bg-white dark:focus:bg-white/20 focus:ring-2 focus:ring-indigo-500 sm:text-sm"
                  placeholder="Lima"
                />
              </div>

              <!-- Department -->
              <div>
                <label for="department" class="mb-2 block text-sm font-medium text-gray-900 dark:text-white">
                  Departamento <span class="text-red-500 dark:text-red-400">*</span>
                </label>
                <input
                  id="department"
                  v-model="form.department"
                  type="text"
                  required
                  maxlength="50"
                  class="block w-full rounded-xl border-0 bg-gray-50 dark:bg-white/10 px-4 py-3 text-gray-900 dark:text-white placeholder:text-gray-500 dark:placeholder:text-gray-400 focus:bg-white dark:focus:bg-white/20 focus:ring-2 focus:ring-indigo-500 sm:text-sm"
                  placeholder="Lima"
                />
              </div>
            </div>
          </div>

          <!-- Enhanced Contact Information Section -->
          <div class="rounded-2xl border border-gray-200 dark:border-white/10 bg-white dark:bg-white/5 p-6 backdrop-blur-sm transition-all duration-300 hover:bg-gray-50 dark:hover:bg-white/10 sm:p-8">
            <div class="mb-6 flex items-center space-x-3">
              <div class="flex h-10 w-10 items-center justify-center rounded-lg bg-gradient-to-r from-purple-500 to-pink-600">
                <Mail class="h-5 w-5 text-white" />
              </div>
              <div>
                <h2 class="text-xl font-semibold text-gray-900 dark:text-white">Información de Contacto</h2>
                <p class="text-sm text-gray-600 dark:text-gray-400">Datos de contacto y comunicación</p>
              </div>
            </div>

            <div class="grid grid-cols-1 gap-6 sm:grid-cols-2">
              <!-- Phone -->
              <div>
                <label for="phone" class="mb-2 block text-sm font-medium text-gray-900 dark:text-white">
                  Teléfono
                </label>
                <div class="relative">
                  <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                    <span class="text-gray-500 dark:text-gray-400 sm:text-sm">📞</span>
                  </div>
                  <input
                    id="phone"
                    v-model="form.phone"
                    type="tel"
                    maxlength="20"
                    class="block w-full rounded-xl border-0 bg-gray-50 dark:bg-white/10 py-3 pl-10 pr-4 text-gray-900 dark:text-white placeholder:text-gray-500 dark:placeholder:text-gray-400 focus:bg-white dark:focus:bg-white/20 focus:ring-2 focus:ring-indigo-500 sm:text-sm"
                    placeholder="(01) 123-4567"
                  />
                </div>
                <p class="mt-2 text-xs text-gray-500 dark:text-gray-400">
                  Número de teléfono corporativo
                </p>
              </div>

              <!-- Email -->
              <div>
                <label for="email" class="mb-2 block text-sm font-medium text-gray-900 dark:text-white">
                  Email Corporativo
                </label>
                <div class="relative">
                  <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                    <span class="text-gray-500 dark:text-gray-400 sm:text-sm">✉️</span>
                  </div>
                  <input
                    id="email"
                    v-model="form.email"
                    type="email"
                    maxlength="100"
                    class="block w-full rounded-xl border-0 bg-gray-50 dark:bg-white/10 py-3 pl-10 pr-4 text-gray-900 dark:text-white placeholder:text-gray-500 dark:placeholder:text-gray-400 focus:bg-white dark:focus:bg-white/20 focus:ring-2 focus:ring-indigo-500 sm:text-sm"
                    :class="{'ring-2 ring-red-500 bg-red-50 dark:bg-red-500/10': emailError}"
                    placeholder="contacto@empresa.com"
                    @blur="validateEmail"
                  />
                  <div v-if="emailError" class="absolute inset-y-0 right-0 flex items-center pr-3">
                    <AlertCircle class="h-5 w-5 text-red-500 dark:text-red-400" />
                  </div>
                </div>
                <p v-if="emailError" class="mt-2 flex items-center text-sm text-red-600 dark:text-red-400">
                  <AlertCircle class="mr-1 h-4 w-4" />
                  {{ emailError }}
                </p>
                <p v-else class="mt-2 text-xs text-gray-500 dark:text-gray-400">
                  Email corporativo (opcional)
                </p>
              </div>

              <!-- Website -->
              <div class="sm:col-span-2">
                <label for="website" class="mb-2 block text-sm font-medium text-gray-900 dark:text-white">
                  Sitio Web
                </label>
                <div class="relative">
                  <div class="pointer-events-none absolute inset-y-0 left-0 flex items-center pl-3">
                    <span class="text-gray-500 dark:text-gray-400 sm:text-sm">🌐</span>
                  </div>
                  <input
                    id="website"
                    v-model="form.website"
                    type="url"
                    maxlength="200"
                    class="block w-full rounded-xl border-0 bg-gray-50 dark:bg-white/10 py-3 pl-10 pr-4 text-gray-900 dark:text-white placeholder:text-gray-500 dark:placeholder:text-gray-400 focus:bg-white dark:focus:bg-white/20 focus:ring-2 focus:ring-indigo-500 sm:text-sm"
                    placeholder="https://www.empresa.com"
                  />
                </div>
                <p class="mt-2 text-xs text-gray-500 dark:text-gray-400">
                  Página web corporativa (opcional)
                </p>
              </div>
            </div>
          </div>

          <!-- Enhanced Labor Regime Section -->
          <div class="rounded-2xl border border-gray-200 dark:border-white/10 bg-white dark:bg-white/5 p-6 backdrop-blur-sm transition-all duration-300 hover:bg-gray-50 dark:hover:bg-white/10 sm:p-8">
            <div class="mb-6 flex items-center space-x-3">
              <div class="flex h-10 w-10 items-center justify-center rounded-lg bg-gradient-to-r from-orange-500 to-yellow-600">
                <Users class="h-5 w-5 text-white" />
              </div>
              <div>
                <h2 class="text-xl font-semibold text-gray-900 dark:text-white">Régimen Laboral</h2>
                <p class="text-sm text-gray-600 dark:text-gray-400">Configuración del régimen laboral aplicable</p>
              </div>
            </div>

            <div class="space-y-6">
              <!-- Labor Regime -->
              <div>
                <label for="labor_regime_id" class="mb-2 block text-sm font-medium text-gray-900 dark:text-white">
                  Régimen Laboral
                </label>
                <div class="relative">
                  <select
                    id="labor_regime_id"
                    v-model="form.labor_regime_id"
                    class="block w-full appearance-none rounded-xl border-0 bg-gray-50 dark:bg-white/10 px-4 py-3 pr-10 text-gray-900 dark:text-white focus:bg-white dark:focus:bg-white/20 focus:ring-2 focus:ring-indigo-500 sm:text-sm"
                    @change="handleRegimeChange"
                  >
                    <option value="" class="bg-white dark:bg-gray-800 text-gray-900 dark:text-gray-300">Seleccionar régimen laboral...</option>
                    <option
                      v-for="regime in laborRegimes"
                      :key="regime.id"
                      :value="regime.id"
                      class="bg-white dark:bg-gray-800 text-gray-900 dark:text-white"
                    >
                      {{ regime.name }}
                    </option>
                  </select>
                  <div class="pointer-events-none absolute inset-y-0 right-0 flex items-center pr-3">
                    <svg class="h-5 w-5 text-gray-500 dark:text-gray-400" viewBox="0 0 20 20" fill="currentColor">
                      <path fill-rule="evenodd" d="M5.23 7.21a.75.75 0 011.06.02L10 11.168l3.71-3.938a.75.75 0 111.08 1.04l-4.25 4.5a.75.75 0 01-1.08 0l-4.25-4.5a.75.75 0 01.02-1.06z" clip-rule="evenodd" />
                    </svg>
                  </div>
                </div>
                <div v-if="selectedRegime" class="mt-4 rounded-xl border border-indigo-200 dark:border-indigo-500/20 bg-indigo-50 dark:bg-indigo-500/10 p-4">
                  <h4 class="mb-2 font-medium text-indigo-800 dark:text-indigo-300">Descripción del Régimen</h4>
                  <p class="text-sm text-indigo-700 dark:text-gray-300">{{ selectedRegime.description }}</p>
                </div>
              </div>

              <!-- REMYPE Information -->
              <div v-if="selectedRegime?.is_remype" class="rounded-xl border border-blue-200 dark:border-blue-500/20 bg-gradient-to-r from-blue-50 to-indigo-50 dark:from-blue-500/10 dark:to-indigo-500/10 p-6">
                <div class="flex items-start space-x-4">
                  <div class="flex h-12 w-12 flex-shrink-0 items-center justify-center rounded-xl bg-blue-100 dark:bg-blue-500/20">
                    <svg class="h-6 w-6 text-blue-600 dark:text-blue-400" viewBox="0 0 20 20" fill="currentColor">
                      <path fill-rule="evenodd" d="M18 10a8 8 0 11-16 0 8 8 0 0116 0zm-7-4a1 1 0 11-2 0 1 1 0 012 0zM9 9a1 1 0 000 2v3a1 1 0 001 1h1a1 1 0 100-2v-3a1 1 0 00-1-1H9z" clip-rule="evenodd" />
                    </svg>
                  </div>
                  <div class="flex-1">
                    <h4 class="mb-2 text-lg font-semibold text-gray-900 dark:text-white">
                      🏆 Régimen REMYPE Activado
                    </h4>
                    <div class="space-y-3">
                      <div class="flex flex-col space-y-2 sm:flex-row sm:items-center sm:space-y-0">
                        <span class="text-sm font-medium text-gray-700 dark:text-gray-300">Límite de ventas anuales:</span>
                        <span class="inline-flex rounded-full bg-blue-100 dark:bg-blue-500/20 px-3 py-1 text-sm font-semibold text-blue-800 dark:text-blue-300 sm:ml-3">
                          {{ remypeLimitDisplay }}
                        </span>
                      </div>
                      <div class="rounded-lg border border-blue-200 dark:border-blue-500/30 bg-blue-50 dark:bg-blue-500/5 p-3">
                        <p class="text-sm text-gray-700 dark:text-gray-300">
                          <span class="font-semibold text-blue-700 dark:text-blue-300">💡 Importante:</span>
                          Las empresas REMYPE tienen beneficios tributarios especiales, pero deben cumplir con el límite de ventas anuales establecido para mantener estos beneficios.
                        </p>
                      </div>
                    </div>
                  </div>
                </div>
              </div>
            </div>
          </div>

          <!-- Enhanced Form Actions -->
          <div class="sticky bottom-0 rounded-2xl border border-gray-200 dark:border-white/10 bg-white/80 dark:bg-gray-900/80 p-6 backdrop-blur-sm">
            <div class="flex flex-col space-y-4 sm:flex-row sm:items-center sm:justify-between sm:space-y-0">
              <!-- Form Status -->
              <div class="flex items-center space-x-2">
                <div class="flex h-3 w-3 items-center justify-center">
                  <div class="h-2 w-2 rounded-full bg-green-500 animate-pulse"></div>
                </div>
                <span class="text-sm text-gray-600 dark:text-gray-400">
                  {{ isFormValid ? 'Formulario válido' : 'Completar campos requeridos' }}
                </span>
              </div>

              <!-- Action Buttons -->
              <div class="flex w-full flex-col space-y-3 sm:w-auto sm:flex-row sm:space-y-0 sm:space-x-4">
                <button
                  type="button"
                  @click="$emit('cancel')"
                  class="inline-flex justify-center rounded-xl border border-gray-200 dark:border-white/20 bg-white dark:bg-white/10 px-6 py-3 text-sm font-semibold text-gray-900 dark:text-white backdrop-blur-sm transition-all duration-200 hover:bg-gray-50 dark:hover:bg-white/20 focus:ring-2 focus:ring-gray-500 dark:focus:ring-white/50 sm:w-auto"
                >
                  Cancelar
                </button>
                <button
                  type="submit"
                  :disabled="loading || !isFormValid"
                  class="inline-flex w-full items-center justify-center rounded-xl bg-gradient-to-r from-indigo-600 to-purple-600 px-8 py-3 text-sm font-semibold text-white shadow-lg transition-all duration-200 hover:from-indigo-700 hover:to-purple-700 focus:ring-2 focus:ring-indigo-500 disabled:cursor-not-allowed disabled:opacity-50 sm:w-auto"
                >
                  <span v-if="loading" class="flex items-center">
                    <svg class="mr-3 h-5 w-5 animate-spin text-white" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
                      <circle class="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" stroke-width="4"></circle>
                      <path class="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
                    </svg>
                    {{ isEditing ? 'Actualizando...' : 'Creando...' }}
                  </span>
                  <span v-else class="flex items-center">
                    <Building2 class="mr-2 h-5 w-5" />
                    {{ isEditing ? 'Actualizar Empresa' : 'Crear Empresa' }}
                  </span>
                </button>
              </div>
            </div>
          </div>

          <!-- Enhanced Error Message -->
          <div v-if="error" class="rounded-2xl border border-red-200 dark:border-red-500/20 bg-red-50 dark:bg-red-500/10 p-6 backdrop-blur-sm">
            <div class="flex items-start space-x-4">
              <div class="flex-shrink-0">
                <div class="flex h-10 w-10 items-center justify-center rounded-full bg-red-100 dark:bg-red-500/20">
                  <AlertCircle class="h-5 w-5 text-red-600 dark:text-red-400" />
                </div>
              </div>
              <div class="flex-1">
                <h3 class="mb-1 text-lg font-semibold text-red-800 dark:text-red-300">
                  Error al {{ isEditing ? 'actualizar' : 'crear' }} empresa
                </h3>
                <div class="text-sm text-red-700 dark:text-red-400">
                  <p>{{ error }}</p>
                </div>
                <button
                  @click="error = null"
                  class="mt-3 inline-flex items-center rounded-lg bg-red-100 dark:bg-red-500/20 px-3 py-1 text-sm font-medium text-red-800 dark:text-red-300 hover:bg-red-200 dark:hover:bg-red-500/30"
                >
                  Cerrar
                </button>
              </div>
            </div>
          </div>
        </form>
      </div>
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref, computed, onMounted, watch } from 'vue'
import { AlertCircle, Building2, MapPin, Mail, Users } from 'lucide-vue-next'
import { useCompaniesStore } from '@/stores/companies'
import { useSupabase } from '@/composables/useSupabase'
import type { Database } from '@/utils/supabase'

type Company = Database['public']['Tables']['companies']['Row']
type CompanyInsert = Database['public']['Tables']['companies']['Insert']
type LaborRegime = Database['public']['Tables']['labor_regimes']['Row']

interface Props {
  company?: Company | null
  isEditing?: boolean
}

interface Emits {
  (e: 'submit', company: Company): void
  (e: 'cancel'): void
}

const props = withDefaults(defineProps<Props>(), {
  company: null,
  isEditing: false
})

const emit = defineEmits<Emits>()

const companiesStore = useCompaniesStore()
const { supabase } = useSupabase()

// Form state
const form = ref<CompanyInsert>({
  ruc: '',
  business_name: '',
  trade_name: '',
  address: '',
  district: '',
  province: '',
  department: '',
  phone: '',
  email: '',
  website: '',
  labor_regime_id: '',
  is_active: true
})

const loading = ref(false)
const error = ref<string | null>(null)
const rucError = ref<string | null>(null)
const emailError = ref<string | null>(null)
const laborRegimes = ref<LaborRegime[]>([])
const uitValue = ref<number>(0)

// Computed properties
const selectedRegime = computed(() => {
  if (!form.value.labor_regime_id) return null
  return laborRegimes.value.find(r => r.id === form.value.labor_regime_id) || null
})

const remypeLimitDisplay = computed(() => {
  if (!selectedRegime.value?.is_remype || !selectedRegime.value.remype_max_uit || !uitValue.value) {
    return 'N/A'
  }

  const limit = uitValue.value * selectedRegime.value.remype_max_uit
  return new Intl.NumberFormat('es-PE', {
    style: 'currency',
    currency: 'PEN',
    minimumFractionDigits: 0,
    maximumFractionDigits: 0
  }).format(limit)
})

const isFormValid = computed(() => {
  return !!(
    form.value.ruc &&
    form.value.business_name &&
    form.value.address &&
    form.value.district &&
    form.value.province &&
    form.value.department &&
    !rucError.value &&
    !emailError.value
  )
})

// Load initial data
onMounted(async () => {
  await loadLaborRegimes()
  await loadUitValue()

  if (props.company) {
    // Populate form with existing company data
    form.value = {
      ruc: props.company.ruc,
      business_name: props.company.business_name,
      trade_name: props.company.trade_name || '',
      address: props.company.address,
      district: props.company.district,
      province: props.company.province,
      department: props.company.department,
      phone: props.company.phone || '',
      email: props.company.email || '',
      website: props.company.website || '',
      labor_regime_id: props.company.labor_regime_id || '',
      is_active: props.company.is_active
    }
  }
})

// Watch for company prop changes
watch(() => props.company, (newCompany) => {
  if (newCompany) {
    form.value = {
      ruc: newCompany.ruc,
      business_name: newCompany.business_name,
      trade_name: newCompany.trade_name || '',
      address: newCompany.address,
      district: newCompany.district,
      province: newCompany.province,
      department: newCompany.department,
      phone: newCompany.phone || '',
      email: newCompany.email || '',
      website: newCompany.website || '',
      labor_regime_id: newCompany.labor_regime_id || '',
      is_active: newCompany.is_active
    }
  }
}, { immediate: true })

// Load labor regimes
async function loadLaborRegimes() {
  try {
    const { data, error: regimeError } = await supabase
      .from('labor_regimes')
      .select('*')
      .eq('is_active', true)
      .order('name')

    if (regimeError) throw regimeError

    laborRegimes.value = data || []
  } catch (err) {
    console.error('Error loading labor regimes:', err)
  }
}

// Load current UIT value
async function loadUitValue() {
  try {
    const { data, error: uitError } = await supabase
      .from('legal_parameters')
      .select('parameter_value')
      .eq('parameter_key', 'UIT')
      .eq('is_active', true)
      .order('effective_date', { ascending: false })
      .limit(1)
      .single()

    if (uitError) throw uitError

    uitValue.value = data?.parameter_value || 0
  } catch (err) {
    console.error('Error loading UIT value:', err)
    uitValue.value = 5150 // Fallback to 2024 UIT value
  }
}

// Validate RUC
async function validateRUC() {
  rucError.value = null

  if (!form.value.ruc) return

  // Basic format validation
  if (!/^\d{11}$/.test(form.value.ruc)) {
    rucError.value = 'El RUC debe tener exactamente 11 dígitos'
    return
  }

  // Check if RUC already exists (only for new companies)
  if (!props.isEditing) {
    try {
      const isValid = await companiesStore.validateRUC(form.value.ruc)
      if (!isValid) {
        rucError.value = 'Este RUC ya está registrado'
      }
    } catch (err) {
      console.error('Error validating RUC:', err)
    }
  }
}

// Validate Email
function validateEmail() {
  emailError.value = null

  // If email is empty, it's valid (optional field)
  if (!form.value.email || form.value.email.trim() === '') {
    return
  }

  // Email format validation using regex that matches the database constraint
  const emailRegex = /^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$/
  if (!emailRegex.test(form.value.email.trim())) {
    emailError.value = 'Por favor ingrese un email válido'
  }
}

// Handle regime change
function handleRegimeChange() {
  // Clear any previous errors when regime changes
  error.value = null
}

// Handle form submission
async function handleSubmit() {
  if (!isFormValid.value) return

  loading.value = true
  error.value = null

  try {
    let result: Company | null = null

    // Prepare form data, converting empty strings to null for optional fields
    const formData = {
      ...form.value,
      email: form.value.email?.trim() || null,
      phone: form.value.phone?.trim() || null,
      website: form.value.website?.trim() || null,
      economic_activity: form.value.economic_activity?.trim() || null,
    }

    if (props.isEditing && props.company) {
      // Update existing company
      result = await companiesStore.updateCompany(props.company.id, formData)
    } else {
      // Create new company
      result = await companiesStore.createCompany(formData)
    }

    if (result) {
      emit('submit', result)
    } else {
      error.value = companiesStore.error || 'Error desconocido'
    }
  } catch (err) {
    error.value = err instanceof Error ? err.message : 'Error desconocido'
  } finally {
    loading.value = false
  }
}
</script>
