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

  static TipoSolicitud tipoSolicitud(String? valor) =>
      valor == 'inicio' ? TipoSolicitud.inicio : TipoSolicitud.renovacion;

  static RenewalRequest solicitud(Map<String, dynamic> s) {
    return RenewalRequest(
      id: s['_id']?.toString() ?? '',
      fechaSolicitud: fechaHora(s['fechaSolicitud'])!,
      plan: plan(s['plan']),
      monto: monto(s['monto']),
      metodoPago: s['metodoPago']?.toString() ?? '',
      estado: estadoSolicitud(s['estado']?.toString()),
      fechaRevision: fechaHora(s['fechaRevision']),
      motivoRechazo: _texto(s['motivoRechazo']),
      tieneComprobante: s['tieneComprobante'] == true,
      tipo: tipoSolicitud(s['tipo']?.toString()),
    );
  }

  static RequestsInfo solicitudes(Map<String, dynamic> json) {
    final lista = (json['solicitudes'] as List?) ?? const [];

    return RequestsInfo(
      cliente: cliente(json['cliente'] as Map<String, dynamic>),
      solicitudes: lista.cast<Map<String, dynamic>>().map(solicitud).toList(),
    );
  }

  static OpcionesSolicitud opcionesSolicitud(Map<String, dynamic> json) {
    final m = (json['membresia'] as Map<String, dynamic>?) ?? const {};
    final pendiente = json['solicitudPendiente'] as Map<String, dynamic>?;
    final pago = (json['datosPago'] as Map<String, dynamic>?) ?? const {};
    final sinpe = (pago['sinpe'] as Map<String, dynamic>?) ?? const {};
    final cuenta = (pago['transferencia'] as Map<String, dynamic>?) ?? const {};
    String dato(Map<String, dynamic> d, String clave) =>
        d[clave]?.toString() ?? '';

    return OpcionesSolicitud(
      tipo: tipoSolicitud(json['tipo']?.toString()),
      estadoMembresia: estadoMembresia(m['estado']?.toString()),
      fechaVencimiento: fechaCalendario(m['fechaVencimiento']),
      planes: ((json['planes'] as List?) ?? const [])
          .cast<Map<String, dynamic>>()
          .map(
            (p) => PlanSolicitud(
              id: p['_id']?.toString() ?? '',
              nombre: p['nombre']?.toString() ?? 'Plan',
              descripcion: _texto(p['descripcion']),
              duracionMeses: (p['duracionMeses'] as num?)?.toInt() ?? 0,
              precio: monto(p['precio']),
            ),
          )
          .toList(),
      pendienteDesde: pendiente == null
          ? null
          : fechaHora(pendiente['fechaSolicitud']),
      pendientePlan: pendiente == null ? null : plan(pendiente['plan']),
      formatos: ((json['formatos'] as List?) ?? const ['jpg', 'png', 'pdf'])
          .map((f) => f.toString())
          .toList(),
      tamanoMaximoMB: (json['tamanoMaximoMB'] as num?)?.toInt() ?? 5,
      datosPago: DatosPagoGimnasio(
        sinpeNumero: dato(sinpe, 'numero'),
        sinpeTitular: dato(sinpe, 'titular'),
        banco: dato(cuenta, 'banco'),
        cuentaIban: dato(cuenta, 'cuentaIban'),
        cuentaTitular: dato(cuenta, 'titular'),
        cedulaJuridica: dato(cuenta, 'cedulaJuridica'),
      ),
    );
  }

  // ---------- HU-11: revisión de solicitudes ----------

  static SolicitudRevision solicitudRevision(Map<String, dynamic> s) {
    final c = (s['cliente'] as Map<String, dynamic>?) ?? const {};
    final m = (s['membresiaActual'] as Map<String, dynamic>?) ?? const {};
    final r = s['revisadoPor'] as Map<String, dynamic>?;
    final a = s['aprobacion'] as Map<String, dynamic>?;
    final revisor = r == null
        ? null
        : '${r['nombre'] ?? ''} ${r['apellidos'] ?? ''}'.trim();

    return SolicitudRevision(
      id: s['_id']?.toString() ?? '',
      tipo: tipoSolicitud(s['tipo']?.toString()),
      estado: estadoSolicitud(s['estado']?.toString()),
      fechaSolicitud: fechaHora(s['fechaSolicitud'])!,
      cliente: cliente(c),
      plan: plan(s['plan']),
      monto: monto(s['monto']),
      metodoPago: s['metodoPago']?.toString() ?? '',
      estadoMembresia: estadoMembresia(m['estado']?.toString()),
      vencimientoMembresia: fechaCalendario(m['fechaVencimiento']),
      revisadoPor: revisor == null || revisor.isEmpty ? null : revisor,
      fechaRevision: fechaHora(s['fechaRevision']),
      motivoRechazo: _texto(s['motivoRechazo']),
      numeroComprobante: _texto(a?['numeroComprobante']),
      inicioAprobado: fechaCalendario(a?['fechaInicio']),
      vencimientoAprobado: fechaCalendario(a?['fechaVencimiento']),
    );
  }

  static ListaRevision listaRevision(Map<String, dynamic> json) {
    final conteo = (json['conteo'] as Map<String, dynamic>?) ?? const {};
    final lista = (json['solicitudes'] as List?) ?? const [];

    return ListaRevision(
      conteo: {
        for (final e in EstadoSolicitud.values)
          e: (conteo[e.name] as num?)?.toInt() ?? 0,
      },
      solicitudes: lista
          .cast<Map<String, dynamic>>()
          .map(solicitudRevision)
          .toList(),
    );
  }

  static ResultadoAprobacion aprobacion(Map<String, dynamic> json) {
    final sub = (json['suscripcion'] as Map<String, dynamic>?) ?? const {};
    return ResultadoAprobacion(
      solicitud: solicitudRevision(json['solicitud'] as Map<String, dynamic>),
      numeroComprobante: sub['numeroComprobante']?.toString() ?? '',
      fechaInicio: fechaCalendario(sub['fechaInicio'])!,
      fechaVencimiento: fechaCalendario(sub['fechaVencimiento'])!,
    );
  }
}
