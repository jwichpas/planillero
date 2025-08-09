<template>
    <form @submit.prevent="handleSubmit" class="space-y-8">
        <!-- Personal Information Section -->
        <div class="bg-white dark:bg-gray-800 shadow px-4 py-5 sm:rounded-lg sm:p-6">
            <div class="md:grid md:grid-cols-3 md:gap-6">
                <div class="md:col-span-1">
                    <h3 class="text-lg font-medium leading-6 text-gray-900 dark:text-gray-100">Información Personal</h3>
                    <p class="mt-1 text-sm text-gray-500 dark:text-gray-400">Datos básicos del empleado según T-Registro</p>
                </div>
                <div class="mt-5 md:mt-0 md:col-span-2">
                    <div class="grid grid-cols-6 gap-6">
                        <!-- Document Type -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="document_type_id" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Tipo de Documento *
                            </label>
                            <select id="document_type_id" v-model="form.document_type_id" required
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 bg-white dark:bg-gray-700 text-gray-900 dark:text-gray-100 focus:outline-none focus:ring-indigo-500 dark:focus:ring-indigo-400 focus:border-indigo-500 dark:focus:border-indigo-400"
                                @change="onDocumentTypeChange">
                                <option value="">Seleccionar...</option>
                                <option v-for="docType in documentTypes" :key="docType.id" :value="docType.id">
                                    {{ docType.code }} - {{ docType.description }}
                                </option>
                            </select>
                            <p v-if="errors.document_type_id" class="mt-1 text-sm text-red-600 dark:text-red-400">
                                {{ errors.document_type_id }}
                            </p>
                        </div>

                        <!-- Document Number -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="document_number" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Número de Documento *
                            </label>
                            <input id="document_number" v-model="form.document_number" type="text" required
                                maxlength="15"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 bg-white dark:bg-gray-700 text-gray-900 dark:text-gray-100 focus:outline-none focus:ring-indigo-500 dark:focus:ring-indigo-400 focus:border-indigo-500 dark:focus:border-indigo-400"
                                @blur="validateDocumentNumber" />
                            <p v-if="errors.document_number" class="mt-1 text-sm text-red-600 dark:text-red-400">
                                {{ errors.document_number }}
                            </p>
                        </div>

                        <!-- Country (required for passport and foreign documents) -->
                        <div v-if="requiresCountry" class="col-span-6 sm:col-span-3">
                            <label for="country_id" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                País *
                            </label>
                            <select id="country_id" v-model="form.country_id" :required="requiresCountry"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 bg-white dark:bg-gray-700 text-gray-900 dark:text-gray-100 focus:outline-none focus:ring-indigo-500 dark:focus:ring-indigo-400 focus:border-indigo-500 dark:focus:border-indigo-400">
                                <option value="">Seleccionar...</option>
                                <option v-for="country in countries" :key="country.id" :value="country.id">
                                    {{ country.name }}
                                </option>
                            </select>
                            <p v-if="errors.country_id" class="mt-1 text-sm text-red-600 dark:text-red-400">
                                {{ errors.country_id }}
                            </p>
                        </div>

                        <!-- First Name -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="first_name" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Nombres *
                            </label>
                            <input id="first_name" v-model="form.first_name" type="text" required maxlength="100"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 bg-white dark:bg-gray-700 text-gray-900 dark:text-gray-100 focus:outline-none focus:ring-indigo-500 dark:focus:ring-indigo-400 focus:border-indigo-500 dark:focus:border-indigo-400" />
                            <p v-if="errors.first_name" class="mt-1 text-sm text-red-600 dark:text-red-400">
                                {{ errors.first_name }}
                            </p>
                        </div>

                        <!-- Last Name -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="last_name" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Apellidos *
                            </label>
                            <input id="last_name" v-model="form.last_name" type="text" required maxlength="100"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 bg-white dark:bg-gray-700 text-gray-900 dark:text-gray-100 focus:outline-none focus:ring-indigo-500 dark:focus:ring-indigo-400 focus:border-indigo-500 dark:focus:border-indigo-400" />
                            <p v-if="errors.last_name" class="mt-1 text-sm text-red-600 dark:text-red-400">
                                {{ errors.last_name }}
                            </p>
                        </div>

                        <!-- Email -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="email" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Email
                            </label>
                            <input id="email" v-model="form.email" type="email" maxlength="255"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 bg-white dark:bg-gray-700 text-gray-900 dark:text-gray-100 focus:outline-none focus:ring-indigo-500 dark:focus:ring-indigo-400 focus:border-indigo-500 dark:focus:border-indigo-400" />
                            <p v-if="errors.email" class="mt-1 text-sm text-red-600 dark:text-red-400">
                                {{ errors.email }}
                            </p>
                        </div>

                        <!-- Phone -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="phone" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Teléfono
                            </label>
                            <input id="phone" v-model="form.phone" type="tel" maxlength="20"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 bg-white dark:bg-gray-700 text-gray-900 dark:text-gray-100 focus:outline-none focus:ring-indigo-500 dark:focus:ring-indigo-400 focus:border-indigo-500 dark:focus:border-indigo-400" />
                            <p v-if="errors.phone" class="mt-1 text-sm text-red-600 dark:text-red-400">
                                {{ errors.phone }}
                            </p>
                        </div>

                        <!-- Address -->
                        <div class="col-span-6">
                            <label for="address" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Dirección
                            </label>
                            <textarea id="address" v-model="form.address" rows="2"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 bg-white dark:bg-gray-700 text-gray-900 dark:text-gray-100 focus:outline-none focus:ring-indigo-500 dark:focus:ring-indigo-400 focus:border-indigo-500 dark:focus:border-indigo-400" />
                            <p v-if="errors.address" class="mt-1 text-sm text-red-600 dark:text-red-400">
                                {{ errors.address }}
                            </p>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <!-- Employment Information Section -->
        <div class="bg-white dark:bg-gray-800 shadow px-4 py-5 sm:rounded-lg sm:p-6">
            <div class="md:grid md:grid-cols-3 md:gap-6">
                <div class="md:col-span-1">
                    <h3 class="text-lg font-medium leading-6 text-gray-900 dark:text-gray-100">Información Laboral</h3>
                    <p class="mt-1 text-sm text-gray-500 dark:text-gray-400">Régimen laboral y condiciones de trabajo</p>
                </div>
                <div class="mt-5 md:mt-0 md:col-span-2">
                    <div class="grid grid-cols-6 gap-6">
                        <!-- Labor Regime -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="labor_regime_id" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Régimen Laboral *
                            </label>
                            <select id="labor_regime_id" v-model="form.labor_regime_id" required
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 bg-white dark:bg-gray-700 text-gray-900 dark:text-gray-100 focus:outline-none focus:ring-indigo-500 dark:focus:ring-indigo-400 focus:border-indigo-500 dark:focus:border-indigo-400"
                                @change="onLaborRegimeChange">
                                <option value="">Seleccionar...</option>
                                <option v-for="regime in laborRegimes" :key="regime.id" :value="regime.id">
                                    {{ regime.code }} - {{ regime.abbreviated_name }}
                                </option>
                            </select>
                            <p v-if="errors.labor_regime_id" class="mt-1 text-sm text-red-600 dark:text-red-400">
                                {{ errors.labor_regime_id }}
                            </p>
                        </div>

                        <!-- Education Level -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="education_level" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Nivel Educativo
                            </label>
                            <select id="education_level" v-model="form.education_level"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 bg-white dark:bg-gray-700 text-gray-900 dark:text-gray-100 focus:outline-none focus:ring-indigo-500 dark:focus:ring-indigo-400 focus:border-indigo-500 dark:focus:border-indigo-400">
                                <option value="">Seleccionar...</option>
                                <option value="01">Sin nivel</option>
                                <option value="02">Educación inicial</option>
                                <option value="03">Primaria incompleta</option>
                                <option value="04">Primaria completa</option>
                                <option value="05">Secundaria incompleta</option>
                                <option value="06">Secundaria completa</option>
                                <option value="07">Superior no universitaria incompleta</option>
                                <option value="08">Superior no universitaria completa</option>
                                <option value="09">Superior universitaria incompleta</option>
                                <option value="10">Superior universitaria completa</option>
                                <option value="11">Grado de maestría</option>
                                <option value="12">Grado de doctor</option>
                            </select>
                        </div>

                        <!-- Worker Type -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="worker_type" class="block text-sm font-medium text-gray-700">
                                Tipo de Trabajador *
                            </label>
                            <select id="worker_type" v-model="form.worker_type" required
                                class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500">
                                <option value="01">Empleado</option>
                                <option value="02">Obrero</option>
                                <option value="03">Trabajador de construcción civil</option>
                                <option value="04">Trabajador del hogar</option>
                                <option value="05">Trabajador pesquero</option>
                            </select>
                        </div>

                        <!-- Contract Type -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="contract_type" class="block text-sm font-medium text-gray-700">
                                Tipo de Contrato *
                            </label>
                            <select id="contract_type" v-model="form.contract_type" required
                                class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500">
                                <option value="01">Contrato a plazo indeterminado</option>
                                <option value="02">Contrato a plazo fijo</option>
                                <option value="03">Contrato de obra o servicio</option>
                                <option value="04">Contrato intermitente</option>
                                <option value="05">Contrato de temporada</option>
                            </select>
                        </div>
                    </div>
                </div>
            </div>
        </div>
        <!-- Benefits and Systems Section -->
        <div class="bg-white dark:bg-gray-800 shadow px-4 py-5 sm:rounded-lg sm:p-6">
            <div class="md:grid md:grid-cols-3 md:gap-6">
                <div class="md:col-span-1">
                    <h3 class="text-lg font-medium leading-6 text-gray-900 dark:text-gray-100">Sistemas de Beneficios</h3>
                    <p class="mt-1 text-sm text-gray-500 dark:text-gray-400">Pensiones, salud y beneficios sociales</p>
                </div>
                <div class="mt-5 md:mt-0 md:col-span-2">
                    <div class="grid grid-cols-6 gap-6">
                        <!-- Pension System -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="pension_system_id" class="block text-sm font-medium text-gray-700">
                                Sistema de Pensiones *
                            </label>
                            <select id="pension_system_id" v-model="form.pension_system_id" required
                                class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500">
                                <option value="">Seleccionar...</option>
                                <option v-for="pension in pensionSystems" :key="pension.id" :value="pension.id">
                                    {{ pension.code }} - {{ pension.name }}
                                </option>
                            </select>
                            <p v-if="errors.pension_system_id" class="mt-1 text-sm text-red-600">
                                {{ errors.pension_system_id }}
                            </p>
                        </div>

                        <!-- Health System -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="health_system_id" class="block text-sm font-medium text-gray-700">
                                Sistema de Salud *
                            </label>
                            <select id="health_system_id" v-model="form.health_system_id" required
                                class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500">
                                <option value="">Seleccionar...</option>
                                <option v-for="health in healthSystems" :key="health.id" :value="health.id">
                                    {{ health.code }} - {{ health.name }}
                                </option>
                            </select>
                            <p v-if="errors.health_system_id" class="mt-1 text-sm text-red-600">
                                {{ errors.health_system_id }}
                            </p>
                        </div>

                        <!-- Family Allowance -->
                        <div class="col-span-6">
                            <div class="flex items-start">
                                <div class="flex items-center h-5">
                                    <input id="has_family_allowance" v-model="form.has_family_allowance" type="checkbox"
                                        class="focus:ring-indigo-500 h-4 w-4 text-indigo-600 border-gray-300 rounded" />
                                </div>
                                <div class="ml-3 text-sm">
                                    <label for="has_family_allowance" class="font-medium text-gray-700">
                                        Tiene derecho a asignación familiar
                                    </label>
                                    <p class="text-gray-500">
                                        Marcar si tiene hijos menores de edad o hijos mayores estudiando
                                    </p>
                                </div>
                            </div>
                        </div>

                        <!-- Number of Children (if family allowance) -->
                        <div v-if="form.has_family_allowance" class="col-span-6 sm:col-span-3">
                            <label for="family_allowance_children" class="block text-sm font-medium text-gray-700">
                                Número de Hijos *
                            </label>
                            <input id="family_allowance_children" v-model.number="form.family_allowance_children"
                                type="number" min="1" max="10" :required="form.has_family_allowance"
                                class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500" />
                            <p v-if="errors.family_allowance_children" class="mt-1 text-sm text-red-600">
                                {{ errors.family_allowance_children }}
                            </p>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <!-- Employment Dates and Salary Section -->
        <div class="bg-white dark:bg-gray-800 shadow px-4 py-5 sm:rounded-lg sm:p-6">
            <div class="md:grid md:grid-cols-3 md:gap-6">
                <div class="md:col-span-1">
                    <h3 class="text-lg font-medium leading-6 text-gray-900 dark:text-white">Fechas y Remuneración</h3>
                    <p class="mt-1 text-sm text-gray-500 dark:text-gray-400">Fechas de empleo y información salarial</p>
                </div>
                <div class="mt-5 md:mt-0 md:col-span-2">
                    <div class="grid grid-cols-6 gap-6">
                        <!-- Hire Date -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="hire_date" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Fecha de Ingreso *
                            </label>
                            <input id="hire_date" v-model="form.hire_date" type="date" required
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 dark:bg-gray-700 dark:text-white dark:focus:ring-indigo-400" />
                            <p v-if="errors.hire_date" class="mt-1 text-sm text-red-600 dark:text-red-400">
                                {{ errors.hire_date }}
                            </p>
                        </div>

                        <!-- Termination Date -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="termination_date" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Fecha de Cese
                            </label>
                            <input id="termination_date" v-model="form.termination_date" type="date"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 dark:bg-gray-700 dark:text-white dark:focus:ring-indigo-400" />
                            <p v-if="errors.termination_date" class="mt-1 text-sm text-red-600 dark:text-red-400">
                                {{ errors.termination_date }}
                            </p>
                        </div>

                        <!-- Basic Salary -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="basic_salary" class="block text-sm font-medium text-gray-700">
                                Salario Básico (S/) *
                            </label>
                            <input id="basic_salary" v-model.number="form.basic_salary" type="number" step="0.01"
                                min="0" required
                                class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500"
                                @blur="validateMinimumWage" />
                            <p v-if="errors.basic_salary" class="mt-1 text-sm text-red-600">
                                {{ errors.basic_salary }}
                            </p>
                            <p v-if="minimumWageWarning" class="mt-1 text-sm text-yellow-600 dark:text-yellow-400">
                                {{ minimumWageWarning }}
                            </p>
                        </div>

                        <!-- Initial Basic Salary -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="initial_basic_salary" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Salario Básico Inicial (S/)
                            </label>
                            <input id="initial_basic_salary" v-model.number="form.initial_basic_salary" type="number"
                                step="0.01" min="0"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 dark:bg-gray-700 dark:text-white dark:focus:ring-indigo-400" />
                        </div>

                        <!-- Payroll Periodicity -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="payroll_periodicity" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Periodicidad de Pago
                            </label>
                            <select id="payroll_periodicity" v-model="form.payroll_periodicity"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 dark:bg-gray-700 dark:text-white dark:focus:ring-indigo-400">
                                <option value="1">Mensual</option>
                                <option value="2">Quincenal</option>
                                <option value="3">Semanal</option>
                                <option value="4">Diario</option>
                            </select>
                        </div>

                        <!-- Status -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="status" class="block text-sm font-medium text-gray-700">
                                Estado *
                            </label>
                            <select id="status" v-model="form.status" required
                                class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500">
                                <option value="01">Activo</option>
                                <option value="02">Inactivo</option>
                                <option value="03">Suspendido</option>
                                <option value="04">Cesado</option>
                            </select>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <!-- Work Conditions Section -->
        <div class="bg-white shadow px-4 py-5 sm:rounded-lg sm:p-6">
            <div class="md:grid md:grid-cols-3 md:gap-6">
                <div class="md:col-span-1">
                    <h3 class="text-lg font-medium leading-6 text-gray-900 dark:text-white">Condiciones de Trabajo</h3>
                    <p class="mt-1 text-sm text-gray-500 dark:text-gray-400">Jornada laboral y condiciones especiales</p>
                </div>
                <div class="mt-5 md:mt-0 md:col-span-2">
                    <div class="grid grid-cols-6 gap-6">
                        <!-- Weekly Hours -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="weekly_hours" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Horas Semanales *
                            </label>
                            <input id="weekly_hours" v-model.number="form.weekly_hours" type="number" min="1" max="48"
                                required
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 dark:bg-gray-700 dark:text-white dark:focus:ring-indigo-400" />
                            <p v-if="errors.weekly_hours" class="mt-1 text-sm text-red-600 dark:text-red-400">
                                {{ errors.weekly_hours }}
                            </p>
                            <p class="mt-1 text-xs text-gray-500 dark:text-gray-400">Máximo 48 horas semanales</p>
                        </div>

                        <!-- Workday Type -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="workday_type" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Tipo de Jornada
                            </label>
                            <select id="workday_type" v-model="form.workday_type"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 dark:bg-gray-700 dark:text-white dark:focus:ring-indigo-400">
                                <option value="01">Jornada ordinaria</option>
                                <option value="02">Jornada reducida</option>
                                <option value="03">Jornada atípica</option>
                                <option value="04">Jornada acumulativa</option>
                            </select>
                        </div>

                        <!-- Work Zone -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="work_zone" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Zona de Trabajo
                            </label>
                            <select id="work_zone" v-model="form.work_zone"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 dark:bg-gray-700 dark:text-white dark:focus:ring-indigo-400">
                                <option value="01">Zona urbana</option>
                                <option value="02">Zona rural</option>
                                <option value="03">Zona de frontera</option>
                                <option value="04">Zona de selva</option>
                            </select>
                        </div>

                        <!-- Link Type -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="link_type" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Tipo de Vínculo
                            </label>
                            <select id="link_type" v-model="form.link_type"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 dark:bg-gray-700 dark:text-white dark:focus:ring-indigo-400">
                                <option value="01">Trabajador directo</option>
                                <option value="02">Trabajador intermediación laboral</option>
                                <option value="03">Trabajador tercerización</option>
                                <option value="04">Trabajador régimen especial</option>
                            </select>
                        </div>

                        <!-- Training Modality -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="training_modality" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Modalidad de Capacitación
                            </label>
                            <select id="training_modality" v-model="form.training_modality"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 dark:bg-gray-700 dark:text-white dark:focus:ring-indigo-400"
                                @change="onTrainingModalityChange">
                                <option value="00">No aplica</option>
                                <option value="01">Convenio de formación laboral juvenil</option>
                                <option value="02">Convenio de prácticas pre-profesionales</option>
                                <option value="03">Convenio de prácticas profesionales</option>
                                <option value="04">Otros convenios de capacitación</option>
                            </select>
                        </div>

                        <!-- Agreement Employer RUC (conditional) -->
                        <div v-if="requiresAgreementRuc" class="col-span-6">
                            <label for="agreement_employer_ruc" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                RUC del Empleador del Convenio *
                            </label>
                            <input id="agreement_employer_ruc" v-model="form.agreement_employer_ruc" type="text"
                                maxlength="11" :required="requiresAgreementRuc"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 bg-white dark:bg-gray-700 text-gray-900 dark:text-gray-100 focus:outline-none focus:ring-indigo-500 dark:focus:ring-indigo-400 focus:border-indigo-500 dark:focus:border-indigo-400"
                                placeholder="11 dígitos del RUC" />
                            <p v-if="errors.agreement_employer_ruc" class="mt-1 text-sm text-red-600 dark:text-red-400">
                                {{ errors.agreement_employer_ruc }}
                            </p>
                            <p class="mt-1 text-xs text-gray-500 dark:text-gray-400">
                                RUC de la empresa que participa en el convenio de capacitación
                            </p>
                        </div>

                        <!-- Checkboxes for special conditions -->
                        <div class="col-span-6">
                            <div class="space-y-4">
                                <div class="flex items-start">
                                    <div class="flex items-center h-5">
                                        <input id="is_night_shift" v-model="form.is_night_shift" type="checkbox"
                                            class="focus:ring-indigo-500 h-4 w-4 text-indigo-600 border-gray-300 rounded" />
                                    </div>
                                    <div class="ml-3 text-sm">
                                        <label for="is_night_shift" class="font-medium text-gray-700">
                                            Trabajo nocturno
                                        </label>
                                    </div>
                                </div>

                                <div class="flex items-start">
                                    <div class="flex items-center h-5">
                                        <input id="is_unionized" v-model="form.is_unionized" type="checkbox"
                                            class="focus:ring-indigo-500 h-4 w-4 text-indigo-600 border-gray-300 rounded" />
                                    </div>
                                    <div class="ml-3 text-sm">
                                        <label for="is_unionized" class="font-medium text-gray-700">
                                            Sindicalizado
                                        </label>
                                    </div>
                                </div>

                                <div class="flex items-start">
                                    <div class="flex items-center h-5">
                                        <input id="has_transport_subsidy" v-model="form.has_transport_subsidy"
                                            type="checkbox"
                                            class="focus:ring-indigo-500 h-4 w-4 text-indigo-600 border-gray-300 rounded" />
                                    </div>
                                    <div class="ml-3 text-sm">
                                        <label for="has_transport_subsidy" class="font-medium text-gray-700">
                                            Subsidio de transporte
                                        </label>
                                    </div>
                                </div>

                                <div class="flex items-start">
                                    <div class="flex items-center h-5">
                                        <input id="is_fifth_category_exempt" v-model="form.is_fifth_category_exempt"
                                            type="checkbox"
                                            class="focus:ring-indigo-500 h-4 w-4 text-indigo-600 border-gray-300 rounded" />
                                    </div>
                                    <div class="ml-3 text-sm">
                                        <label for="is_fifth_category_exempt" class="font-medium text-gray-700">
                                            Exonerado de quinta categoría
                                        </label>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <!-- Payment Information Section -->
        <div class="bg-white dark:bg-gray-800 shadow px-4 py-5 sm:rounded-lg sm:p-6">
            <div class="md:grid md:grid-cols-3 md:gap-6">
                <div class="md:col-span-1">
                    <h3 class="text-lg font-medium leading-6 text-gray-900 dark:text-white">Información de Pago</h3>
                    <p class="mt-1 text-sm text-gray-500 dark:text-gray-400">Forma de pago y datos bancarios</p>
                </div>
                <div class="mt-5 md:mt-0 md:col-span-2">
                    <div class="grid grid-cols-6 gap-6">
                        <!-- Payment Type -->
                        <div class="col-span-6 sm:col-span-3">
                            <label for="payment_type" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Tipo de Pago *
                            </label>
                            <select id="payment_type" v-model="form.payment_type" required
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 dark:bg-gray-700 dark:text-white dark:focus:ring-indigo-400"
                                @change="onPaymentTypeChange">
                                <option value="1">Efectivo</option>
                                <option value="2">Depósito en cuenta</option>
                                <option value="3">Cheque</option>
                            </select>
                        </div>

                        <!-- Bank Account CCI (required if payment by deposit) -->
                        <div v-if="requiresBankAccount" class="col-span-6">
                            <label for="bank_account_cci" class="block text-sm font-medium text-gray-700 dark:text-gray-300">
                                Cuenta Interbancaria (CCI) *
                            </label>
                            <input id="bank_account_cci" v-model="form.bank_account_cci" type="text" maxlength="20"
                                :required="requiresBankAccount"
                                class="mt-1 block w-full border border-gray-300 dark:border-gray-600 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500 dark:bg-gray-700 dark:text-white dark:focus:ring-indigo-400"
                                placeholder="20 dígitos de la CCI" />
                            <p v-if="errors.bank_account_cci" class="mt-1 text-sm text-red-600">
                                {{ errors.bank_account_cci }}
                            </p>
                        </div>

                        <!-- Financial Entity (if bank account) -->
                        <div v-if="requiresBankAccount" class="col-span-6 sm:col-span-3">
                            <label for="financial_entity_id" class="block text-sm font-medium text-gray-700">
                                Entidad Financiera *
                            </label>
                            <select id="financial_entity_id" v-model="form.financial_entity_id"
                                :required="requiresBankAccount"
                                class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500">
                                <option value="">Seleccionar...</option>
                                <option v-for="entity in financialEntities" :key="entity.id" :value="entity.id">
                                    {{ entity.code }} - {{ entity.name }}
                                </option>
                            </select>
                            <p v-if="errors.financial_entity_id" class="mt-1 text-sm text-red-600">
                                {{ errors.financial_entity_id }}
                            </p>
                        </div>

                        <!-- Account Type (if bank account) -->
                        <div v-if="requiresBankAccount" class="col-span-6 sm:col-span-3">
                            <label for="account_type_id" class="block text-sm font-medium text-gray-700">
                                Tipo de Cuenta *
                            </label>
                            <select id="account_type_id" v-model="form.account_type_id" :required="requiresBankAccount"
                                class="mt-1 block w-full border border-gray-300 rounded-md shadow-sm py-2 px-3 focus:outline-none focus:ring-indigo-500 focus:border-indigo-500">
                                <option value="">Seleccionar...</option>
                                <option v-for="accountType in accountTypes" :key="accountType.id"
                                    :value="accountType.id">
                                    {{ accountType.code }} - {{ accountType.name }}
                                </option>
                            </select>
                            <p v-if="errors.account_type_id" class="mt-1 text-sm text-red-600">
                                {{ errors.account_type_id }}
                            </p>
                        </div>
                    </div>
                </div>
            </div>
        </div>

        <!-- Submit Buttons -->
        <div class="flex justify-end space-x-3">
            <button type="button" @click="$emit('cancel')"
                class="bg-white dark:bg-gray-700 py-2 px-4 border border-gray-300 dark:border-gray-600 rounded-md shadow-sm text-sm font-medium text-gray-700 dark:text-gray-300 hover:bg-gray-50 dark:hover:bg-gray-600 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500 dark:focus:ring-indigo-400">
                Cancelar
            </button>
            <button type="submit" :disabled="loading"
                class="inline-flex justify-center py-2 px-4 border border-transparent shadow-sm text-sm font-medium rounded-md text-white bg-indigo-600 dark:bg-indigo-500 hover:bg-indigo-700 dark:hover:bg-indigo-600 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500 dark:focus:ring-indigo-400 disabled:opacity-50">
                {{ loading ? 'Guardando...' : (employee ? 'Actualizar' : 'Crear') }}
            </button>
        </div>
    </form>
