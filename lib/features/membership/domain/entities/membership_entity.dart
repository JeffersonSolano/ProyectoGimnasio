import 'package:equatable/equatable.dart';

class PlanResumen {
  final String id;
  final String nombre;
  final int duracionMeses;
  final String precio;

  const PlanResumen({
    required this.id,
    required this.nombre,
    required this.duracionMeses,
    required this.precio,
  });
}

class ComprobanteInfo {
  final String url;
  final String formato;
  final DateTime? expiraEn;

  const ComprobanteInfo({
    required this.url,
    required this.formato,
    this.expiraEn,
  });
}

class SuscripcionEntity extends Equatable {
  final String id;
  final String? numeroComprobante;
  final String? clienteId;
  final PlanResumen? plan;
  final DateTime? fechaInicio;
  final DateTime? fechaVencimiento;
  final DateTime? fechaPago;
  final String montoPagado;
  final String metodoPago;
  final String estadoPago;
  final bool tieneComprobante;
  final ComprobanteInfo? comprobante;
  final String? observaciones;

  const SuscripcionEntity({
    required this.id,
    this.numeroComprobante,
    this.clienteId,
    this.plan,
    this.fechaInicio,
    this.fechaVencimiento,
    this.fechaPago,
    required this.montoPagado,
    required this.metodoPago,
    required this.estadoPago,
    this.tieneComprobante = false,
    this.comprobante,
    this.observaciones,
  });

  bool get estaVigente {
    final vencimiento = fechaVencimiento;
    if (vencimiento == null) return false;
    return vencimiento.isAfter(DateTime.now());
  }

  @override
  List<Object?> get props => [
        id,
        numeroComprobante,
        clienteId,
        plan?.id,
        fechaInicio,
        fechaVencimiento,
        fechaPago,
        montoPagado,
        metodoPago,
        estadoPago,
      ];
}

class MembresiaEstado extends Equatable {
  final String estado; // vigente | vencida | sin_membresia | programada
  final bool vigente;
  final DateTime? fechaVencimiento;
  final int? diasRestantes;
  final PlanResumen? plan;

  const MembresiaEstado({
    required this.estado,
    required this.vigente,
    this.fechaVencimiento,
    this.diasRestantes,
    this.plan,
  });

  @override
  List<Object?> get props =>
      [estado, vigente, fechaVencimiento, diasRestantes, plan?.id];
}
