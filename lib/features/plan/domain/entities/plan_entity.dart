import 'package:equatable/equatable.dart';

class PlanEntity extends Equatable {
  final String? id;
  final String nombre;
  final String descripcion;
  final int duracionMeses;
  final String precio;
  final bool activo;

  const PlanEntity({
    this.id,
    required this.nombre,
    this.descripcion = '',
    required this.duracionMeses,
    required this.precio,
    required this.activo,
  });

  @override
  List<Object?> get props =>
      [id, nombre, descripcion, duracionMeses, precio, activo];
}
