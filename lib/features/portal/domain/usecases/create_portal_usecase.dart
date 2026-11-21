import '../entities/portal_entity.dart';
import '../repositories/portal_repository.dart';

// HU-09: el cliente envía una solicitud de membresía (inicio o renovación)
class CreatePortalUseCase {
  final PortalRepository _repositorio;

  CreatePortalUseCase(this._repositorio);

  Future<OpcionesSolicitud> opciones(String clienteId) =>
      _repositorio.obtenerOpcionesSolicitud(clienteId);

  Future<RenewalRequest> enviar(
    String clienteId, {
    required String planId,
    required String metodoPago,
    required ArchivoComprobante archivo,
  }) => _repositorio.crearSolicitud(
    clienteId,
    planId: planId,
    metodoPago: metodoPago,
    archivo: archivo,
  );
}
