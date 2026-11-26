import 'package:equatable/equatable.dart';

abstract class PlanEvent extends Equatable {
  const PlanEvent();

  @override
  List<Object?> get props => [];
}

class LoadPlansEvent extends PlanEvent {
  const LoadPlansEvent();
}

class CreatePlanEvent extends PlanEvent {
  final String nombre;
  final String? descripcion;
  final int duracionMeses;
  final String precio;

  const CreatePlanEvent({
    required this.nombre,
    this.descripcion,
    required this.duracionMeses,
    required this.precio,
  });

  @override
  List<Object?> get props => [nombre, descripcion, duracionMeses, precio];
}

class UpdatePlanEvent extends PlanEvent {
  final String id;
  final String? nombre;
  final String? descripcion;
  final int? duracionMeses;
  final String? precio;
  final bool? activo;

  const UpdatePlanEvent({
    required this.id,
    this.nombre,
    this.descripcion,
    this.duracionMeses,
    this.precio,
    this.activo,
  });

  @override
  List<Object?> get props => [
        id,
        nombre,
        descripcion,
        duracionMeses,
        precio,
        activo,
      ];
}
