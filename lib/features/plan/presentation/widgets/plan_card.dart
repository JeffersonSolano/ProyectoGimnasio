import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/plan_entity.dart';

class PlanCard extends StatelessWidget {
  final PlanEntity plan;
  final VoidCallback? onEdit;
  final VoidCallback? onToggleEstado;

  const PlanCard({
    super.key,
    required this.plan,
    this.onEdit,
    this.onToggleEstado,
  });

  String get _precioFormateado {
    final valor = double.tryParse(plan.precio) ?? 0;
    return '₡${valor.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        isThreeLine: true,
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.12),
          child: const Icon(Icons.card_membership, color: AppColors.primary),
        ),
        title: Text(
          plan.nombre,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${plan.duracionMeses} mes'
              '${plan.duracionMeses == 1 ? '' : 'es'} · $_precioFormateado',
            ),
            if (plan.descripcion.isNotEmpty)
              Text(
                plan.descripcion,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            const SizedBox(height: 4),
            Chip(
              label: Text(plan.activo ? 'Activo' : 'Inactivo'),
              backgroundColor: plan.activo
                  ? Colors.green.shade100
                  : Colors.grey.shade300,
              visualDensity: VisualDensity.compact,
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (valor) {
            if (valor == 'editar') onEdit?.call();
            if (valor == 'estado') onToggleEstado?.call();
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'editar', child: Text('Editar')),
            PopupMenuItem(
              value: 'estado',
              child: Text(plan.activo ? 'Desactivar' : 'Activar'),
            ),
          ],
        ),
      ),
    );
  }
}
