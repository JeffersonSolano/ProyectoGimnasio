import 'package:equatable/equatable.dart';

import '../../domain/entities/user_entity.dart';

abstract class UserState extends Equatable {
  const UserState();

  @override
  List<Object?> get props => [];
}

class UserInitial extends UserState {
  const UserInitial();
}

class UserLoading extends UserState {
  const UserLoading();
}

class UsersLoaded extends UserState {
  final List<UserEntity> users;

  const UsersLoaded(this.users);

  @override
  List<Object?> get props => [users];
}

class UserSuccess extends UserState {
  final String message;
  final List<UserEntity> users;
  final String? passwordRestablecida;

  const UserSuccess(
    this.message,
    this.users, {
    this.passwordRestablecida,
  });

  @override
  List<Object?> get props => [message, users, passwordRestablecida];
}

class UserError extends UserState {
  final String message;

  const UserError(this.message);

  @override
  List<Object?> get props => [message];
}
