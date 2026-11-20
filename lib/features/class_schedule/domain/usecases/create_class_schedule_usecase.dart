import '../entities/class_schedule_entity.dart';
import '../repositories/class_schedule_repository.dart';

class CreateClassScheduleUseCase {
  final ClassScheduleRepository repository;

  const CreateClassScheduleUseCase(this.repository);

  Future<ClassScheduleEntity> call(ClassScheduleDraft draft) {
    return repository.createSchedule(draft);
  }
}