import 'package:equatable/equatable.dart';

import '../../../client/domain/entities/client_entity.dart';
import '../../../membership/domain/entities/membership_entity.dart';

abstract class PaymentState extends Equatable {
  const PaymentState();

  @override
  List<Object?> get props => [];
}

class PaymentInitial extends PaymentState {
  const PaymentInitial();
}

class PaymentLoading extends PaymentState {
  const PaymentLoading();
}

class ClientsReady extends PaymentState {
  final List<ClientEntity> clients;

  const ClientsReady(this.clients);

  @override
  List<Object?> get props => [clients];
}

class PaymentsReady extends PaymentState {
  final ClientEntity cliente;
  final List<SuscripcionEntity> pagos;

  const PaymentsReady({required this.cliente, required this.pagos});

  @override
  List<Object?> get props => [cliente, pagos];
}

class PaymentError extends PaymentState {
  final String message;

  const PaymentError(this.message);

  @override
  List<Object?> get props => [message];
}
