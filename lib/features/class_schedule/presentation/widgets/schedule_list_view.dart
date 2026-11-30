import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/class_schedule_entity.dart';
import '../utils/schedule_days.dart';
import 'class_schedule_card.dart';

// Pestaña "Horarios semanales": todos los horarios, con filtro por día.
class ScheduleListView extends StatefulWidget {
  final List<ClassScheduleEntity> schedules;
  final void Function(ClassScheduleEntity schedule) onEdit;
  final void Function(ClassScheduleEntity schedule) onToggleStatus;
  final void Function(ClassScheduleEntity schedule)? onDelete;
  final bool saving;

  const ScheduleListView({
    super.key,
    required this.schedules,
    required this.onEdit,
    required this.onToggleStatus,
    this.onDelete,
    this.saving = false,
  });

  @override
  State<ScheduleListView> createState() => _ScheduleListViewState();
}

class _ScheduleListViewState extends State<ScheduleListView> {
  // null = todos los días
  int? _dia;

  @override
  Widget build(BuildContext context) {
    final horarios = widget.schedules
        .where((s) => _dia == null || s.diaSemana == _dia)
        .toList()
      ..sort((a, b) {
        final porDia = a.diaSemana.compareTo(b.diaSemana);
        return porDia != 0 ? porDia : a.horaInicio.compareTo(b.horaInicio);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Todos'),
              selected: _dia == null,
              onSelected: (_) => setState(() => _dia = null),
            ),
            for (final entrada in scheduleDayShortNames.entries)
              ChoiceChip(
                label: Text(entrada.value),
                selected: _dia == entrada.key,
                onSelected: (_) => setState(() => _dia = entrada.key),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: horarios.isEmpty
              ? const Center(
                  child: Text(
                    'No hay horarios registrados para esta selección.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : ListView.separated(
                  itemCount: horarios.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final horario = horarios[index];
                    final onDelete = widget.onDelete;

                    return ClassScheduleCard(
                      schedule: horario,
                      onEdit: widget.saving ? null : () => widget.onEdit(horario),
                      onToggleStatus: widget.saving
                          ? null
                          : () => widget.onToggleStatus(horario),
                      onDelete: onDelete == null ? null : () => onDelete(horario),
                      saving: widget.saving,
                    );
                  },
                ),
        ),
      ],
    );
  }
}
