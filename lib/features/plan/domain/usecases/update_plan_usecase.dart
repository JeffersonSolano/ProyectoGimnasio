import '../entities/plan_entity.dart';
import '../repositories/plan_repository.dart';

class UpdatePlanUseCase {
  final PlanRepository repository;

  const UpdatePlanUseCase(this.repository);

  Future<PlanEntity> call({
    required String id,
    String? nombre,
    String? descripcion,
    int? duracionMeses,
    String? precio,
    bool? activo,
  }) =>
      repository.updatePlan(
        id: id,
        nombre: nombre,
        descripcion: descripcion,
        duracionMeses: duracionMeses,
        precio: precio,
        activo: activo,
      );
}
