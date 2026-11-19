import 'package:equatable/equatable.dart';

class ClassTypeEntity extends Equatable {
  final String id;
  final String nombre;
  final String descripcion;
  final bool activo;

  const ClassTypeEntity({
    required this.id,
    required this.nombre,
    this.descripcion = '',
    this.activo = true,
  });

  @override
  List<Object?> get props => [id, nombre, descripcion, activo];
}
