import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/user_entity.dart';

class UserCard extends StatelessWidget {
  final UserEntity user;
  final VoidCallback? onToggleEstado;
  final VoidCallback? onRestablecerPassword;

  const UserCard({
    super.key,
    required this.user,
    this.onToggleEstado,
    this.onRestablecerPassword,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        isThreeLine: true,
        leading: Icon(
          Icons.badge_outlined,
          color: user.activo ? AppColors.primary : AppColors.textSecondary,
        ),
        title: Text('${user.nombre} ${user.apellidos}'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              user.correo,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                Chip(
                  label: Text(user.rol),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                Chip(
                  label: Text(user.activo ? 'Activo' : 'Inactivo'),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  backgroundColor: user.activo
                      ? Colors.green.shade100
                      : Colors.grey.shade300,
                ),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          tooltip: 'Acciones de la cuenta',
          onSelected: (accion) {
            if (accion == 'estado') {
              onToggleEstado?.call();
            } else if (accion == 'password') {
              onRestablecerPassword?.call();
            }
          },
          itemBuilder: (context) => [
            PopupMenuItem(
              value: 'estado',
              child: Text(
                user.activo ? 'Desactivar cuenta' : 'Reactivar cuenta',
              ),
            ),
            const PopupMenuItem(
              value: 'password',
              child: Text('Restablecer contraseña'),
            ),
          ],
        ),
      ),
    );
  }
}
