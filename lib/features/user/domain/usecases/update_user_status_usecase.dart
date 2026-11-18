import '../repositories/user_repository.dart';

class UpdateUserStatusUseCase {
  final UserRepository repository;

  const UpdateUserStatusUseCase(this.repository);

  Future<void> call({required String id, required bool activo}) =>
      repository.updateUserStatus(id: id, activo: activo);
}
