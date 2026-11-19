import 'package:equatable/equatable.dart';

import '../../domain/entities/class_type_entity.dart';

abstract class ClassTypeState extends Equatable {
  const ClassTypeState();

  @override
  List<Object?> get props => [];
}

class ClassTypeInitial extends ClassTypeState {
  const ClassTypeInitial();
}

// Cargando la lista por primera vez (o al reintentar)
class ClassTypeLoading extends ClassTypeState {
  const ClassTypeLoading();
}

// No se pudo cargar la lista: la pantalla muestra el error y "Reintentar"
class ClassTypeLoadFailure extends ClassTypeState {
  final String message;

  const ClassTypeLoadFailure(this.message);

  @override
  List<Object?> get props => [message];
}

// Estados que conservan la lista visible en pantalla
abstract class ClassTypeListState extends ClassTypeState {
  final List<ClassTypeEntity> classTypes;

  const ClassTypeListState(this.classTypes);

  @override
  List<Object?> get props => [classTypes];
}

class ClassTypeLoaded extends ClassTypeListState {
  const ClassTypeLoaded(super.classTypes);
}

// Guardando un cambio (crear, editar, activar o desactivar)
class ClassTypeSaving extends ClassTypeListState {
  const ClassTypeSaving(super.classTypes);
}

class ClassTypeSuccess extends ClassTypeListState {
  final String message;

  const ClassTypeSuccess(this.message, super.classTypes);

  @override
  List<Object?> get props => [message, classTypes];
}

// Falló un cambio (por ejemplo nombre repetido): la lista no se pierde
class ClassTypeActionFailure extends ClassTypeListState {
  final String message;

  const ClassTypeActionFailure(this.message, super.classTypes);

  @override
  List<Object?> get props => [message, classTypes];
}
