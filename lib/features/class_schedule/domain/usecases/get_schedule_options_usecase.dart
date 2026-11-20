import '../entities/class_schedule_entity.dart';
import '../repositories/class_schedule_repository.dart';

class GetScheduleOptionsUseCase {
  final ClassScheduleRepository repository;

  const GetScheduleOptionsUseCase(this.repository);

  Future<ScheduleOptionsEntity> call() => repository.getOptions();
}