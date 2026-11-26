import '../entities/plan_entity.dart';

abstract class PlanRepository {
  Future<List<PlanEntity>> getPlans();

  Future<PlanEntity> createPlan({
    required String nombre,
    String? descripcion,
    required int duracionMeses,
    required String precio,
  });

  Future<PlanEntity> updatePlan({
    required String id,
    String? nombre,
    String? descripcion,
    int? duracionMeses,
    String? precio,
    bool? activo,
  });
}
