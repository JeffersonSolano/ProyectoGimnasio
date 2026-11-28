import '../../../class_schedule/domain/entities/class_schedule_entity.dart';
import '../../domain/entities/portal_entity.dart';
import '../../domain/repositories/portal_repository.dart';
import '../sources/portal_remote_data_source.dart';

class PortalRepositoryImpl implements PortalRepository {
  final PortalRemoteDataSource _remoto;

  PortalRepositoryImpl(this._remoto);

  @override
  Future<String> obtenerMiClienteId() => _remoto.obtenerMiClienteId();

  @override
  Future<List<ClassScheduleEntity>> obtenerHorarios() =>
      _remoto.obtenerHorarios();

  @override
  Future<OpcionesSolicitud> obtenerOpcionesSolicitud(String clienteId) =>
      _remoto.obtenerOpcionesSolicitud(clienteId);

  @override
  Future<RenewalRequest> crearSolicitud(
    String clienteId, {
    required String planId,
    required String metodoPago,
    required ArchivoComprobante archivo,
  }) => _remoto.crearSolicitud(
    clienteId,
    planId: planId,
    metodoPago: metodoPago,
    archivo: archivo,
  );

  @override
  Future<ClientProfile> obtenerPerfil(String clienteId) =>
      _remoto.obtenerPerfil(clienteId);

  @override
  Future<MembershipInfo> obtenerMembresia(String clienteId) =>
      _remoto.obtenerMembresia(clienteId);

  @override
  Future<PaymentsInfo> obtenerPagos(String clienteId) =>
      _remoto.obtenerPagos(clienteId);

  @override
  Future<RequestsInfo> obtenerSolicitudes(String clienteId) =>
      _remoto.obtenerSolicitudes(clienteId);

  @override
  Future<ComprobanteAdjunto> obtenerComprobanteSolicitud(String solicitudId) =>
      _remoto.obtenerComprobanteSolicitud(solicitudId);

  @override
  Future<ListaRevision> obtenerSolicitudesRevision(String estado) =>
      _remoto.obtenerSolicitudesRevision(estado);

  @override
  Future<ResultadoAprobacion> aprobarSolicitud(String solicitudId) =>
      _remoto.aprobarSolicitud(solicitudId);

  @override
  Future<SolicitudRevision> rechazarSolicitud(
    String solicitudId,
    String motivo,
  ) => _remoto.rechazarSolicitud(solicitudId, motivo);
}
