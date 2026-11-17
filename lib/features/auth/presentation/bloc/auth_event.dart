import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthCheckRequested extends AuthEvent {
  const AuthCheckRequested();
}

class LoginSubmitted extends AuthEvent {
  final String correo;
  final String password;

  const LoginSubmitted({required this.correo, required this.password});

  @override
  List<Object?> get props => [correo, password];
}

class LogoutRequested extends AuthEvent {
  const LogoutRequested();
}
