import '../repositories/class_type_repository.dart';

class DeleteClassTypeUseCase {
  final ClassTypeRepository repository;

  const DeleteClassTypeUseCase(this.repository);

  Future<void> call({required String id}) =>
      repository.deleteClassType(id: id);
}
