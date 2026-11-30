import 'package:equatable/equatable.dart';

String formatearHoraAmPm(String hora24) {
  final partes = hora24.split(':');
  if (partes.length != 2) return hora24;

  final hora = int.tryParse(partes[0]);
  final minuto = int.tryParse(partes[1]);
  if (hora == null || minuto == null) return hora24;

  final periodo = hora >= 12 ? 'PM' : 'AM';
  final hora12 = hora == 0 ? 12 : (hora > 12 ? hora - 12 : hora);
  return '${hora12.toString().padLeft(2, '0')}:'
      '${minuto.toString().padLeft(2, '0')} $periodo';
}

// Un horario semanal recurrente (por ejemplo: lunes 18:00 - 19:00, Crossfit)
class ClassScheduleEntity extends Equatable {
  final String id;
  final String tipoClaseId;
  final String tipoClaseNombre;
  final bool tipoClaseActivo;
  final String entrenadorId;
  final String entrenadorNombre;
  // 1 = lunes ... 7 = domingo
  final int diaSemana;
  // Formato HH:mm (24 horas)
  final String horaInicio;
  final String horaFin;
  final String observaciones;
  final bool activo;

  const ClassScheduleEntity({
    required this.id,
    required this.tipoClaseId,
    required this.tipoClaseNombre,
    this.tipoClaseActivo = true,
    required this.entrenadorId,
    required this.entrenadorNombre,
    required this.diaSemana,
    required this.horaInicio,
    required this.horaFin,
    this.observaciones = '',
    this.activo = true,
  });

  String get rangoHoras =>
      '${formatearHoraAmPm(horaInicio)} – ${formatearHoraAmPm(horaFin)}';

  @override
  List<Object?> get props => [
        id,
        tipoClaseId,
        tipoClaseNombre,
        tipoClaseActivo,
        entrenadorId,
        entrenadorNombre,
        diaSemana,
        horaInicio,
        horaFin,
        observaciones,
        activo,
      ];
}

// Datos que el usuario llena en el formulario (para crear o modificar)
class ClassScheduleDraft extends Equatable {
  final String tipoClaseId;
  final int diaSemana;
  final String horaInicio;
  final String horaFin;
  final String observaciones;
  // Solo lo envía el administrador; el entrenador queda asignado por el servidor
  final String? entrenadorId;

  const ClassScheduleDraft({
    required this.tipoClaseId,
    required this.diaSemana,
    required this.horaInicio,
    required this.horaFin,
    this.observaciones = '',
    this.entrenadorId,
  });

  @override
  List<Object?> get props => [
        tipoClaseId,
        diaSemana,
        horaInicio,
        horaFin,
        observaciones,
        entrenadorId,
      ];
}

// Una opción de un desplegable (id y texto a mostrar)
class ScheduleOptionEntity extends Equatable {
  final String id;
  final String nombre;

  const ScheduleOptionEntity({required this.id, required this.nombre});

  @override
  List<Object?> get props => [id, nombre];
}

// Opciones para el formulario: tipos de clase activos y, solo para el
// administrador, la lista de entrenadores.
class ScheduleOptionsEntity extends Equatable {
  final List<ScheduleOptionEntity> tiposClase;
  final List<ScheduleOptionEntity> entrenadores;
  final bool puedeAsignarEntrenador;

  const ScheduleOptionsEntity({
    this.tiposClase = const [],
    this.entrenadores = const [],
    this.puedeAsignarEntrenador = false,
  });

  @override
  List<Object?> get props => [tiposClase, entrenadores, puedeAsignarEntrenador];
}