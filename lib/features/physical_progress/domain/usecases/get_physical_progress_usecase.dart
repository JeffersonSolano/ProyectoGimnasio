import '../entities/physical_progress_entity.dart';
import '../repositories/physical_progress_repository.dart';

// Consultar el historial de un cliente o una revisión específica
class GetPhysicalProgressUseCase {
  final PhysicalProgressRepository _repositorio;

  GetPhysicalProgressUseCase(this._repositorio);

  Future<ProgressHistory> historial(String clienteId) =>
      _repositorio.obtenerHistorial(clienteId);

  Future<PhysicalProgressEntity> porId(String id) =>
      _repositorio.obtenerRevision(id);

  // Series de evolución para las gráficas (HU-17)
  Future<ProgressChartData> grafica(String clienteId) =>
      _repositorio.obtenerGrafica(clienteId);
}
