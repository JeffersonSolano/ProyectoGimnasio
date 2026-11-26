import 'package:equatable/equatable.dart';

abstract class PaymentEvent extends Equatable {
  const PaymentEvent();

  @override
  List<Object?> get props => [];
}

class SearchClientsEvent extends PaymentEvent {
  final String texto;

  const SearchClientsEvent(this.texto);

  @override
  List<Object?> get props => [texto];
}

class SelectClientEvent extends PaymentEvent {
  final String clienteId;

  const SelectClientEvent(this.clienteId);

  @override
  List<Object?> get props => [clienteId];
}

class ClearClientEvent extends PaymentEvent {
  const ClearClientEvent();
}
