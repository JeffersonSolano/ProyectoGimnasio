import '../entities/user_entity.dart';
import '../repositories/user_repository.dart';

class CreateUserUseCase {
  final UserRepository repository;

  const CreateUserUseCase(this.repository);

  Future<UserEntity> call({
    required String nombre,
    required String apellidos,
    required String correo,
    required String password,
    required String rol,
  }) {
    return repository.createEmployee(
      nombre: nombre,
      apellidos: apellidos,
      correo: correo,
      password: password,
      rol: rol,
    );
  }
}
