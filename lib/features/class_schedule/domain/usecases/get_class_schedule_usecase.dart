import '../entities/class_schedule_entity.dart';
import '../repositories/class_schedule_repository.dart';

class GetClassScheduleUseCase {
  final ClassScheduleRepository repository;

  const GetClassScheduleUseCase(this.repository);

  Future<List<ClassScheduleEntity>> call() => repository.getSchedules();
}