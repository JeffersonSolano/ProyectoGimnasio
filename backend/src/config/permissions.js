// Tabla de permisos por rol (HU-03)
//* significa acceso completo a todas las funciones
const ROLE_PERMISSIONS = {
  administrador: ['*'],

  recepcionista: [
    'clients.manage',
    'memberships.manage',
    'plans.view',
    'payments.manage',
    'products.manage',
    'sales.manage',
    'reports.view'
  ],

  entrenador: [
    'clients.view',
    'class-types.manage',
    'schedules.manage',
    'progress.manage'
  ],

  cliente: [
    'profile.view',
    'membership.view',
    'schedule.view',
    'progress.view'
  ]
};

function hasPermission(rol, permission) {
  const permisos = ROLE_PERMISSIONS[rol] || [];
  return permisos.includes('*') || permisos.includes(permission);
}

module.exports = {
  ROLE_PERMISSIONS,
  hasPermission
};
