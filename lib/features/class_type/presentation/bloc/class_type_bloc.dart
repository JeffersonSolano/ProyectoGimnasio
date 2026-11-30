import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/entities/class_type_entity.dart';
import '../../domain/usecases/change_class_type_status_usecase.dart';
import '../../domain/usecases/create_class_type_usecase.dart';
import '../../domain/usecases/delete_class_type_usecase.dart';
import '../../domain/usecases/get_class_type_usecase.dart';
import '../../domain/usecases/update_class_type_usecase.dart';
import 'class_type_event.dart';
import 'class_type_state.dart';

class ClassTypeBloc extends Bloc<ClassTypeEvent, ClassTypeState> {
  final GetClassTypeUseCase getClassTypes;
  final CreateClassTypeUseCase createClassType;
  final UpdateClassTypeUseCase updateClassType;
  final ChangeClassTypeStatusUseCase changeClassTypeStatus;
  final DeleteClassTypeUseCase deleteClassType;

  // Última lista conocida, para no perderla cuando una operación falla
  List<ClassTypeEntity> _classTypes = const [];

  ClassTypeBloc({
    required this.getClassTypes,
    required this.createClassType,
    required this.updateClassType,
    required this.changeClassTypeStatus,
    required this.deleteClassType,
  }) : super(const ClassTypeInitial()) {
    on<LoadClassTypesEvent>(_onLoad);
    on<CreateClassTypeEvent>(_onCreate);
    on<UpdateClassTypeEvent>(_onUpdate);
    on<ChangeClassTypeStatusEvent>(_onChangeStatus);
    on<DeleteClassTypeEvent>(_onDelete);
  }

  Future<void> _onLoad(
    LoadClassTypesEvent event,
    Emitter<ClassTypeState> emit,
  ) async {
    emit(const ClassTypeLoading());

    try {
      _classTypes = await getClassTypes();
      emit(ClassTypeLoaded(_classTypes));
    } on AppException catch (error) {
      emit(ClassTypeLoadFailure(error.message));
    } catch (_) {
      emit(const ClassTypeLoadFailure(
        'No se pudieron cargar los tipos de clase.',
      ));
    }
  }

  Future<void> _onCreate(
    CreateClassTypeEvent event,
    Emitter<ClassTypeState> emit,
  ) {
    return _runAction(
      emit,
      successMessage: 'Tipo de clase registrado correctamente.',
      errorMessage: 'No se pudo registrar el tipo de clase.',
      action: () => createClassType(
        nombre: event.nombre,
        descripcion: event.descripcion,
      ),
    );
  }

  Future<void> _onUpdate(
    UpdateClassTypeEvent event,
    Emitter<ClassTypeState> emit,
  ) {
    return _runAction(
      emit,
      successMessage: 'Tipo de clase actualizado correctamente.',
      errorMessage: 'No se pudo actualizar el tipo de clase.',
      action: () => updateClassType(
        id: event.id,
        nombre: event.nombre,
        descripcion: event.descripcion,
      ),
    );
  }

  Future<void> _onChangeStatus(
    ChangeClassTypeStatusEvent event,
    Emitter<ClassTypeState> emit,
  ) {
    return _runAction(
      emit,
      successMessage: event.activo
          ? 'Tipo de clase activado correctamente.'
          : 'Tipo de clase desactivado correctamente.',
      errorMessage: 'No se pudo cambiar el estado del tipo de clase.',
      action: () => changeClassTypeStatus(id: event.id, activo: event.activo),
    );
  }

  Future<void> _onDelete(
    DeleteClassTypeEvent event,
    Emitter<ClassTypeState> emit,
  ) {
    return _runAction(
      emit,
      successMessage: 'Tipo de clase eliminado correctamente.',
      errorMessage: 'No se pudo eliminar el tipo de clase.',
      action: () => deleteClassType(id: event.id),
    );
  }

  // Ejecuta una operación de escritura y luego refresca la lista.
  Future<void> _runAction(
    Emitter<ClassTypeState> emit, {
    required String successMessage,
    required String errorMessage,
    required Future<void> Function() action,
  }) async {
    emit(ClassTypeSaving(_classTypes));

    try {
      await action();
    } on AppException catch (error) {
      emit(ClassTypeActionFailure(error.message, _classTypes));
      return;
    } catch (_) {
      emit(ClassTypeActionFailure(errorMessage, _classTypes));
      return;
    }

    // El cambio ya se guardó: si falla el refresco se conserva la lista previa.
    try {
      _classTypes = await getClassTypes();
    } catch (_) {
      // Se mantiene la última lista conocida.
    }

    emit(ClassTypeSuccess(successMessage, _classTypes));
  }
}
