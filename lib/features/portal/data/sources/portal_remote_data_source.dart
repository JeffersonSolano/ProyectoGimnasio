import '../../../../core/network/api_client.dart';
import '../../../../core/network/session_manager.dart';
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
}
