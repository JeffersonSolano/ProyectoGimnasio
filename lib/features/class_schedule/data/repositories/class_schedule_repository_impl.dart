import '../../../../core/network/api_response.dart';
import '../../domain/entities/class_schedule_entity.dart';
import '../../domain/repositories/class_schedule_repository.dart';
import '../models/class_schedule_model.dart';
import '../sources/class_schedule_remote_data_source.dart';

class ClassScheduleRepositoryImpl implements ClassScheduleRepository {
  final ClassScheduleRemoteDataSource remoteDataSource;

  const ClassScheduleRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<ClassScheduleEntity>> getSchedules() async {
    final response = await remoteDataSource.getSchedules();
    final data = response.data;

    if (data is! List) {
      return const [];
    }

    return data
        .whereType<Map>()
        .map((item) =>
            ClassScheduleModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();
  }

  @override
  Future<ScheduleOptionsEntity> getOptions() async {
    final response = await remoteDataSource.getOptions();
    final data = response.data;

    if (data is Map) {
      return ScheduleOptionsModel.fromJson(Map<String, dynamic>.from(data));
    }

    return const ScheduleOptionsEntity();
  }

  @override
  Future<ClassScheduleEntity> createSchedule(ClassScheduleDraft draft) async {
    final response = await remoteDataSource.createSchedule(_payload(draft));

    return _toEntity(response);
  }

  @override
  Future<ClassScheduleEntity> updateSchedule(
    String id,
    ClassScheduleDraft draft,
  ) async {
    final response = await remoteDataSource.updateSchedule(id, _payload(draft));

    return _toEntity(response);
  }

  @override
  Future<ClassScheduleEntity> changeScheduleStatus({
    required String id,
    required bool activo,
  }) async {
    final response = await remoteDataSource.changeScheduleStatus(id, activo);

    return _toEntity(response);
  }

  @override
  Future<ClassScheduleEntity> assignTrainer({
    required String id,
    required String entrenadorId,
  }) async {
    final response =
        await remoteDataSource.assignTrainer(id, entrenadorId);
    return _toEntity(response);
  }

  @override
  Future<void> deleteSchedule(String id) async {
    await remoteDataSource.deleteSchedule(id);
  }

  Map<String, dynamic> _payload(ClassScheduleDraft draft) {
    return {
      'tipoClaseId': draft.tipoClaseId,
      'diaSemana': draft.diaSemana,
      'horaInicio': draft.horaInicio,
      'horaFin': draft.horaFin,
      'observaciones': draft.observaciones,
      if (draft.entrenadorId != null) 'entrenadorId': draft.entrenadorId,
    };
  }

  ClassScheduleEntity _toEntity(ApiResponse response) {
    final data = response.data;

    if (data is Map) {
      return ClassScheduleModel.fromJson(Map<String, dynamic>.from(data));
    }

    throw StateError('La respuesta del servidor no contiene el horario.');
  }
}
