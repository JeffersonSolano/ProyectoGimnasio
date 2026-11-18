import '../entities/physical_progress_entity.dart';
import '../repositories/physical_progress_repository.dart';

// Actualizar una revisión física existente
class UpdatePhysicalProgressUseCase {
  final PhysicalProgressRepository _repositorio;

  UpdatePhysicalProgressUseCase(this._repositorio);

  Future<PhysicalProgressEntity> call(String id, Map<String, dynamic> datos) =>
      _repositorio.actualizarRevision(id, datos);
}
