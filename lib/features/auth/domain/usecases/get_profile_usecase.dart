import '../entities/auth_entity.dart';
import '../repositories/auth_repository.dart';

class GetProfileUseCase {
  final AuthRepository repository;

  const GetProfileUseCase(this.repository);

  Future<AuthUser> call() => repository.getProfile();
}
