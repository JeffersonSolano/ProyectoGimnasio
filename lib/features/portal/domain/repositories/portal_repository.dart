import '../entities/portal_entity.dart';

// Consultas del portal del cliente (solo lectura)
abstract class PortalRepository {
  // Cliente asociado a la cuenta que inició sesión
  Future<String> obtenerMiClienteId();

  Future<ClientProfile> obtenerPerfil(String clienteId);

  Future<MembershipInfo> obtenerMembresia(String clienteId);

  Future<PaymentsInfo> obtenerPagos(String clienteId);

  Future<RequestsInfo> obtenerSolicitudes(String clienteId);

  // Enlace temporal al comprobante adjunto (el servidor verifica el permiso)
  Future<ComprobanteAdjunto> obtenerComprobanteSolicitud(String solicitudId);
}
