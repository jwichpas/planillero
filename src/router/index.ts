import { createRouter, createWebHistory } from 'vue-router'
import { useAuthStore } from '@/stores/auth'

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [
    {
      path: '/login',
      name: 'login',
      component: () => import('../views/auth/LoginView.vue'),
      meta: { requiresGuest: true },
    },
    {
      path: '/',
      redirect: '/dashboard',
    },
    // Authenticated routes with layout
    {
      path: '/',
      component: () => import('../components/layout/AppLayout.vue'),
      meta: { requiresAuth: true },
      children: [
        {
          path: 'dashboard',
          name: 'dashboard',
          component: () => import('../views/dashboard/DashboardView.vue'),
        },
        {
          path: 'companies',
          name: 'companies',
          component: () => import('../views/companies/CompaniesView.vue'),
          meta: { permission: 'manage_companies' },
        },
        {
          path: 'employees',
          name: 'employees',
          component: () => import('../views/employees/EmployeesView.vue'),
          meta: { permission: 'manage_employees' },
        },
        {
          path: 'employees/:id',
          name: 'employee-detail',
          component: () => import('../views/employees/EmployeeDetailView.vue'),
          meta: { permission: 'manage_employees' },
        },
        {
          path: 'payroll',
          name: 'payroll',
          component: () => import('../views/payroll/PayrollView.vue'),
          meta: { permission: 'manage_payroll' },
        },
        {
          path: 'reports',
          name: 'reports',
          component: () => import('../views/reports/ReportsView.vue'),
          meta: { permission: 'view_reports' },
        },
        {
          path: 'benefits',
          name: 'benefits',
          component: () => import('../views/benefits/BenefitsView.vue'),
          meta: { permission: 'manage_payroll' },
        },
        {
          path: 'payroll-test',
          name: 'payroll-test',
          component: () => import('../views/PayrollTestView.vue'),
          meta: { permission: 'manage_payroll' },
        },
        {
          path: 'payroll-diagnostic',
          name: 'payroll-diagnostic',
          component: () => import('../views/PayrollDiagnosticView.vue'),
          meta: { permission: 'manage_payroll' },
        },
      ],
    },
    // Catch all route - redirect to dashboard or login
    {
      path: '/:pathMatch(.*)*',
      redirect: () => '/login',
    },
  ],
})

// Global navigation guards
router.beforeEach(async (to, _from, next) => {
  const authStore = useAuthStore()

  // Initialize auth store if not already initialized
  if (!authStore.initialized) {
    await authStore.initialize()
  }

  const requiresAuth = to.matched.some((record) => record.meta.requiresAuth)
  const requiresGuest = to.matched.some((record) => record.meta.requiresGuest)
  const requiredPermission = to.meta.permission as string

  // Check if route requires authentication
  if (requiresAuth && !authStore.isAuthenticated) {
    next('/login')
    return
  }

  // Check if route requires guest (not authenticated)
  if (requiresGuest && authStore.isAuthenticated) {
    next('/dashboard')
    return
  }

  // Check if user has active companies
  if (requiresAuth && authStore.isAuthenticated && !authStore.hasActiveCompanies) {
    // User is authenticated but has no active companies
    console.warn('User has no active companies')
    // For now, redirect to login to handle this case
    next('/login')
    return
  }

  // Check permissions
  if (requiresAuth && requiredPermission && !authStore.hasPermission(requiredPermission)) {
    // User doesn't have required permission
    console.warn(`User lacks permission: ${requiredPermission}`)
    next('/dashboard')
    return
  }

  // Validate company_users.is_active for current company
  if (requiresAuth && authStore.currentCompany && !authStore.currentCompany.is_active) {
    console.warn('Current company is not active')
    // Could redirect to company selection or show error
    next('/login')
    return
  }

  next()
})

export default router
