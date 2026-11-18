import '../entities/physical_progress_entity.dart';
import '../repositories/physical_progress_repository.dart';

// Registrar una revisión física para un cliente
class CreatePhysicalProgressUseCase {
  final PhysicalProgressRepository _repositorio;

  CreatePhysicalProgressUseCase(this._repositorio);

  Future<PhysicalProgressEntity> call(
    String clienteId,
    Map<String, dynamic> datos,
  ) => _repositorio.crearRevision(clienteId, datos);
}
