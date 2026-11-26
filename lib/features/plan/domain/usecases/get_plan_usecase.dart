import '../entities/plan_entity.dart';
import '../repositories/plan_repository.dart';

class GetPlanUseCase {
  final PlanRepository repository;

  const GetPlanUseCase(this.repository);

  Future<List<PlanEntity>> call() => repository.getPlans();
}
