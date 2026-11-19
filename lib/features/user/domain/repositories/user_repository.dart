import '../entities/user_entity.dart';

abstract class UserRepository {
  Future<List<UserEntity>> getEmployees();

  Future<UserEntity> createEmployee({
    required String nombre,
    required String apellidos,
    required String correo,
    required String password,
    required String rol,
  });

  Future<void> updateUserStatus({required String id, required bool activo});

  Future<String?> resetPassword({required String id, required String password});
}
