import '../entities/auth_entity.dart';
import '../repositories/auth_repository.dart';

class LoginUseCase {
  final AuthRepository repository;

  const LoginUseCase(this.repository);

  Future<AuthSession> call({
    required String correo,
    required String password,
  }) {
    return repository.login(correo: correo, password: password);
  }
}
