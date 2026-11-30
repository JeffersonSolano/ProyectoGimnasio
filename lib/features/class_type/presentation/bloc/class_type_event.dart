import 'package:equatable/equatable.dart';

abstract class ClassTypeEvent extends Equatable {
  const ClassTypeEvent();

  @override
  List<Object?> get props => [];
}

class LoadClassTypesEvent extends ClassTypeEvent {
  const LoadClassTypesEvent();
}

class CreateClassTypeEvent extends ClassTypeEvent {
  final String nombre;
  final String descripcion;

  const CreateClassTypeEvent({
    required this.nombre,
    this.descripcion = '',
  });

  @override
  List<Object?> get props => [nombre, descripcion];
}

class UpdateClassTypeEvent extends ClassTypeEvent {
  final String id;
  final String nombre;
  final String descripcion;

  const UpdateClassTypeEvent({
    required this.id,
    required this.nombre,
    this.descripcion = '',
  });

  @override
  List<Object?> get props => [id, nombre, descripcion];
}

class ChangeClassTypeStatusEvent extends ClassTypeEvent {
  final String id;
  final bool activo;

  const ChangeClassTypeStatusEvent({
    required this.id,
    required this.activo,
  });

  @override
  List<Object?> get props => [id, activo];
}

class DeleteClassTypeEvent extends ClassTypeEvent {
  final String id;

  const DeleteClassTypeEvent({required this.id});

  @override
  List<Object?> get props => [id];
}