</template>
<script setup lang="ts">
import { ref, reactive, computed, onMounted, watch } from 'vue'
import { useEmployeesStore } from '@/stores/employees'
import type { Database } from '@/utils/supabase'

type Employee = Database['public']['Tables']['employees']['Row']
type EmployeeInsert = Database['public']['Tables']['employees']['Insert']

interface Props {
    employee?: Employee | null
}

interface Emits {
    (e: 'submit', data: EmployeeInsert): void
    (e: 'cancel'): void
}

const props = defineProps<Props>()
const emit = defineEmits<Emits>()

const employeesStore = useEmployeesStore()

// Form state
const loading = ref(false)
const errors = ref<Record<string, string>>({})
const minimumWageWarning = ref('')

// Form data
const form = reactive<EmployeeInsert>({
    company_id: '',
    document_type_id: '',
    document_number: '',
    country_id: null,
    first_name: '',
    last_name: '',
    email: null,
    phone: null,
    address: null,
    labor_regime_id: '',
    education_level: null,
    worker_type: '01',
    contract_type: '01',
    pension_system_id: '',
    health_system_id: '',
    hire_date: '',
    termination_date: null,
    basic_salary: 0,
    payroll_periodicity: '1',
    initial_basic_salary: null,
    is_night_shift: false,
    is_unionized: false,
    workday_type: '01',
    weekly_hours: 48,
    work_zone: '01',
    has_transport_subsidy: false,
    payment_type: '2',
    bank_account_cci: null,
    financial_entity_id: null,
    account_type_id: null,
    status: '01',
    is_fifth_category_exempt: false,
    link_type: '01',
    training_modality: '00',
    agreement_employer_ruc: null,
    has_family_allowance: false,
    family_allowance_children: 0,
    is_active: true
})

