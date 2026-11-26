import '../entities/class_schedule_entity.dart';
import '../repositories/class_schedule_repository.dart';

class AssignClassScheduleTrainerUseCase {
  final ClassScheduleRepository repository;

  const AssignClassScheduleTrainerUseCase(this.repository);

  Future<ClassScheduleEntity> call({
    required String id,
    required String entrenadorId,
  }) {
    return repository.assignTrainer(
      id: id,
      entrenadorId: entrenadorId,
    );
  }
}
