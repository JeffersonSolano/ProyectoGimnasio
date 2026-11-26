import '../../domain/entities/membership_entity.dart';

class MembershipModel {
  static SuscripcionEntity suscripcionFromJson(Map<String, dynamic> json) {
    final planJson = json['plan'];
    return SuscripcionEntity(
      id: json['id']?.toString() ?? '',
      numeroComprobante: json['numeroComprobante']?.toString(),
      clienteId: json['clienteId']?.toString(),
      plan: planJson is Map<String, dynamic>
          ? PlanResumen(
              id: planJson['id']?.toString() ?? '',
              nombre: planJson['nombre']?.toString() ?? '',
              duracionMeses:
                  int.tryParse('${planJson['duracionMeses']}') ?? 0,
              precio: '${planJson['precio'] ?? '0'}',
            )
          : null,
      fechaInicio: DateTime.tryParse('${json['fechaInicio']}'),
      fechaVencimiento: DateTime.tryParse('${json['fechaVencimiento']}'),
      fechaPago: DateTime.tryParse('${json['fechaPago']}'),
      montoPagado: '${json['montoPagado'] ?? '0'}',
      metodoPago: json['metodoPago']?.toString() ?? '',
      estadoPago: json['estadoPago']?.toString() ?? '',
      tieneComprobante: json['tieneComprobante'] == true,
      comprobante: _comprobanteFromJson(json['comprobante']),
      observaciones: json['observaciones']?.toString(),
    );
  }

  static ComprobanteInfo? _comprobanteFromJson(dynamic json) {
    if (json is! Map<String, dynamic> || json['url'] == null) return null;
    return ComprobanteInfo(
      url: json['url'].toString(),
      formato: json['formato']?.toString() ?? '',
      expiraEn: DateTime.tryParse('${json['expiraEn']}'),
    );
  }

  static MembresiaEstado membresiaFromJson(Map<String, dynamic> json) {
    final planJson = json['plan'];
    return MembresiaEstado(
      estado: json['estado']?.toString() ?? 'sin_membresia',
      vigente: json['vigente'] == true,
      fechaVencimiento:
          DateTime.tryParse('${json['fechaVencimiento']}'),
      diasRestantes: json['diasRestantes'] is int
          ? json['diasRestantes'] as int
          : int.tryParse('${json['diasRestantes']}'),
      plan: planJson is Map<String, dynamic>
          ? PlanResumen(
              id: planJson['_id']?.toString() ?? '',
              nombre: planJson['nombre']?.toString() ?? '',
              duracionMeses:
                  int.tryParse('${planJson['duracionMeses']}') ?? 0,
              precio: '',
            )
          : null,
    );
  }
}
