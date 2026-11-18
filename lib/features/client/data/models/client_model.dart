import '../../domain/entities/client_entity.dart';

class ClientModel extends ClientEntity {
  const ClientModel({
    super.id,
    super.usuarioId,
    required super.codigoCliente,
    required super.nombre,
    required super.apellidos,
    required super.correo,
    super.activo,
    super.fechaNacimiento,
    super.fechaRegistro,
    super.estado,
    super.telefono,
    super.objetivos,
    super.lesionesAfecciones,
  });

  static DateTime? _parseFecha(dynamic valor) {
    if (valor == null) return null;
    return DateTime.tryParse(valor.toString());
  }

  factory ClientModel.fromJson(Map<String, dynamic> json) {
    return ClientModel(
      id: json['id']?.toString() ?? json['_id']?.toString(),
      usuarioId: json['usuarioId']?.toString(),
      codigoCliente: json['codigoCliente']?.toString() ?? '',
      nombre: json['nombre'] as String? ?? '',
      apellidos: json['apellidos'] as String? ?? '',
      correo: json['correo'] as String? ?? '',
      activo: json['activo'] as bool? ?? true,
      fechaNacimiento: _parseFecha(json['fechaNacimiento']),
      fechaRegistro: _parseFecha(json['fechaRegistro']),
      estado: json['estado'] as String? ?? 'activo',
      telefono: json['telefono'] as String? ?? '',
      objetivos: json['objetivos'] as String? ?? '',
      lesionesAfecciones: json['lesionesAfecciones'] as String? ?? '',
    );
  }
}
