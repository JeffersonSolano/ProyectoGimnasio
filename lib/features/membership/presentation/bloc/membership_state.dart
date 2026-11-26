import 'package:equatable/equatable.dart';

import '../../../client/domain/entities/client_entity.dart';
import '../../../plan/domain/entities/plan_entity.dart';
import '../../domain/entities/membership_entity.dart';

abstract class MembershipState extends Equatable {
  const MembershipState();

  @override
  List<Object?> get props => [];
}

class MembershipInitial extends MembershipState {
  const MembershipInitial();
}

class MembershipLoading extends MembershipState {
  const MembershipLoading();
}

class ClientsReady extends MembershipState {
  final List<ClientEntity> clients;

  const ClientsReady(this.clients);

  @override
  List<Object?> get props => [clients];
}

class ClientDetailReady extends MembershipState {
  final ClientEntity cliente;
  final MembresiaEstado membresia;
  final List<SuscripcionEntity> suscripciones;
  final List<PlanEntity> planes;
  final String? mensajeExito;
  final String? mensajeError;
  final bool guardando;

  const ClientDetailReady({
    required this.cliente,
    required this.membresia,
    required this.suscripciones,
    required this.planes,
    this.mensajeExito,
    this.mensajeError,
    this.guardando = false,
  });

  ClientDetailReady copyWith({
    String? mensajeExito,
    String? mensajeError,
    bool? guardando,
  }) =>
      ClientDetailReady(
        cliente: cliente,
        membresia: membresia,
        suscripciones: suscripciones,
        planes: planes,
        mensajeExito: mensajeExito ?? this.mensajeExito,
        mensajeError: mensajeError ?? this.mensajeError,
        guardando: guardando ?? this.guardando,
      );

  @override
  List<Object?> get props => [
        cliente,
        membresia,
        suscripciones,
        planes,
        mensajeExito,
        mensajeError,
        guardando,
      ];
}

class MembershipError extends MembershipState {
  final String message;

  const MembershipError(this.message);

  @override
  List<Object?> get props => [message];
}
