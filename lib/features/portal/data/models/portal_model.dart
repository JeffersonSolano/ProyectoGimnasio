import '../../domain/entities/portal_entity.dart';

// Conversión de las respuestas de la API del portal.
//
// - Fechas de calendario (inicio, vencimiento, nacimiento): el servidor
//   guarda la medianoche UTC del día, así que se toma el día UTC tal cual.
// - Fechas con hora (pago, solicitud, revisión): se muestran en la hora
//   local del dispositivo.
class PortalModel {
  PortalModel._();

  static DateTime? fechaCalendario(dynamic valor) {
    if (valor == null) return null;
    final f = DateTime.parse(valor.toString()).toUtc();
    return DateTime(f.year, f.month, f.day);
  }

  static DateTime? fechaHora(dynamic valor) {
    if (valor == null) return null;
    return DateTime.parse(valor.toString()).toLocal();
  }

  // Los montos llegan como texto (Decimal128) para no perder precisión
  static double monto(dynamic valor) {
    if (valor == null) return 0;
    if (valor is num) return valor.toDouble();
    return double.tryParse(valor.toString()) ?? 0;
  }

  static String? _texto(dynamic valor) {
    final texto = valor?.toString().trim();
    return texto == null || texto.isEmpty ? null : texto;
  }

  static PortalPlan? plan(dynamic json) {
    if (json is! Map<String, dynamic>) return null;
    return PortalPlan(
      nombre: json['nombre']?.toString() ?? 'Plan',
      duracionMeses: (json['duracionMeses'] as num?)?.toInt() ?? 0,
    );
  }

  static PortalClientSummary cliente(Map<String, dynamic> json) {
    return PortalClientSummary(
      id: json['_id']?.toString() ?? '',
      codigoCliente: json['codigoCliente']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      apellidos: json['apellidos']?.toString() ?? '',
      estado: json['estado']?.toString() ?? '',
    );
  }

  static ClientProfile perfil(Map<String, dynamic> json) {
    return ClientProfile(
      id: json['_id']?.toString() ?? '',
      codigoCliente: json['codigoCliente']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      apellidos: json['apellidos']?.toString() ?? '',
      correo: json['correo']?.toString() ?? '',
      estado: json['estado']?.toString() ?? '',
      fechaNacimiento: fechaCalendario(json['fechaNacimiento']),
      fechaRegistro: fechaHora(json['fechaRegistro']),
      telefono: _texto(json['telefono']),
      objetivos: _texto(json['objetivos']),
      lesionesAfecciones: _texto(json['lesionesAfecciones']),
    );
  }

  static EstadoMembresia estadoMembresia(String? valor) {
    switch (valor) {
      case 'vigente':
        return EstadoMembresia.vigente;
      case 'vencida':
        return EstadoMembresia.vencida;
      case 'programada':
        return EstadoMembresia.programada;
      default:
        return EstadoMembresia.sinMembresia;
    }
  }

  static MembershipInfo membresia(Map<String, dynamic> json) {
    final m = (json['membresia'] as Map<String, dynamic>?) ?? const {};
    final lista = (json['suscripciones'] as List?) ?? const [];

    return MembershipInfo(
      cliente: cliente(json['cliente'] as Map<String, dynamic>),
      membresia: MembershipStatus(
        estado: estadoMembresia(m['estado']?.toString()),
        fechaInicio: fechaCalendario(m['fechaInicio']),
        fechaVencimiento: fechaCalendario(m['fechaVencimiento']),
        diasRestantes: (m['diasRestantes'] as num?)?.toInt(),
        diasVencida: (m['diasVencida'] as num?)?.toInt(),
        plan: plan(m['plan']),
      ),
      suscripciones: lista
          .cast<Map<String, dynamic>>()
          .map(
            (s) => SubscriptionRecord(
              id: s['_id']?.toString() ?? '',
              plan: plan(s['plan']),
              fechaInicio: fechaCalendario(s['fechaInicio'])!,
              fechaVencimiento: fechaCalendario(s['fechaVencimiento'])!,
              fechaPago: fechaHora(s['fechaPago']),
              montoPagado: monto(s['montoPagado']),
              metodoPago: s['metodoPago']?.toString() ?? '',
            ),
          )
          .toList(),
    );
  }

  static PaymentsInfo pagos(Map<String, dynamic> json) {
    final lista = (json['pagos'] as List?) ?? const [];

    return PaymentsInfo(
      cliente: cliente(json['cliente'] as Map<String, dynamic>),
      pagos: lista.cast<Map<String, dynamic>>().map((p) {
        final periodo = (p['periodo'] as Map<String, dynamic>?) ?? const {};
        return PaymentReceipt(
          id: p['_id']?.toString() ?? '',
          numeroComprobante: p['numeroComprobante']?.toString() ?? '',
          fechaPago: fechaHora(p['fechaPago'])!,
          monto: monto(p['monto']),
          metodoPago: p['metodoPago']?.toString() ?? '',
          plan: plan(p['plan']),
          fechaInicio: fechaCalendario(periodo['fechaInicio'])!,
          fechaVencimiento: fechaCalendario(periodo['fechaVencimiento'])!,
        );
      }).toList(),
    );
  }

  static EstadoSolicitud estadoSolicitud(String? valor) {
    switch (valor) {
      case 'aprobada':
        return EstadoSolicitud.aprobada;
      case 'rechazada':
        return EstadoSolicitud.rechazada;
      default:
        return EstadoSolicitud.pendiente;
    }
  }

  static ComprobanteAdjunto comprobante(Map<String, dynamic> json) {
    final url = json['url']?.toString() ?? '';
    if (!url.startsWith('https://')) {
      throw const FormatException('El comprobante no está disponible.');
    }
    return ComprobanteAdjunto(
      url: url,
      formato: json['formato']?.toString() ?? '',
      expiraEn: fechaHora(json['expiraEn']),
    );
  }

  static RequestsInfo solicitudes(Map<String, dynamic> json) {
    final lista = (json['solicitudes'] as List?) ?? const [];

    return RequestsInfo(
      cliente: cliente(json['cliente'] as Map<String, dynamic>),
      solicitudes: lista
          .cast<Map<String, dynamic>>()
          .map(
            (s) => RenewalRequest(
              id: s['_id']?.toString() ?? '',
              fechaSolicitud: fechaHora(s['fechaSolicitud'])!,
              plan: plan(s['plan']),
              monto: monto(s['monto']),
              metodoPago: s['metodoPago']?.toString() ?? '',
              estado: estadoSolicitud(s['estado']?.toString()),
              fechaRevision: fechaHora(s['fechaRevision']),
              motivoRechazo: _texto(s['motivoRechazo']),
              tieneComprobante: s['tieneComprobante'] == true,
            ),
          )
          .toList(),
    );
  }
}
