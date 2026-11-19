import '../entities/class_type_entity.dart';
import '../repositories/class_type_repository.dart';

class GetClassTypeUseCase {
  final ClassTypeRepository repository;

  const GetClassTypeUseCase(this.repository);

  Future<List<ClassTypeEntity>> call() => repository.getClassTypes();
}
