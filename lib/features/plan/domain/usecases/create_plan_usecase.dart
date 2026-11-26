import '../entities/plan_entity.dart';
import '../repositories/plan_repository.dart';

class CreatePlanUseCase {
  final PlanRepository repository;

  const CreatePlanUseCase(this.repository);

  Future<PlanEntity> call({
    required String nombre,
    String? descripcion,
    required int duracionMeses,
    required String precio,
  }) =>
      repository.createPlan(
        nombre: nombre,
        descripcion: descripcion,
        duracionMeses: duracionMeses,
        precio: precio,
      );
}
