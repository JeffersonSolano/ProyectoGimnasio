import '../../domain/entities/plan_entity.dart';

class PlanModel extends PlanEntity {
  const PlanModel({
    super.id,
    required super.nombre,
    super.descripcion,
    required super.duracionMeses,
    required super.precio,
    required super.activo,
  });

  factory PlanModel.fromJson(Map<String, dynamic> json) {
    return PlanModel(
      id: json['id']?.toString() ?? json['_id']?.toString(),
      nombre: json['nombre']?.toString() ?? '',
      descripcion: json['descripcion']?.toString() ?? '',
      duracionMeses: int.tryParse('${json['duracionMeses']}') ?? 0,
      precio: '${json['precio'] ?? '0'}',
      activo: json['activo'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'nombre': nombre,
        'descripcion': descripcion,
        'duracionMeses': duracionMeses,
        'precio': precio,
        'activo': activo,
      };
}
