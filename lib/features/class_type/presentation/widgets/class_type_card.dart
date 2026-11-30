import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/class_type_entity.dart';

class ClassTypeCard extends StatelessWidget {
  final ClassTypeEntity classType;
  final VoidCallback onEdit;
  final VoidCallback onToggleStatus;
  final VoidCallback onDelete;

  const ClassTypeCard({
    super.key,
    required this.classType,
    required this.onEdit,
    required this.onToggleStatus,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final activo = classType.activo;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    classType.nombre,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: activo
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                  if (classType.descripcion.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      classType.descripcion,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Chip(
              label: Text(activo ? 'Activo' : 'Inactivo'),
              backgroundColor:
                  activo ? Colors.green.shade100 : Colors.grey.shade200,
              visualDensity: VisualDensity.compact,
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Editar',
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: activo ? 'Desactivar' : 'Activar',
              onPressed: onToggleStatus,
              icon: Icon(
                Icons.power_settings_new,
                color: activo ? AppColors.error : AppColors.success,
              ),
            ),
            IconButton(
              tooltip: 'Eliminar',
              onPressed: onDelete,
              icon: const Icon(
                Icons.delete_outline,
                color: AppColors.error,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
