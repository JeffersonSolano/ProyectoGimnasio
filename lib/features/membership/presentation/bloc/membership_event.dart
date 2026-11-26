import 'package:equatable/equatable.dart';

import '../../../portal/domain/entities/portal_entity.dart';

abstract class MembershipEvent extends Equatable {
  const MembershipEvent();

  @override
  List<Object?> get props => [];
}

class SearchClientsEvent extends MembershipEvent {
  final String texto;

  const SearchClientsEvent(this.texto);

  @override
  List<Object?> get props => [texto];
}

class SelectClientEvent extends MembershipEvent {
  final String clienteId;

  const SelectClientEvent(this.clienteId);

  @override
  List<Object?> get props => [clienteId];
}

class ClearClientEvent extends MembershipEvent {
  const ClearClientEvent();
}

class RegisterPaymentEvent extends MembershipEvent {
  final String clienteId;
  final String planId;
  final String metodoPago;
  final String? monto;
  final bool renovar;
  final ArchivoComprobante? archivo;

  const RegisterPaymentEvent({
    required this.clienteId,
    required this.planId,
    required this.metodoPago,
    this.monto,
    this.renovar = false,
    this.archivo,
  });

  @override
  List<Object?> get props =>
      [clienteId, planId, metodoPago, monto, renovar, archivo?.nombre];
}
