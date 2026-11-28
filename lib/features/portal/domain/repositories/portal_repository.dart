import '../../../class_schedule/domain/entities/class_schedule_entity.dart';
import '../entities/portal_entity.dart';

// Consultas del portal del cliente (solo lectura)
abstract class PortalRepository {
  // Cliente asociado a la cuenta que inició sesión
  Future<String> obtenerMiClienteId();

  // Programación semanal de clases (solo consulta)
  Future<List<ClassScheduleEntity>> obtenerHorarios();

  // HU-09: formulario y envío de una solicitud de membresía
  Future<OpcionesSolicitud> obtenerOpcionesSolicitud(String clienteId);

  Future<RenewalRequest> crearSolicitud(
    String clienteId, {
    required String planId,
    required String metodoPago,
    required ArchivoComprobante archivo,
  });

  Future<ClientProfile> obtenerPerfil(String clienteId);

  Future<MembershipInfo> obtenerMembresia(String clienteId);

  Future<PaymentsInfo> obtenerPagos(String clienteId);

  Future<RequestsInfo> obtenerSolicitudes(String clienteId);

  // Enlace temporal al comprobante adjunto (el servidor verifica el permiso)
  Future<ComprobanteAdjunto> obtenerComprobanteSolicitud(String solicitudId);

  // HU-11: el personal revisa, aprueba o rechaza solicitudes
  Future<ListaRevision> obtenerSolicitudesRevision(String estado);

  Future<ResultadoAprobacion> aprobarSolicitud(String solicitudId);

  Future<SolicitudRevision> rechazarSolicitud(
    String solicitudId,
    String motivo,
  );
}
