import 'package:equatable/equatable.dart';

import '../../domain/entities/plan_entity.dart';

abstract class PlanState extends Equatable {
  const PlanState();

  @override
  List<Object?> get props => [];
}

class PlanInitial extends PlanState {
  const PlanInitial();
}

class PlanLoading extends PlanState {
  const PlanLoading();
}

class PlansLoaded extends PlanState {
  final List<PlanEntity> planes;

  const PlansLoaded(this.planes);

  @override
  List<Object?> get props => [planes];
}

class PlanSuccess extends PlanState {
  final String message;
  final List<PlanEntity> planes;

  const PlanSuccess(this.message, this.planes);

  @override
  List<Object?> get props => [message, planes];
}

class PlanError extends PlanState {
  final String message;

  const PlanError(this.message);

  @override
  List<Object?> get props => [message];
}
