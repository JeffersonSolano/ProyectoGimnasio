import 'package:flutter/material.dart';

class RoleMenuItem {
  final String key;
  final String label;
  final IconData icon;

  const RoleMenuItem({
    required this.key,
    required this.label,
    required this.icon,
  });
}

List<RoleMenuItem> menuItemsForRole(String rol) {
  switch (rol) {
    case 'administrador':
      return const [
        RoleMenuItem(key: 'users', label: 'Usuarios', icon: Icons.manage_accounts),
        RoleMenuItem(key: 'clients', label: 'Clientes', icon: Icons.people),
        RoleMenuItem(key: 'plans', label: 'Planes', icon: Icons.card_membership),
        RoleMenuItem(key: 'memberships', label: 'Membresías', icon: Icons.badge),
        RoleMenuItem(key: 'payments', label: 'Pagos', icon: Icons.payments),
        RoleMenuItem(key: 'review_requests', label: 'Solicitudes', icon: Icons.fact_check),
        RoleMenuItem(key: 'class_types', label: 'Tipos de clase', icon: Icons.fitness_center),
        RoleMenuItem(key: 'schedules', label: 'Horarios', icon: Icons.schedule),
        RoleMenuItem(key: 'progress', label: 'Progreso', icon: Icons.show_chart),
        RoleMenuItem(key: 'inventory', label: 'Inventario', icon: Icons.inventory_2),
        RoleMenuItem(key: 'sales', label: 'Ventas', icon: Icons.point_of_sale),
        RoleMenuItem(key: 'reports', label: 'Reportes', icon: Icons.bar_chart),
      ];
    case 'recepcionista':
      return const [
        RoleMenuItem(key: 'clients', label: 'Clientes', icon: Icons.people),
        RoleMenuItem(key: 'memberships', label: 'Membresías', icon: Icons.badge),
        RoleMenuItem(key: 'payments', label: 'Pagos', icon: Icons.payments),
        RoleMenuItem(key: 'review_requests', label: 'Solicitudes', icon: Icons.fact_check),
        RoleMenuItem(key: 'inventory', label: 'Inventario', icon: Icons.inventory_2),
        RoleMenuItem(key: 'sales', label: 'Ventas', icon: Icons.point_of_sale),
        RoleMenuItem(key: 'reports', label: 'Reportes', icon: Icons.bar_chart),
      ];
    case 'entrenador':
      return const [
        RoleMenuItem(key: 'class_types', label: 'Tipos de clase', icon: Icons.fitness_center),
        RoleMenuItem(key: 'schedules', label: 'Horarios', icon: Icons.schedule),
        RoleMenuItem(key: 'progress', label: 'Progreso', icon: Icons.show_chart),
      ];
    case 'cliente':
      // Portal del cliente (módulo 3): "Inicio" es la pantalla inicial
      return const [
        RoleMenuItem(key: 'portal_home', label: 'Inicio', icon: Icons.dashboard),
        RoleMenuItem(key: 'profile', label: 'Mi perfil', icon: Icons.person),
        RoleMenuItem(key: 'membership', label: 'Mi membresía', icon: Icons.card_membership),
        RoleMenuItem(key: 'requests', label: 'Mis solicitudes', icon: Icons.assignment),
        RoleMenuItem(key: 'receipts', label: 'Mis comprobantes', icon: Icons.receipt_long),
        RoleMenuItem(key: 'schedule', label: 'Mis horarios', icon: Icons.schedule),
        RoleMenuItem(key: 'progress', label: 'Mi progreso', icon: Icons.show_chart),
      ];
    default:
      return const [];
  }
}
