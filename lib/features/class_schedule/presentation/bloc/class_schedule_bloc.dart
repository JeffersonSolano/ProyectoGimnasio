import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/class_schedule_entity.dart';
import '../../domain/usecases/change_class_schedule_status_usecase.dart';
import '../../domain/usecases/assign_class_schedule_trainer_usecase.dart';
import '../../domain/usecases/create_class_schedule_usecase.dart';
import '../../domain/usecases/delete_class_schedule_usecase.dart';
import '../../domain/usecases/get_class_schedule_usecase.dart';
import '../../domain/usecases/get_schedule_options_usecase.dart';
import '../../domain/usecases/update_class_schedule_usecase.dart';
import 'class_schedule_event.dart';
import 'class_schedule_state.dart';

class ClassScheduleBloc extends Bloc<ClassScheduleEvent, ClassScheduleState> {
  final GetClassScheduleUseCase getSchedules;
  final GetScheduleOptionsUseCase getOptions;
  final CreateClassScheduleUseCase createSchedule;
  final DeleteClassScheduleUseCase deleteSchedule;
  final UpdateClassScheduleUseCase updateSchedule;
  final ChangeClassScheduleStatusUseCase changeScheduleStatus;
  final AssignClassScheduleTrainerUseCase assignTrainer;

  // Últimos datos conocidos, para no perderlos si una operación falla
  List<ClassScheduleEntity> _schedules = const [];
  ScheduleOptionsEntity _options = const ScheduleOptionsEntity();

  ClassScheduleBloc({
    required this.getSchedules,
    required this.getOptions,
    required this.createSchedule,
    required this.deleteSchedule,
    required this.updateSchedule,
    required this.changeScheduleStatus,
    required this.assignTrainer,
  }) : super(const ClassScheduleInitial()) {
    on<LoadClassSchedulesEvent>(_onLoad);
    on<CreateClassScheduleEvent>(_onCreate);
    on<DeleteClassScheduleEvent>(_onDelete);
    on<UpdateClassScheduleEvent>(_onUpdate);
    on<ChangeClassScheduleStatusEvent>(_onChangeStatus);
    on<AssignClassScheduleTrainerEvent>(_onAssignTrainer);
  }

  Future<void> _onLoad(
    LoadClassSchedulesEvent event,
    Emitter<ClassScheduleState> emit,
  ) async {
    emit(const ClassScheduleLoading());

    try {
      _schedules = await getSchedules();
      _options = await getOptions();
      emit(ClassScheduleLoaded(_schedules, _options));
    } on AppException catch (error) {
      emit(ClassScheduleLoadFailure(error.message));
    } catch (_) {
      emit(const ClassScheduleLoadFailure(
        'No se pudieron cargar los horarios.',
      ));
    }
  }

  Future<void> _onCreate(
    CreateClassScheduleEvent event,
    Emitter<ClassScheduleState> emit,
  ) {
    return _runAction(
      emit,
      successMessage: 'Horario creado correctamente.',
      errorMessage: 'No se pudo crear el horario.',
      action: () => createSchedule(event.draft),
    );
  }

  Future<void> _onUpdate(
    UpdateClassScheduleEvent event,
    Emitter<ClassScheduleState> emit,
  ) {
    return _runAction(
      emit,
      successMessage: 'Horario actualizado correctamente.',
      errorMessage: 'No se pudo actualizar el horario.',
      action: () => updateSchedule(event.id, event.draft),
    );
  }

  Future<void> _onChangeStatus(
    ChangeClassScheduleStatusEvent event,
    Emitter<ClassScheduleState> emit,
  ) {
    return _runAction(
      emit,
      successMessage: event.activo
          ? 'Horario activado correctamente.'
          : 'Horario desactivado correctamente.',
      errorMessage: 'No se pudo cambiar el estado del horario.',
      action: () => changeScheduleStatus(id: event.id, activo: event.activo),
    );
  }

  Future<void> _onDelete(
    DeleteClassScheduleEvent event,
    Emitter<ClassScheduleState> emit,
  ) {
    return _runAction(
      emit,
      successMessage: 'Horario eliminado correctamente.',
      errorMessage: 'No se pudo eliminar el horario.',
      action: () async {
        await deleteSchedule(event.id);
        _schedules = _schedules.where((s) => s.id != event.id).toList();
      },
    );
  }

  Future<void> _onAssignTrainer(
    AssignClassScheduleTrainerEvent event,
    Emitter<ClassScheduleState> emit,
  ) {
    return _runAction(
      emit,
      successMessage: 'Entrenador asignado correctamente.',
      errorMessage: 'No se pudo asignar el entrenador.',
      action: () => assignTrainer(
        id: event.id,
        entrenadorId: event.entrenadorId,
      ),
    );
  }

  // Ejecuta una operación de escritura y luego refresca los datos.
  Future<void> _runAction(
    Emitter<ClassScheduleState> emit, {
    required String successMessage,
    required String errorMessage,
    required Future<void> Function() action,
  }) async {
    if (state is ClassScheduleSaving) return;
    emit(ClassScheduleSaving(_schedules, _options));

    try {
      await action();
    } on AppException catch (error) {
      emit(ClassScheduleActionFailure(error.message, _schedules, _options));
      return;
    } catch (_) {
      emit(ClassScheduleActionFailure(errorMessage, _schedules, _options));
      return;
    }

    // El cambio ya se guardó: si falla el refresco se conservan los datos previos.
    try {
      _schedules = await getSchedules();
      _options = await getOptions();
    } catch (_) {
      // Se mantienen los últimos datos conocidos.
    }

    emit(ClassScheduleSuccess(successMessage, _schedules, _options));
  }
}
