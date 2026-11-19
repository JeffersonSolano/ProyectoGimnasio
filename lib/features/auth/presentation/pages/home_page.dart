import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../shared/widgets/module_placeholder.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../client/presentation/pages/client_page.dart';
import '../../../class_type/presentation/pages/class_type_page.dart';

import '../../../inventory/presentation/pages/product_category_page.dart';
import '../../../user/presentation/pages/user_page.dart';
import '../../../physical_progress/presentation/pages/my_progress_page.dart';
import '../../../physical_progress/presentation/pages/physical_progress_page.dart';
import '../../../portal/presentation/pages/my_membership_page.dart';
import '../../../portal/presentation/pages/my_profile_page.dart';
import '../../../portal/presentation/pages/my_receipts_page.dart';
import '../../../portal/presentation/pages/my_requests_page.dart';
import '../../../portal/presentation/pages/portal_page.dart';
import '../../domain/entities/auth_entity.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../widgets/role_menu.dart';

class HomePage extends StatefulWidget {
  final AuthUser user;

  const HomePage({super.key, required this.user});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const double _breakpoint = 800;

  late String _selectedKey;

  @override
  void initState() {
    super.initState();
    final items = menuItemsForRole(widget.user.rol);
    _selectedKey = items.isNotEmpty ? items.first.key : '';
  }

  List<RoleMenuItem> get _items => menuItemsForRole(widget.user.rol);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final esPantallaAncha = constraints.maxWidth >= _breakpoint;

        if (esPantallaAncha) {
          return Scaffold(
            body: Row(
              children: [
                _buildSidebar(inDrawer: false),
                const VerticalDivider(width: 1, color: AppColors.border),
                Expanded(child: _buildContent()),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: AppColors.sidebar,
            foregroundColor: Colors.white,
            title: const Row(
              children: [
                Icon(Icons.fitness_center, color: AppColors.primary),
                SizedBox(width: 10),
                Text('GYM'),
              ],
            ),
          ),
          drawer: Drawer(
            backgroundColor: AppColors.sidebar,
            child: _buildSidebar(inDrawer: true),
          ),
          body: _buildContent(),
        );
      },
    );
  }

  // ===================== MENÚ LATERAL =====================

  Widget _buildSidebar({required bool inDrawer}) {
    return Container(
      width: inDrawer ? double.infinity : 250,
      color: AppColors.sidebar,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 24),

            // Logo
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.fitness_center, color: AppColors.primary, size: 30),
                SizedBox(width: 10),
                Text(
                  'GYM',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // Opciones del menú según el rol
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  for (final item in _items)
                    _menuItem(item, seleccionado: item.key == _selectedKey),
                ],
              ),
            ),

            const Divider(color: AppColors.border, height: 1),

            // Usuario actual y cierre de sesión
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.user.nombreCompleto,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.user.rol,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _logout,
                      icon: const Icon(Icons.logout, size: 18),
                      label: const Text('Cerrar sesión'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuItem(RoleMenuItem item, {required bool seleccionado}) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      decoration: BoxDecoration(
        color: seleccionado ? AppColors.primaryDark : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          dense: true,
          leading: Icon(item.icon, color: Colors.white, size: 22),
          title: Text(
            item.label,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
          selected: seleccionado,
          onTap: () {
            setState(() => _selectedKey = item.key);
            if (inDrawerContext()) Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  bool inDrawerContext() => MediaQuery.of(context).size.width < _breakpoint;

  void _logout() {
    context.read<AuthBloc>().add(const LogoutRequested());
  }

  // ===================== CONTENIDO =====================

   Widget _buildContent() {
    switch (_selectedKey) {
      case 'users':
        return const UserPage();
      case 'clients':
        return const ClientPage();
      case 'inventory':
        return const ProductCategoryPage();

      // Módulo de clases: tipos de clase (HU-12)
      case 'class_types':
        return const ClassTypePage();

      // Módulo 3: progreso físico y portal del cliente
      case 'progress':
        return widget.user.rol == 'cliente'
            ? const MyProgressPage()
            : const PhysicalProgressPage();
      case 'portal_home':
        return const PortalPage();
      case 'profile':
        return const MyProfilePage();
      case 'membership':
        return const MyMembershipPage();
      case 'requests':
        return const MyRequestsPage();
      case 'receipts':
        return const MyReceiptsPage();
      default:
        final item = _items.firstWhere(
          (i) => i.key == _selectedKey,
          orElse: () => _items.isNotEmpty
              ? _items.first
              : const RoleMenuItem(key: '', label: '', icon: Icons.apps),
        );
        return ModulePlaceholder(title: item.label, icon: item.icon);
    }
  }
}
