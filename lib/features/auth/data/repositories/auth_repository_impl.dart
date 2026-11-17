import '../../domain/entities/auth_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/auth_model.dart';
import '../sources/auth_local_data_source.dart';
import '../sources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource remoteDataSource;
  final AuthLocalDataSource localDataSource;

  const AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<AuthSession> login({
    required String correo,
    required String password,
  }) async {
    final response = await remoteDataSource.login(
      correo: correo,
      password: password,
    );

    final data = response.data;
    if (data is! Map) {
      throw StateError('La respuesta del servidor no contiene la sesión.');
    }

    final session = AuthSessionModel.fromJson(Map<String, dynamic>.from(data));
    await localDataSource.saveSession(session);
    return session;
  }

  @override
  Future<AuthSession?> restoreSession() {
    return localDataSource.getSession();
  }

  @override
  Future<void> logout() async {
    try {
      await remoteDataSource.logout();
    } catch (_) {
      // Aun si el servidor no responde, la sesión local se invalida.
    } finally {
      await localDataSource.clearSession();
    }
  }

  @override
  Future<AuthUser> getProfile() async {
    final response = await remoteDataSource.me();
    final data = response.data;

    if (data is Map<String, dynamic>) {
      return AuthUserModel.fromJson(data);
    }

    if (data is Map) {
      return AuthUserModel.fromJson(Map<String, dynamic>.from(data));
    }

    throw StateError('La respuesta del servidor no contiene el perfil.');
  }
}
