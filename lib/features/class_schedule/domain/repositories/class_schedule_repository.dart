import '../entities/class_schedule_entity.dart';

abstract class ClassScheduleRepository {
  Future<List<ClassScheduleEntity>> getSchedules();

  Future<ScheduleOptionsEntity> getOptions();

  Future<ClassScheduleEntity> createSchedule(ClassScheduleDraft draft);

  Future<ClassScheduleEntity> updateSchedule(
    String id,
    ClassScheduleDraft draft,
  );

  Future<ClassScheduleEntity> changeScheduleStatus({
    required String id,
    required bool activo,
  });

  Future<void> deleteSchedule(String id);

  Future<ClassScheduleEntity> assignTrainer({
    required String id,
    required String entrenadorId,
  });
}
