import '../entities/class_type_entity.dart';
import '../repositories/class_type_repository.dart';

// Activa o desactiva un tipo de clase. Los tipos de clase no se eliminan.
class ChangeClassTypeStatusUseCase {
  final ClassTypeRepository repository;

  const ChangeClassTypeStatusUseCase(this.repository);

  Future<ClassTypeEntity> call({
    required String id,
    required bool activo,
  }) {
    return repository.changeClassTypeStatus(id: id, activo: activo);
  }
}
