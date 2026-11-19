import 'package:equatable/equatable.dart';

abstract class UserEvent extends Equatable {
  const UserEvent();

  @override
  List<Object?> get props => [];
}

class LoadUsersEvent extends UserEvent {
  const LoadUsersEvent();
}

class CreateUserEvent extends UserEvent {
  final String nombre;
  final String apellidos;
  final String correo;
  final String password;
  final String rol;

  const CreateUserEvent({
    required this.nombre,
    required this.apellidos,
    required this.correo,
    required this.password,
    required this.rol,
  });

  @override
  List<Object?> get props => [nombre, apellidos, correo, password, rol];
}

class UpdateUserStatusEvent extends UserEvent {
  final String userId;
  final bool activo;

  const UpdateUserStatusEvent({required this.userId, required this.activo});

  @override
  List<Object?> get props => [userId, activo];
}

class ResetUserPasswordEvent extends UserEvent {
  final String userId;
  final String password;

  const ResetUserPasswordEvent({
    required this.userId,
    required this.password,
  });

  @override
  List<Object?> get props => [userId, password];
}

