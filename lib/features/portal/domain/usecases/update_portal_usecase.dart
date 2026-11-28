import '../entities/portal_entity.dart';
import '../repositories/portal_repository.dart';

// HU-11: administración y recepción revisan las solicitudes de membresía
class UpdatePortalUseCase {
  final PortalRepository _repositorio;

  UpdatePortalUseCase(this._repositorio);

  // estado: pendiente | aprobada | rechazada | todas
  Future<ListaRevision> listar(String estado) =>
      _repositorio.obtenerSolicitudesRevision(estado);

  // Solo después de verificar que el pago ingresó a la cuenta
  Future<ResultadoAprobacion> aprobar(String solicitudId) =>
      _repositorio.aprobarSolicitud(solicitudId);

  Future<SolicitudRevision> rechazar(String solicitudId, String motivo) =>
      _repositorio.rechazarSolicitud(solicitudId, motivo);
}
