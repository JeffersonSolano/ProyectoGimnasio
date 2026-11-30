import '../../../../core/network/api_response.dart';
import '../../domain/entities/class_type_entity.dart';
import '../../domain/repositories/class_type_repository.dart';
import '../models/class_type_model.dart';
import '../sources/class_type_remote_data_source.dart';

class ClassTypeRepositoryImpl implements ClassTypeRepository {
  final ClassTypeRemoteDataSource remoteDataSource;

  const ClassTypeRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<ClassTypeEntity>> getClassTypes() async {
    final response = await remoteDataSource.getClassTypes();
    final data = response.data;

    if (data is! List) {
      return const [];
    }

    return data
        .whereType<Map>()
        .map((item) => ClassTypeModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  @override
  Future<ClassTypeEntity> createClassType({
    required String nombre,
    String descripcion = '',
  }) async {
    final response = await remoteDataSource.createClassType({
      'nombre': nombre,
      'descripcion': descripcion,
    });

    return _toEntity(response);
  }

  @override
  Future<ClassTypeEntity> updateClassType({
    required String id,
    required String nombre,
    String descripcion = '',
  }) async {
    final response = await remoteDataSource.updateClassType(id, {
      'nombre': nombre,
      'descripcion': descripcion,
    });

    return _toEntity(response);
  }

  @override
  Future<ClassTypeEntity> changeClassTypeStatus({
    required String id,
    required bool activo,
  }) async {
    final response = await remoteDataSource.changeClassTypeStatus(id, activo);

    return _toEntity(response);
  }

  @override
  Future<void> deleteClassType({required String id}) async {
    await remoteDataSource.deleteClassType(id);
  }

  ClassTypeEntity _toEntity(ApiResponse response) {
    final data = response.data;

    if (data is Map) {
      return ClassTypeModel.fromJson(Map<String, dynamic>.from(data));
    }

    throw StateError('La respuesta del servidor no contiene el tipo de clase.');
  }
}
