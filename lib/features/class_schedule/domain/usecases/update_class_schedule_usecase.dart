import '../entities/class_schedule_entity.dart';
import '../repositories/class_schedule_repository.dart';

class UpdateClassScheduleUseCase {
  final ClassScheduleRepository repository;

  const UpdateClassScheduleUseCase(this.repository);

  Future<ClassScheduleEntity> call(String id, ClassScheduleDraft draft) {
    return repository.updateSchedule(id, draft);
  }
}