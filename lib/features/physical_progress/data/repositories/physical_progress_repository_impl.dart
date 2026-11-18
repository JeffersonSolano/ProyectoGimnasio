import '../../domain/entities/physical_progress_entity.dart';
import '../../domain/repositories/physical_progress_repository.dart';
import '../sources/physical_progress_remote_data_source.dart';

class PhysicalProgressRepositoryImpl implements PhysicalProgressRepository {
  final PhysicalProgressRemoteDataSource _remoto;

  PhysicalProgressRepositoryImpl(this._remoto);

  @override
  Future<List<ProgressClientSummary>> buscarClientes(String texto) =>
      _remoto.buscarClientes(texto);

  @override
  Future<List<ProgressClientSummary>> clientesRecientes() =>
      _remoto.clientesRecientes();

  @override
  Future<ProgressHistory> obtenerHistorial(String clienteId) =>
      _remoto.obtenerHistorial(clienteId);

  @override
  Future<ProgressChartData> obtenerGrafica(String clienteId) =>
      _remoto.obtenerGrafica(clienteId);

  @override
  Future<void> eliminarRevision(String id) => _remoto.eliminarRevision(id);

  @override
  Future<PhysicalProgressEntity> obtenerRevision(String id) =>
      _remoto.obtenerRevision(id);

  @override
  Future<PhysicalProgressEntity> crearRevision(
    String clienteId,
    Map<String, dynamic> datos,
  ) => _remoto.crearRevision(clienteId, datos);

  @override
  Future<PhysicalProgressEntity> actualizarRevision(
    String id,
    Map<String, dynamic> datos,
  ) => _remoto.actualizarRevision(id, datos);
}
