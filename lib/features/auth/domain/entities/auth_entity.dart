import 'package:equatable/equatable.dart';

class AuthUser extends Equatable {
  final String? id;
  final String nombre;
  final String apellidos;
  final String correo;
  final String rol;
  final bool activo;

  const AuthUser({
    this.id,
    required this.nombre,
    required this.apellidos,
    required this.correo,
    required this.rol,
    this.activo = true,
  });

  String get nombreCompleto => '$nombre $apellidos'.trim();

  @override
  List<Object?> get props => [id, nombre, apellidos, correo, rol, activo];
}

class AuthSession extends Equatable {
  final String token;
  final AuthUser user;

  const AuthSession({required this.token, required this.user});

  @override
  List<Object?> get props => [token, user];
}
