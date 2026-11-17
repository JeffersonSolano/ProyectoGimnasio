import '../entities/auth_entity.dart';

abstract class AuthRepository {
  Future<AuthSession> login({
    required String correo,
    required String password,
  });

  Future<AuthSession?> restoreSession();

  Future<void> logout();

  Future<AuthUser> getProfile();
}
