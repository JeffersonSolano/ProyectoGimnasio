// Entidades del portal del cliente (módulo 3, HU-18).
// Solo lectura: los datos los registra el módulo 1.

// Resumen del cliente que acompaña cada consulta
class PortalClientSummary {
  final String id;
  final String codigoCliente;
  final String nombre;
  final String apellidos;
  final String estado;

  const PortalClientSummary({
    required this.id,
    required this.codigoCliente,
    required this.nombre,
    required this.apellidos,
    required this.estado,
  });

  String get nombreCompleto => '$nombre $apellidos'.trim();
}

// Mi perfil
class ClientProfile {
  final String id;
  final String codigoCliente;
  final String nombre;
  final String apellidos;
  final String correo;
  final String estado;
  final DateTime? fechaNacimiento;
  final DateTime? fechaRegistro;
  final String? telefono;
  final String? objetivos;
  final String? lesionesAfecciones;

  const ClientProfile({
    required this.id,
    required this.codigoCliente,
    required this.nombre,
    required this.apellidos,
    required this.correo,
    required this.estado,
    this.fechaNacimiento,
    this.fechaRegistro,
    this.telefono,
    this.objetivos,
    this.lesionesAfecciones,
  });

  String get nombreCompleto => '$nombre $apellidos'.trim();
  bool get activo => estado == 'activo';
}

class PortalPlan {
  final String nombre;
  final int duracionMeses;

  const PortalPlan({required this.nombre, required this.duracionMeses});

  String get descripcion =>
      '$nombre ($duracionMeses ${duracionMeses == 1 ? 'mes' : 'meses'})';
}

// Estado calculado por el servidor
enum EstadoMembresia { vigente, vencida, programada, sinMembresia }

class MembershipStatus {
  final EstadoMembresia estado;
  final DateTime? fechaInicio;
  final DateTime? fechaVencimiento;
  final int? diasRestantes;
  final int? diasVencida;
  final PortalPlan? plan;

  const MembershipStatus({
    required this.estado,
    this.fechaInicio,
    this.fechaVencimiento,
    this.diasRestantes,
    this.diasVencida,
    this.plan,
  });

  bool get vigente => estado == EstadoMembresia.vigente;
  bool get ultimoDia => vigente && diasRestantes == 0;
}

class SubscriptionRecord {
  final String id;
  final PortalPlan? plan;
  final DateTime fechaInicio;
  final DateTime fechaVencimiento;
  final DateTime? fechaPago;
  final double montoPagado;
  final String metodoPago;

  const SubscriptionRecord({
    required this.id,
    required this.fechaInicio,
    required this.fechaVencimiento,
    required this.montoPagado,
    required this.metodoPago,
    this.plan,
    this.fechaPago,
  });
}

// Mi membresía
class MembershipInfo {
  final PortalClientSummary cliente;
  final MembershipStatus membresia;
  final List<SubscriptionRecord> suscripciones;

  const MembershipInfo({
    required this.cliente,
    required this.membresia,
    required this.suscripciones,
  });
}

// Comprobante interno de un pago confirmado
class PaymentReceipt {
  final String id;
  final String numeroComprobante;
  final DateTime fechaPago;
  final double monto;
  final String metodoPago;
  final PortalPlan? plan;
  final DateTime fechaInicio;
  final DateTime fechaVencimiento;

  const PaymentReceipt({
    required this.id,
    required this.numeroComprobante,
    required this.fechaPago,
    required this.monto,
    required this.metodoPago,
    required this.fechaInicio,
    required this.fechaVencimiento,
    this.plan,
  });
}

class PaymentsInfo {
  final PortalClientSummary cliente;
  final List<PaymentReceipt> pagos;

  const PaymentsInfo({required this.cliente, required this.pagos});
}

enum EstadoSolicitud { pendiente, aprobada, rechazada }

// Solicitud de renovación (sin la dirección del comprobante adjunto)
class RenewalRequest {
  final String id;
  final DateTime fechaSolicitud;
  final PortalPlan? plan;
  final double monto;
  final String metodoPago;
  final EstadoSolicitud estado;
  final DateTime? fechaRevision;
  final String? motivoRechazo;
  final bool tieneComprobante;

  const RenewalRequest({
    required this.id,
    required this.fechaSolicitud,
    required this.monto,
    required this.metodoPago,
    required this.estado,
    this.plan,
    this.fechaRevision,
    this.motivoRechazo,
    this.tieneComprobante = false,
  });
}

// Comprobante adjunto a una solicitud: enlace temporal que entrega el
// servidor solo al dueño o al personal autorizado
class ComprobanteAdjunto {
  final String url;
  final String formato;
  final DateTime? expiraEn;

  const ComprobanteAdjunto({
    required this.url,
    required this.formato,
    this.expiraEn,
  });

  bool get esPdf => formato == 'pdf';
}

class RequestsInfo {
  final PortalClientSummary cliente;
  final List<RenewalRequest> solicitudes;

  const RequestsInfo({required this.cliente, required this.solicitudes});
}
