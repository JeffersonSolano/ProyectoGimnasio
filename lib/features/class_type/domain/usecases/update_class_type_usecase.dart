import '../entities/class_type_entity.dart';
import '../repositories/class_type_repository.dart';

class UpdateClassTypeUseCase {
  final ClassTypeRepository repository;

  const UpdateClassTypeUseCase(this.repository);

  Future<ClassTypeEntity> call({
    required String id,
    required String nombre,
    String descripcion = '',
  }) {
    return repository.updateClassType(
      id: id,
      nombre: nombre,
      descripcion: descripcion,
    );
  }
}