// Computed properties
const documentTypes = computed(() => employeesStore.documentTypes)
const laborRegimes = computed(() => employeesStore.laborRegimes)
const pensionSystems = computed(() => employeesStore.pensionSystems)
const healthSystems = computed(() => employeesStore.healthSystems)
const countries = computed(() => employeesStore.countries)
const financialEntities = computed(() => employeesStore.financialEntities)
const accountTypes = computed(() => employeesStore.accountTypes)

// Check if country is required based on document type
const requiresCountry = computed(() => {
    const docType = documentTypes.value.find(dt => dt.id === form.document_type_id)
    return docType?.code === '07' || docType?.code === '24' // Passport or Foreign document
})

// Check if bank account is required based on payment type
const requiresBankAccount = computed(() => {
    return form.payment_type === '2' // Deposit payment
})

// Check if agreement RUC is required based on training modality
const requiresAgreementRuc = computed(() => {
    return form.training_modality !== '00' && form.training_modality !== null
})

// Get selected labor regime
const selectedLaborRegime = computed(() => {
    return laborRegimes.value.find(lr => lr.id === form.labor_regime_id)
})

// Initialize form
onMounted(async () => {
    // Load catalogs if not already loaded
    if (!employeesStore.catalogsLoaded) {
        await employeesStore.loadCatalogs()
    }

    // If editing, populate form with employee data
    if (props.employee) {
        Object.assign(form, {
            ...props.employee,
            hire_date: props.employee.hire_date || '',
            termination_date: props.employee.termination_date || null,
            basic_salary: props.employee.basic_salary || 0,
            weekly_hours: props.employee.weekly_hours || 48,
            family_allowance_children: props.employee.family_allowance_children || 0
        })
    }
})

