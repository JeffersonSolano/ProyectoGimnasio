import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/usecases/create_plan_usecase.dart';
import '../../domain/usecases/get_plan_usecase.dart';
import '../../domain/usecases/update_plan_usecase.dart';
import 'plan_event.dart';
import 'plan_state.dart';

class PlanBloc extends Bloc<PlanEvent, PlanState> {
  final GetPlanUseCase getPlans;
  final CreatePlanUseCase createPlan;
  final UpdatePlanUseCase updatePlan;

  PlanBloc({
    required this.getPlans,
    required this.createPlan,
    required this.updatePlan,
  }) : super(const PlanInitial()) {
    on<LoadPlansEvent>(_onLoadPlans);
    on<CreatePlanEvent>(_onCreatePlan);
    on<UpdatePlanEvent>(_onUpdatePlan);
  }

  Future<void> _onLoadPlans(
    LoadPlansEvent event,
    Emitter<PlanState> emit,
  ) async {
    emit(const PlanLoading());

    try {
      final planes = await getPlans();
      emit(PlansLoaded(planes));
    } on AppException catch (error) {
      emit(PlanError(error.message));
    } catch (_) {
      emit(const PlanError('No se pudieron cargar los planes.'));
    }
  }

  Future<void> _onCreatePlan(
    CreatePlanEvent event,
    Emitter<PlanState> emit,
  ) async {
    emit(const PlanLoading());

    try {
      await createPlan(
        nombre: event.nombre,
        descripcion: event.descripcion,
        duracionMeses: event.duracionMeses,
        precio: event.precio,
      );
      final planes = await getPlans();
      emit(PlanSuccess('Plan creado correctamente.', planes));
    } on AppException catch (error) {
      emit(PlanError(error.message));
    } catch (_) {
      emit(const PlanError('No se pudo crear el plan.'));
    }
  }

  Future<void> _onUpdatePlan(
    UpdatePlanEvent event,
    Emitter<PlanState> emit,
  ) async {
    emit(const PlanLoading());

    try {
      await updatePlan(
        id: event.id,
        nombre: event.nombre,
        descripcion: event.descripcion,
        duracionMeses: event.duracionMeses,
        precio: event.precio,
        activo: event.activo,
      );
      final planes = await getPlans();
      emit(PlanSuccess('Plan actualizado correctamente.', planes));
    } on AppException catch (error) {
      emit(PlanError(error.message));
    } catch (_) {
      emit(const PlanError('No se pudo actualizar el plan.'));
    }
  }
}
