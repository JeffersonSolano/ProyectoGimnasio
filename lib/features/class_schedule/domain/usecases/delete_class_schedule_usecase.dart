import '../repositories/class_schedule_repository.dart';

class DeleteClassScheduleUseCase {
  final ClassScheduleRepository repository;

  const DeleteClassScheduleUseCase(this.repository);

  Future<void> call(String id) => repository.deleteSchedule(id);
}
