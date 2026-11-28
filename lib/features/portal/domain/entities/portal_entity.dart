import 'dart:typed_data';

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

// Lo calcula el servidor según el historial de membresías del cliente
enum TipoSolicitud { inicio, renovacion }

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
  final TipoSolicitud tipo;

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
    this.tipo = TipoSolicitud.renovacion,
  });
}

// ---------- HU-09: enviar una solicitud de membresía ----------

class PlanSolicitud {
  final String id;
  final String nombre;
  final String? descripcion;
  final int duracionMeses;
  final double precio;

  const PlanSolicitud({
    required this.id,
    required this.nombre,
    required this.duracionMeses,
    required this.precio,
    this.descripcion,
  });

  String get duracion =>
      '$duracionMeses ${duracionMeses == 1 ? 'mes' : 'meses'}';
}

// Datos para pagar fuera del sistema (SINPE Móvil o transferencia)
class DatosPagoGimnasio {
  final String sinpeNumero;
  final String sinpeTitular;
  final String banco;
  final String cuentaIban;
  final String cuentaTitular;
  final String cedulaJuridica;

  const DatosPagoGimnasio({
    required this.sinpeNumero,
    required this.sinpeTitular,
    required this.banco,
    required this.cuentaIban,
    required this.cuentaTitular,
    required this.cedulaJuridica,
  });
}

class OpcionesSolicitud {
  final TipoSolicitud tipo;
  final EstadoMembresia estadoMembresia;
  final DateTime? fechaVencimiento;
  final List<PlanSolicitud> planes;
  final DateTime? pendienteDesde;
  final PortalPlan? pendientePlan;
  final List<String> formatos;
  final int tamanoMaximoMB;
  final DatosPagoGimnasio datosPago;

  const OpcionesSolicitud({
    required this.tipo,
    required this.estadoMembresia,
    required this.planes,
    required this.formatos,
    required this.tamanoMaximoMB,
    required this.datosPago,
    this.fechaVencimiento,
    this.pendienteDesde,
    this.pendientePlan,
  });

  bool get tienePendiente => pendienteDesde != null;
  int get tamanoMaximoBytes => tamanoMaximoMB * 1024 * 1024;
}

// Archivo elegido por el cliente (foto o PDF del comprobante)
class ArchivoComprobante {
  final String nombre;
  final Uint8List bytes;

  const ArchivoComprobante({required this.nombre, required this.bytes});

  int get tamano => bytes.length;

  String get extension {
    final punto = nombre.lastIndexOf('.');
    return punto < 0 ? '' : nombre.substring(punto + 1).toLowerCase();
  }

  bool get esPdf => extension == 'pdf';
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

// ---------- HU-11: revisión de solicitudes (personal) ----------

class SolicitudRevision {
  final String id;
  final TipoSolicitud tipo;
  final EstadoSolicitud estado;
  final DateTime fechaSolicitud;
  final PortalClientSummary cliente;
  final PortalPlan? plan;
  final double monto;
  final String metodoPago;
  final EstadoMembresia estadoMembresia;
  final DateTime? vencimientoMembresia;
  final String? revisadoPor;
  final DateTime? fechaRevision;
  final String? motivoRechazo;
  final String? numeroComprobante;
  final DateTime? inicioAprobado;
  final DateTime? vencimientoAprobado;

  const SolicitudRevision({
    required this.id,
    required this.tipo,
    required this.estado,
    required this.fechaSolicitud,
    required this.cliente,
    required this.monto,
    required this.metodoPago,
    required this.estadoMembresia,
    this.plan,
    this.vencimientoMembresia,
    this.revisadoPor,
    this.fechaRevision,
    this.motivoRechazo,
    this.numeroComprobante,
    this.inicioAprobado,
    this.vencimientoAprobado,
  });
}

class ListaRevision {
  final Map<EstadoSolicitud, int> conteo;
  final List<SolicitudRevision> solicitudes;

  const ListaRevision({required this.conteo, required this.solicitudes});

  int total(EstadoSolicitud estado) => conteo[estado] ?? 0;
}

class ResultadoAprobacion {
  final SolicitudRevision solicitud;
  final String numeroComprobante;
  final DateTime fechaInicio;
  final DateTime fechaVencimiento;

  const ResultadoAprobacion({
    required this.solicitud,
    required this.numeroComprobante,
    required this.fechaInicio,
    required this.fechaVencimiento,
  });
}