// Watchers
watch(() => form.has_family_allowance, (hasAllowance) => {
    if (!hasAllowance) {
        form.family_allowance_children = 0
    } else if (form.family_allowance_children === 0) {
        form.family_allowance_children = 1
    }
})

// Validation functions
function validateDocumentNumber() {
    if (!form.document_number || !form.document_type_id) return

    // Basic format validation
    const docType = documentTypes.value.find(dt => dt.id === form.document_type_id)
    if (docType?.code === '01') { // DNI
        if (!/^\d{8}$/.test(form.document_number)) {
            errors.value.document_number = 'DNI debe tener 8 dígitos'
            return
        }
    }

    // Check for duplicates
    employeesStore.validateDocumentNumber(
        form.document_type_id,
        form.document_number,
        props.employee?.id
    ).then(isValid => {
        if (!isValid) {
            errors.value.document_number = 'Ya existe un empleado con este documento'
        } else {
            delete errors.value.document_number
        }
    })
}

function validateMinimumWage() {
    if (!form.basic_salary || !selectedLaborRegime.value) return

    // Get minimum wage (this would come from legal parameters)
    const minimumWage = 1130 // Current RMV in Peru
    const regimeMultiplier = selectedLaborRegime.value.minimum_wage_multiplier || 1.0
    const requiredMinimum = minimumWage * regimeMultiplier

    if (form.basic_salary < requiredMinimum) {
        minimumWageWarning.value = `El salario mínimo para este régimen es S/ ${requiredMinimum.toFixed(2)}`
    } else {
        minimumWageWarning.value = ''
    }
}

