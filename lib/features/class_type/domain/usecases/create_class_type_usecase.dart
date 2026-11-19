import '../entities/class_type_entity.dart';
import '../repositories/class_type_repository.dart';

class CreateClassTypeUseCase {
  final ClassTypeRepository repository;

  const CreateClassTypeUseCase(this.repository);

  Future<ClassTypeEntity> call({
    required String nombre,
    String descripcion = '',
  }) {
    return repository.createClassType(
      nombre: nombre,
      descripcion: descripcion,
    );
  }
}
