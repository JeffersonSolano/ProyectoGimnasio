import '../repositories/user_repository.dart';

class ResetUserPasswordUseCase {
  final UserRepository repository;

  const ResetUserPasswordUseCase(this.repository);

  Future<String?> call({
    required String id,
    required String password,
  }) =>
      repository.resetPassword(id: id, password: password);
}
