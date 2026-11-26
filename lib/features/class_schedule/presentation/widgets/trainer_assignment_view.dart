import 'package:flutter/material.dart';

import '../../domain/entities/class_schedule_entity.dart';
import '../utils/schedule_days.dart';

class TrainerAssignmentView extends StatelessWidget {
  final List<ClassScheduleEntity> schedules;
  final List<ScheduleOptionEntity> entrenadores;
  final void Function(ClassScheduleEntity horario, String entrenadorId)
  onAssign;

  const TrainerAssignmentView({
    super.key,
    required this.schedules,
    required this.entrenadores,
    required this.onAssign,
  });

  Future<void> _abrirAsignacion(
    BuildContext context,
    ClassScheduleEntity horario,
  ) async {
    String? entrenadorId = horario.entrenadorId;

    final seleccionado = await showDialog<String>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Asignar entrenador'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${scheduleDayNames[horario.diaSemana]} · '
                  '${horario.rangoHoras}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(horario.tipoClaseNombre),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: entrenadorId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Entrenador'),
                  items: [
                    for (final entrenador in entrenadores)
                      DropdownMenuItem(
                        value: entrenador.id,
                        child: Text(entrenador.nombre),
                      ),
                  ],
                  onChanged: (valor) {
                    setState(() => entrenadorId = valor);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: entrenadorId == null
                  ? null
                  : () => Navigator.pop(dialogContext, entrenadorId),
              child: const Text('Asignar'),
            ),
          ],
        ),
      ),
    );

    if (seleccionado != null) {
      onAssign(horario, seleccionado);
    }
  }

  @override
  Widget build(BuildContext context) {
    final horarios = [...schedules]
      ..sort((a, b) {
        final dia = a.diaSemana.compareTo(b.diaSemana);
        return dia != 0 ? dia : a.horaInicio.compareTo(b.horaInicio);
      });

    if (entrenadores.isEmpty) {
      return const Center(
        child: Text('No hay entrenadores activos disponibles.'),
      );
    }

    if (horarios.isEmpty) {
      return const Center(child: Text('No hay horarios registrados.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.only(top: 16),
      itemCount: horarios.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final horario = horarios[index];
        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 12,
            ),
            title: Text(horario.tipoClaseNombre),
            subtitle: Text(
              '${scheduleDayNames[horario.diaSemana]} · '
              '${horario.rangoHoras}\n'
              'Entrenador: ${horario.entrenadorNombre.isEmpty ? "Sin asignar" : horario.entrenadorNombre}',
            ),
            trailing: ElevatedButton.icon(
              onPressed: () => _abrirAsignacion(context, horario),
              icon: const Icon(Icons.person_add_alt_1),
              label: const Text('Asignar'),
            ),
          ),
        );
      },
    );
  }
}
