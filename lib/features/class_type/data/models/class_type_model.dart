import '../../domain/entities/class_type_entity.dart';

class ClassTypeModel extends ClassTypeEntity {
  const ClassTypeModel({
    required super.id,
    required super.nombre,
    super.descripcion,
    super.activo,
  });

  factory ClassTypeModel.fromJson(Map<String, dynamic> json) {
    return ClassTypeModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      nombre: json['nombre'] as String? ?? '',
      descripcion: json['descripcion'] as String? ?? '',
      activo: json['activo'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'descripcion': descripcion,
      'activo': activo,
    };
  }
}
