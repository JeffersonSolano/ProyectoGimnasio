import 'package:equatable/equatable.dart';

import '../../domain/entities/class_schedule_entity.dart';

abstract class ClassScheduleState extends Equatable {
  const ClassScheduleState();

  @override
  List<Object?> get props => [];
}

class ClassScheduleInitial extends ClassScheduleState {
  const ClassScheduleInitial();
}

// Cargando por primera vez (o al reintentar)
class ClassScheduleLoading extends ClassScheduleState {
  const ClassScheduleLoading();
}

// No se pudo cargar: la pantalla muestra el error y "Reintentar"
class ClassScheduleLoadFailure extends ClassScheduleState {
  final String message;

  const ClassScheduleLoadFailure(this.message);

  @override
  List<Object?> get props => [message];
}

// Estados que conservan los datos visibles en pantalla
abstract class ClassScheduleDataState extends ClassScheduleState {
  final List<ClassScheduleEntity> schedules;
  final ScheduleOptionsEntity options;

  const ClassScheduleDataState(this.schedules, this.options);

  @override
  List<Object?> get props => [schedules, options];
}

class ClassScheduleLoaded extends ClassScheduleDataState {
  const ClassScheduleLoaded(super.schedules, super.options);
}

// Guardando un cambio (crear, editar, activar o desactivar)
class ClassScheduleSaving extends ClassScheduleDataState {
  const ClassScheduleSaving(super.schedules, super.options);
}

class ClassScheduleSuccess extends ClassScheduleDataState {
  final String message;

  const ClassScheduleSuccess(this.message, super.schedules, super.options);

  @override
  List<Object?> get props => [message, schedules, options];
}

// Falló un cambio (por ejemplo, hora de fin inválida): no se pierde la lista
class ClassScheduleActionFailure extends ClassScheduleDataState {
  final String message;

  const ClassScheduleActionFailure(
    this.message,
    super.schedules,
    super.options,
  );

  @override
  List<Object?> get props => [message, schedules, options];
}