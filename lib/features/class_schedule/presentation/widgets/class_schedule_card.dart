import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/class_schedule_entity.dart';
import '../utils/schedule_days.dart';

class ClassScheduleCard extends StatelessWidget {
  final ClassScheduleEntity schedule;
  final VoidCallback? onEdit;
  final VoidCallback? onToggleStatus;
  final VoidCallback? onDelete;
  final bool saving;

  const ClassScheduleCard({
    super.key,
    required this.schedule,
    required this.onEdit,
    required this.onToggleStatus,
    this.onDelete,
    this.saving = false,
  });

  @override
  Widget build(BuildContext context) {
    final activo = schedule.activo;

    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${scheduleDayNames[schedule.diaSemana] ?? ''} · '
          '${schedule.rangoHoras}',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          schedule.tipoClaseNombre,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: activo ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
        if (schedule.entrenadorNombre.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'Entrenador: ${schedule.entrenadorNombre}',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
        if (schedule.observaciones.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            schedule.observaciones,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
        if (!schedule.tipoClaseActivo) ...[
          const SizedBox(height: 4),
          Text(
            'Su tipo de clase está desactivado',
            style: TextStyle(fontSize: 12, color: Colors.orange.shade800),
          ),
        ],
      ],
    );

    final acciones = Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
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
        if (onDelete != null)
          IconButton(
            tooltip: 'Eliminar horario',
            onPressed: saving ? null : onDelete,
            icon: const Icon(Icons.delete_outline),
            color: AppColors.error,
          ),
      ],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        // En pantallas angostas las acciones pasan debajo de la información
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 560) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  info,
                  const SizedBox(height: 8),
                  Align(alignment: Alignment.centerRight, child: acciones),
                ],
              );
            }

            return Row(
              children: [
                Expanded(child: info),
                const SizedBox(width: 12),
                acciones,
              ],
            );
          },
        ),
      ),
    );
  }
}
