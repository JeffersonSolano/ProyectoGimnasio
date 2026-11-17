import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../inventory/presentation/pages/product_category_page.dart';
import '../../../user/presentation/pages/user_page.dart';
import '../../domain/entities/auth_entity.dart';
import '../bloc/auth_bloc.dart';
import '../bloc/auth_event.dart';
import '../widgets/role_menu.dart';

class HomePage extends StatelessWidget {
  final AuthUser user;

  const HomePage({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final items = menuItemsForRole(user.rol);

    return Scaffold(
      appBar: AppBar(
        title: Text('Hola, ${user.nombreCompleto}'),
        actions: [
          IconButton(
            tooltip: 'Cerrar sesión',
            icon: const Icon(Icons.logout),
            onPressed: () =>
                context.read<AuthBloc>().add(const LogoutRequested()),
          ),
        ],
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (context, index) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final item = items[index];

          return Card(
            child: ListTile(
              leading: Icon(item.icon),
              title: Text(item.label),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _onItemTap(context, item.key),
            ),
          );
        },
      ),
    );
  }

  void _onItemTap(BuildContext context, String key) {
    if (key == 'users') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const UserPage()),
      );
      return;
    }

    if (key == 'inventory') {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const ProductCategoryPage()),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Módulo en desarrollo.')),
    );
  }
}