// Event handlers
function onDocumentTypeChange() {
    // Clear country if not required
    if (!requiresCountry.value) {
        form.country_id = null
    }
    // Clear document number validation
    delete errors.value.document_number
}

function onLaborRegimeChange() {
    validateMinimumWage()

    // Check if regime change is allowed for existing employee
    if (props.employee && form.labor_regime_id !== props.employee.labor_regime_id) {
        const newRegime = laborRegimes.value.find(lr => lr.id === form.labor_regime_id)
        if (newRegime) {
            employeesStore.canChangeLaborRegime(props.employee.id, newRegime.code).then(canChange => {
                if (!canChange) {
                    errors.value.labor_regime_id = 'No se puede cambiar a este régimen laboral'
                    // Revert to original regime
                    form.labor_regime_id = props.employee!.labor_regime_id
                } else {
                    delete errors.value.labor_regime_id
                }
            })
        }
    }
}

function onPaymentTypeChange() {
    // Clear bank account fields if not required
    if (!requiresBankAccount.value) {
        form.bank_account_cci = null
        form.financial_entity_id = null
        form.account_type_id = null
    }
}

function onTrainingModalityChange() {
    // Clear agreement RUC if not required
    if (!requiresAgreementRuc.value) {
        form.agreement_employer_ruc = null
    }
}

