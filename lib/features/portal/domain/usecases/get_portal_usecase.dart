import '../../../class_schedule/domain/entities/class_schedule_entity.dart';
import '../entities/portal_entity.dart';
import '../repositories/portal_repository.dart';

// Consultas del portal del cliente (HU-18)
class GetPortalUseCase {
  final PortalRepository _repositorio;

  GetPortalUseCase(this._repositorio);

  Future<String> miClienteId() => _repositorio.obtenerMiClienteId();

  Future<List<ClassScheduleEntity>> horarios() =>
      _repositorio.obtenerHorarios();

  Future<ClientProfile> perfil(String clienteId) =>
      _repositorio.obtenerPerfil(clienteId);

  Future<MembershipInfo> membresia(String clienteId) =>
      _repositorio.obtenerMembresia(clienteId);

  Future<PaymentsInfo> pagos(String clienteId) =>
      _repositorio.obtenerPagos(clienteId);

  Future<RequestsInfo> solicitudes(String clienteId) =>
      _repositorio.obtenerSolicitudes(clienteId);

  Future<ComprobanteAdjunto> comprobanteSolicitud(String solicitudId) =>
      _repositorio.obtenerComprobanteSolicitud(solicitudId);
}
