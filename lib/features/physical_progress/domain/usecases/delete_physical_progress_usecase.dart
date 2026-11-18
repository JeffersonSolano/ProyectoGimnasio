import '../repositories/physical_progress_repository.dart';

// Eliminar una revisión física (entrenador autor o administrador)
class DeletePhysicalProgressUseCase {
  final PhysicalProgressRepository _repositorio;

  DeletePhysicalProgressUseCase(this._repositorio);

  Future<void> call(String id) => _repositorio.eliminarRevision(id);
}
