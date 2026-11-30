import 'package:equatable/equatable.dart';

import '../../domain/entities/class_schedule_entity.dart';

abstract class ClassScheduleEvent extends Equatable {
  const ClassScheduleEvent();

  @override
  List<Object?> get props => [];
}

class LoadClassSchedulesEvent extends ClassScheduleEvent {
  const LoadClassSchedulesEvent();
}

class CreateClassScheduleEvent extends ClassScheduleEvent {
  final ClassScheduleDraft draft;

  const CreateClassScheduleEvent(this.draft);

  @override
  List<Object?> get props => [draft];
}

class UpdateClassScheduleEvent extends ClassScheduleEvent {
  final String id;
  final ClassScheduleDraft draft;

  const UpdateClassScheduleEvent({required this.id, required this.draft});

  @override
  List<Object?> get props => [id, draft];
}

class ChangeClassScheduleStatusEvent extends ClassScheduleEvent {
  final String id;
  final bool activo;

  const ChangeClassScheduleStatusEvent({
    required this.id,
    required this.activo,
  });

  @override
  List<Object?> get props => [id, activo];
}

class DeleteClassScheduleEvent extends ClassScheduleEvent {
  final String id;

  const DeleteClassScheduleEvent(this.id);

  @override
  List<Object?> get props => [id];
}

class AssignClassScheduleTrainerEvent extends ClassScheduleEvent {
  final String id;
  final String entrenadorId;

  const AssignClassScheduleTrainerEvent({
    required this.id,
    required this.entrenadorId,
  });

  @override
  List<Object?> get props => [id, entrenadorId];
}
