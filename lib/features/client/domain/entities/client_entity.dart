import 'package:equatable/equatable.dart';

class ClientEntity extends Equatable {
  final String? id;
  final String? usuarioId;
  final String codigoCliente;
  final String nombre;
  final String apellidos;
  final String correo;
  final bool activo;
  final DateTime? fechaNacimiento;
  final DateTime? fechaRegistro;
  final String estado;
  final String telefono;
  final String objetivos;
  final String lesionesAfecciones;

  const ClientEntity({
    this.id,
    this.usuarioId,
    required this.codigoCliente,
    required this.nombre,
    required this.apellidos,
    required this.correo,
    this.activo = true,
    this.fechaNacimiento,
    this.fechaRegistro,
    this.estado = 'activo',
    this.telefono = '',
    this.objetivos = '',
    this.lesionesAfecciones = '',
  });

  String get nombreCompleto => '$nombre $apellidos'.trim();

  @override
  List<Object?> get props => [
        id,
        usuarioId,
        codigoCliente,
        nombre,
        apellidos,
        correo,
        activo,
        fechaNacimiento,
        fechaRegistro,
        estado,
        telefono,
        objetivos,
        lesionesAfecciones,
      ];
}

/// Resultado de registrar un cliente: la entidad creada y, cuando el
/// sistema generó la contraseña inicial, esta se devuelve una sola vez.
class ClientRegistrationResult extends Equatable {
  final ClientEntity client;
  final String? passwordInicial;

  const ClientRegistrationResult({
    required this.client,
    this.passwordInicial,
  });

  @override
  List<Object?> get props => [client, passwordInicial];
}
