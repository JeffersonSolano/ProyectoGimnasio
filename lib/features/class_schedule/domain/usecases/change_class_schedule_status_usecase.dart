import '../entities/class_schedule_entity.dart';
import '../repositories/class_schedule_repository.dart';

// Activa o desactiva un horario. Los horarios no se eliminan.
class ChangeClassScheduleStatusUseCase {
  final ClassScheduleRepository repository;

  const ChangeClassScheduleStatusUseCase(this.repository);

  Future<ClassScheduleEntity> call({
    required String id,
    required bool activo,
  }) {
    return repository.changeScheduleStatus(id: id, activo: activo);
  }
}