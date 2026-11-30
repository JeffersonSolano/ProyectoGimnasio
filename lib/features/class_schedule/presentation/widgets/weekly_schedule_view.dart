import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/class_schedule_entity.dart';
import '../utils/schedule_days.dart';

// Muestra horarios activos de tipos de clase activos, por día y hora.
// En pantallas anchas muestra los 7 días en columnas; en pantallas angostas
// (teléfonos) muestra un día a la vez con selector.
class WeeklyScheduleView extends StatefulWidget {
  final List<ClassScheduleEntity> schedules;

  const WeeklyScheduleView({super.key, required this.schedules});

  @override
  State<WeeklyScheduleView> createState() => _WeeklyScheduleViewState();
}

class _WeeklyScheduleViewState extends State<WeeklyScheduleView> {
  static const double _anchoMinimoSemana = 840;

  // Por defecto se muestra el día de hoy (DateTime.weekday: 1 = lunes)
  int _diaSeleccionado = DateTime.now().weekday;

  List<ClassScheduleEntity> _delDia(
    List<ClassScheduleEntity> activos,
    int dia,
  ) {
    final lista = activos.where((s) => s.diaSemana == dia).toList()
      ..sort((a, b) {
        final porInicio = a.horaInicio.compareTo(b.horaInicio);
        return porInicio != 0 ? porInicio : a.horaFin.compareTo(b.horaFin);
      });

    return lista;
  }

  @override
  Widget build(BuildContext context) {
    final activos = widget.schedules
        .where((s) => s.activo && s.tipoClaseActivo)
        .toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= _anchoMinimoSemana) {
          return _vistaSemana(activos);
        }

        return _vistaPorDia(activos);
      },
    );
  }

  // Los 7 días en columnas
  Widget _vistaSemana(List<ClassScheduleEntity> activos) {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final dia in scheduleDayNames.keys)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _encabezadoDia(dia),
                    const SizedBox(height: 8),
                    ..._slotsDelDia(_delDia(activos, dia)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Un día a la vez, con selector
  Widget _vistaPorDia(List<ClassScheduleEntity> activos) {
    final delDia = _delDia(activos, _diaSeleccionado);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final entrada in scheduleDayShortNames.entries)
              ChoiceChip(
                label: Text(entrada.value),
                selected: _diaSeleccionado == entrada.key,
                onSelected: (_) =>
                    setState(() => _diaSeleccionado = entrada.key),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          scheduleDayNames[_diaSeleccionado] ?? '',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: delDia.isEmpty
              ? const Center(
                  child: Text(
                    'No hay clases programadas este día.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : ListView(children: _slotsDelDia(delDia)),
        ),
      ],
    );
  }

  Widget _encabezadoDia(int dia) {
    final esHoy = dia == DateTime.now().weekday;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: esHoy ? AppColors.primary : AppColors.sidebar,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        scheduleDayNames[dia] ?? '',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  List<Widget> _slotsDelDia(List<ClassScheduleEntity> delDia) {
    if (delDia.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: Text(
            'Sin clases',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ),
      ];
    }

    return [for (final horario in delDia) ScheduleSlot(schedule: horario)];
  }
}

// Una clase dentro de la programación: hora, tipo de clase y entrenador
class ScheduleSlot extends StatelessWidget {
  final ClassScheduleEntity schedule;

  const ScheduleSlot({super.key, required this.schedule});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            schedule.rangoHoras,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            schedule.tipoClaseNombre,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          if (schedule.entrenadorNombre.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              schedule.entrenadorNombre,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (schedule.observaciones.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              schedule.observaciones,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
