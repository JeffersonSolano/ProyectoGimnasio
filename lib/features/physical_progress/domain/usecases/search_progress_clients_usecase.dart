import '../entities/physical_progress_entity.dart';
import '../repositories/physical_progress_repository.dart';

// Buscar clientes por nombre o código (entrenador o administrador)
class SearchProgressClientsUseCase {
  final PhysicalProgressRepository _repositorio;

  SearchProgressClientsUseCase(this._repositorio);

  Future<List<ProgressClientSummary>> call(String texto) =>
      _repositorio.buscarClientes(texto);

  Future<List<ProgressClientSummary>> recientes() =>
      _repositorio.clientesRecientes();
}
