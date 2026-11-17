import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String? id;
  final String nombre;
  final String apellidos;
  final String correo;
  final String rol;
  final bool activo;

  const UserEntity({
    this.id,
    required this.nombre,
    required this.apellidos,
    required this.correo,
    required this.rol,
    this.activo = true,
  });

  @override
  List<Object?> get props => [id, nombre, apellidos, correo, rol, activo];
}
