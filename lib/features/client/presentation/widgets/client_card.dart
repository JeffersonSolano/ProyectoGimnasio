import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/client_entity.dart';

class ClientCard extends StatelessWidget {
  final ClientEntity client;
  final VoidCallback? onEdit;
  final VoidCallback? onTap;

  const ClientCard({
    super.key,
    required this.client,
    this.onEdit,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activo = client.estado == 'activo';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: ListTile(
        isThreeLine: true,
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.12),
          child: Text(
            client.codigoCliente.isNotEmpty
                ? client.codigoCliente.substring(0, 2)
                : '?',
            style: const TextStyle(color: AppColors.primary),
          ),
        ),
        title: Text(client.nombreCompleto),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Código ${client.codigoCliente} · ${client.correo}',
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            Chip(
              label: Text(activo ? 'Activo' : 'Inactivo'),
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              backgroundColor:
                  activo ? Colors.green.shade100 : Colors.grey.shade300,
            ),
          ],
        ),
        trailing: onEdit == null
            ? const Icon(Icons.chevron_right)
            : IconButton(
                tooltip: 'Editar',
                icon: const Icon(Icons.edit_outlined),
                onPressed: onEdit,
              ),
      ),
    );
  }
}
