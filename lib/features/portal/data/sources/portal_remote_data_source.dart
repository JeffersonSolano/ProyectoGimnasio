import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/errors/auth_exception.dart';
import '../../../../core/errors/network_exception.dart';
import '../../../../core/errors/server_exception.dart';
import '../../../../core/errors/validation_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/session_manager.dart';
import '../../../class_schedule/data/models/class_schedule_model.dart';
import '../../../class_schedule/domain/entities/class_schedule_entity.dart';
import '../../domain/entities/portal_entity.dart';
import '../models/portal_model.dart';

class PortalRemoteDataSource {
  final ApiClient _apiClient;

  PortalRemoteDataSource(this._apiClient);

  // El login no devuelve el clienteId: se consulta una vez y se
  // reutiliza mientras no cambie el token (otra sesión).
  static String? _tokenGuardado;
  static String? _clienteGuardado;

  Future<String> obtenerMiClienteId() async {
    final token = SessionManager.token;
    if (_clienteGuardado != null && token == _tokenGuardado) {
      return _clienteGuardado!;
    }

    final datos = await _datos('/api/portal/mi-cliente');
    final id = datos['_id']?.toString() ?? '';
    if (id.isEmpty) {
      throw const FormatException(
        'No se pudo identificar tu perfil de cliente.',
      );
    }

    _tokenGuardado = token;
    _clienteGuardado = id;
    return id;
  }

  Future<Map<String, dynamic>> _datos(String endpoint) async {
    final respuesta = await _apiClient.get(endpoint);
    final datos = respuesta.data;
    if (datos is! Map<String, dynamic>) {
      throw const FormatException('La API no devolvió datos válidos.');
    }
    return datos;
  }

  // HU-16: programación semanal (solo horarios activos)
  Future<List<ClassScheduleEntity>> obtenerHorarios() async {
    final respuesta = await _apiClient.get('/api/portal/horarios');
    final datos = respuesta.data;
    if (datos is! List) {
      throw const FormatException('La API no devolvió datos válidos.');
    }
    return datos
        .whereType<Map>()
        .map((h) => ClassScheduleModel.fromJson(Map<String, dynamic>.from(h)))
        .toList();
  }

  // HU-09: datos para el formulario de solicitud
  Future<OpcionesSolicitud> obtenerOpcionesSolicitud(String clienteId) async =>
      PortalModel.opcionesSolicitud(
        await _datos('/api/portal/clientes/$clienteId/solicitudes/opciones'),
      );

  // HU-09: envía plan, método y comprobante (multipart/form-data).
  // ApiClient solo envía JSON, por eso aquí se arma la petición.
  Future<RenewalRequest> crearSolicitud(
    String clienteId, {
    required String planId,
    required String metodoPago,
    required ArchivoComprobante archivo,
  }) async {
    final peticion =
        http.MultipartRequest(
            'POST',
            Uri.parse(
              '${_apiClient.baseUrl}/api/portal/clientes/$clienteId/solicitudes',
            ),
          )
          ..headers['Accept'] = 'application/json'
          ..fields['planId'] = planId
          ..fields['metodoPago'] = metodoPago
          ..files.add(
            http.MultipartFile.fromBytes(
              'comprobante',
              archivo.bytes,
              filename: archivo.nombre,
            ),
          );

    final token = SessionManager.token;
    if (token != null && token.isNotEmpty) {
      peticion.headers['Authorization'] = 'Bearer $token';
    }

    final cliente = http.Client();
    late final http.Response respuesta;
    try {
      respuesta = await http.Response.fromStream(
        await cliente.send(peticion).timeout(const Duration(seconds: 60)),
      );
    } on TimeoutException {
      throw const NetworkException(
        'El envío tardó demasiado. Revisa tu conexión e inténtalo de nuevo.',
      );
    } on http.ClientException {
      throw const NetworkException();
    } finally {
      cliente.close();
    }

    Map<String, dynamic> json;
    try {
      json = jsonDecode(respuesta.body) as Map<String, dynamic>;
    } catch (_) {
      json = const {};
    }

    final codigo = respuesta.statusCode;
    if (codigo >= 200 && codigo < 300 && json['data'] is Map) {
      return PortalModel.solicitud(
        Map<String, dynamic>.from(json['data'] as Map),
      );
    }

    final mensaje = json['message']?.toString().isNotEmpty == true
        ? json['message'].toString()
        : 'Error del servidor ($codigo)';
    if (codigo == 401 || codigo == 403) {
      throw AuthException(mensaje, statusCode: codigo);
    }
    if (codigo == 400 || codigo == 409 || codigo == 413 || codigo == 422) {
      throw ValidationException(mensaje, statusCode: codigo);
    }
    throw ServerException(mensaje, statusCode: codigo);
  }

  Future<ClientProfile> obtenerPerfil(String clienteId) async =>
      PortalModel.perfil(await _datos('/api/portal/clientes/$clienteId'));

  Future<MembershipInfo> obtenerMembresia(String clienteId) async =>
      PortalModel.membresia(
        await _datos('/api/portal/clientes/$clienteId/suscripciones'),
      );

  Future<PaymentsInfo> obtenerPagos(String clienteId) async =>
      PortalModel.pagos(await _datos('/api/portal/clientes/$clienteId/pagos'));

  Future<RequestsInfo> obtenerSolicitudes(String clienteId) async =>
      PortalModel.solicitudes(
        await _datos('/api/portal/clientes/$clienteId/solicitudes'),
      );

  Future<ComprobanteAdjunto> obtenerComprobanteSolicitud(
    String solicitudId,
  ) async => PortalModel.comprobante(
    await _datos('/api/solicitudes/$solicitudId/comprobante'),
  );

  // HU-11: revisión de solicitudes (administrador y recepción)
  Future<ListaRevision> obtenerSolicitudesRevision(String estado) async =>
      PortalModel.listaRevision(
        await _datos('/api/solicitudes?estado=$estado'),
      );

  Future<Map<String, dynamic>> _enviar(
    String endpoint,
    Map<String, dynamic> cuerpo,
  ) async {
    final respuesta = await _apiClient.post(endpoint, cuerpo);
    final datos = respuesta.data;
    if (datos is! Map<String, dynamic>) {
      throw const FormatException('La API no devolvió datos válidos.');
    }
    return datos;
  }

  Future<ResultadoAprobacion> aprobarSolicitud(String solicitudId) async =>
      PortalModel.aprobacion(
        await _enviar('/api/solicitudes/$solicitudId/aprobar', {
          'pagoVerificado': true,
        }),
      );

  Future<SolicitudRevision> rechazarSolicitud(
    String solicitudId,
    String motivo,
  ) async {
    final datos = await _enviar('/api/solicitudes/$solicitudId/rechazar', {
      'motivo': motivo,
    });
    return PortalModel.solicitudRevision(
      datos['solicitud'] as Map<String, dynamic>,
    );
  }
}
