import '../entities/class_type_entity.dart';

abstract class ClassTypeRepository {
  Future<List<ClassTypeEntity>> getClassTypes();

  Future<ClassTypeEntity> createClassType({
    required String nombre,
    String descripcion = '',
  });

  Future<ClassTypeEntity> updateClassType({
    required String id,
    required String nombre,
    String descripcion = '',
  });

  Future<ClassTypeEntity> changeClassTypeStatus({
    required String id,
    required bool activo,
  });

  Future<void> deleteClassType({required String id});
}