// Form validation
function validateForm(): boolean {
    errors.value = {}

    // Required fields validation
    if (!form.document_type_id) {
        errors.value.document_type_id = 'Tipo de documento es requerido'
    }

    if (!form.document_number) {
        errors.value.document_number = 'Número de documento es requerido'
    }

    if (requiresCountry.value && !form.country_id) {
        errors.value.country_id = 'País es requerido para este tipo de documento'
    }

    if (!form.first_name) {
        errors.value.first_name = 'Nombres son requeridos'
    }

    if (!form.last_name) {
        errors.value.last_name = 'Apellidos son requeridos'
    }

    if (!form.labor_regime_id) {
        errors.value.labor_regime_id = 'Régimen laboral es requerido'
    }

    if (!form.pension_system_id) {
        errors.value.pension_system_id = 'Sistema de pensiones es requerido'
    }

    if (!form.health_system_id) {
        errors.value.health_system_id = 'Sistema de salud es requerido'
    }

    if (!form.hire_date) {
        errors.value.hire_date = 'Fecha de ingreso es requerida'
    }

    if (!form.basic_salary || form.basic_salary <= 0) {
        errors.value.basic_salary = 'Salario básico debe ser mayor a cero'
    }

    if (!form.weekly_hours || form.weekly_hours < 1 || form.weekly_hours > 48) {
        errors.value.weekly_hours = 'Horas semanales debe estar entre 1 y 48'
    }

    if (form.has_family_allowance && (!form.family_allowance_children || form.family_allowance_children < 1)) {
        errors.value.family_allowance_children = 'Número de hijos es requerido si tiene asignación familiar'
    }

    // Bank account validation
    if (requiresBankAccount.value) {
        if (!form.bank_account_cci) {
            errors.value.bank_account_cci = 'CCI es requerida para pago por depósito'
        } else if (!/^\d{20}$/.test(form.bank_account_cci)) {
            errors.value.bank_account_cci = 'CCI debe tener 20 dígitos'
        }

        if (!form.financial_entity_id) {
            errors.value.financial_entity_id = 'Entidad financiera es requerida'
        }

        if (!form.account_type_id) {
            errors.value.account_type_id = 'Tipo de cuenta es requerido'
        }
    }

    // Agreement RUC validation
    if (requiresAgreementRuc.value) {
        if (!form.agreement_employer_ruc) {
            errors.value.agreement_employer_ruc = 'RUC del empleador del convenio es requerido'
        } else if (!/^\d{11}$/.test(form.agreement_employer_ruc)) {
            errors.value.agreement_employer_ruc = 'RUC debe tener 11 dígitos'
        }
    }

    // Date validation
    if (form.hire_date && form.termination_date) {
        if (new Date(form.termination_date) <= new Date(form.hire_date)) {
            errors.value.termination_date = 'Fecha de cese debe ser posterior a fecha de ingreso'
        }
    }

    return Object.keys(errors.value).length === 0
}

// Form submission
async function handleSubmit() {
    if (!validateForm()) {
        return
    }

    loading.value = true

    try {
        // Prepare form data
        const submitData: EmployeeInsert = {
            ...form,
            // Ensure null values for optional fields
            country_id: form.country_id || null,
            email: form.email || null,
            phone: form.phone || null,
            address: form.address || null,
            education_level: form.education_level || null,
            termination_date: form.termination_date || null,
            initial_basic_salary: form.initial_basic_salary || null,
            bank_account_cci: form.bank_account_cci || null,
            financial_entity_id: form.financial_entity_id || null,
            account_type_id: form.account_type_id || null,
            agreement_employer_ruc: form.agreement_employer_ruc || null
        }

        emit('submit', submitData)
    } catch (error) {
        console.error('Error submitting form:', error)
    } finally {
        loading.value = false
    }
}
</script>
