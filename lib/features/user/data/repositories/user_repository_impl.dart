import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/user_repository.dart';
import '../models/user_model.dart';
import '../sources/user_remote_data_source.dart';

class UserRepositoryImpl implements UserRepository {
  final UserRemoteDataSource remoteDataSource;

  const UserRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<UserEntity>> getEmployees() async {
    final response = await remoteDataSource.getEmployees();
    final data = response.data;

    if (data is! List) {
      return const [];
    }

    return data
        .whereType<Map>()
        .map((item) => UserModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  @override
  Future<UserEntity> createEmployee({
    required String nombre,
    required String apellidos,
    required String correo,
    required String password,
    required String rol,
  }) async {
    final response = await remoteDataSource.createEmployee({
      'nombre': nombre,
      'apellidos': apellidos,
      'correo': correo,
      'password': password,
      'rol': rol,
    });

    final data = response.data;

    if (data is Map<String, dynamic>) {
      return UserModel.fromJson(data);
    }

    if (data is Map) {
      return UserModel.fromJson(Map<String, dynamic>.from(data));
    }

    throw StateError('La respuesta del servidor no contiene el usuario creado.');
  }
}
