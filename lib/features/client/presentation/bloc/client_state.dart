import 'package:equatable/equatable.dart';

import '../../domain/entities/client_entity.dart';

abstract class ClientState extends Equatable {
  const ClientState();

  @override
  List<Object?> get props => [];
}

class ClientInitial extends ClientState {
  const ClientInitial();
}

class ClientLoading extends ClientState {
  const ClientLoading();
}

class ClientsLoaded extends ClientState {
  final List<ClientEntity> clients;

  const ClientsLoaded(this.clients);

  @override
  List<Object?> get props => [clients];
}

class ClientSuccess extends ClientState {
  final String message;
  final List<ClientEntity> clients;
  final String? passwordInicial;

  const ClientSuccess(
    this.message,
    this.clients, {
    this.passwordInicial,
  });

  @override
  List<Object?> get props => [message, clients, passwordInicial];
}

class ClientError extends ClientState {
  final String message;

  const ClientError(this.message);

  @override
  List<Object?> get props => [message];
}
