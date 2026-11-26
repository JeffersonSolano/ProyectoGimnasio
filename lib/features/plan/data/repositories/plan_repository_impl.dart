import '../../domain/entities/plan_entity.dart';
import '../../domain/repositories/plan_repository.dart';
import '../models/plan_model.dart';
import '../sources/plan_remote_data_source.dart';

class PlanRepositoryImpl implements PlanRepository {
  final PlanRemoteDataSource remoteDataSource;

  const PlanRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<PlanEntity>> getPlans() async {
    final response = await remoteDataSource.getPlans();
    final data = response.data;
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map<PlanEntity>(PlanModel.fromJson)
        .toList();
  }

  @override
  Future<PlanEntity> createPlan({
    required String nombre,
    String? descripcion,
    required int duracionMeses,
    required String precio,
  }) async {
    final response = await remoteDataSource.createPlan({
      'nombre': nombre,
      'descripcion': descripcion ?? '',
      'duracionMeses': duracionMeses,
      'precio': precio,
    });
    return PlanModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<PlanEntity> updatePlan({
    required String id,
    String? nombre,
    String? descripcion,
    int? duracionMeses,
    String? precio,
    bool? activo,
  }) async {
    final payload = <String, dynamic>{};
    if (nombre != null) payload['nombre'] = nombre;
    if (descripcion != null) payload['descripcion'] = descripcion;
    if (duracionMeses != null) payload['duracionMeses'] = duracionMeses;
    if (precio != null) payload['precio'] = precio;
    if (activo != null) payload['activo'] = activo;

    final response = await remoteDataSource.updatePlan(id, payload);
    return PlanModel.fromJson(response.data as Map<String, dynamic>);
  }
}
