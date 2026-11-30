import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/class_schedule_repository_impl.dart';
import '../../data/sources/class_schedule_remote_data_source.dart';
import '../../domain/entities/class_schedule_entity.dart';
import '../../domain/usecases/change_class_schedule_status_usecase.dart';
import '../../domain/usecases/create_class_schedule_usecase.dart';
import '../../domain/usecases/delete_class_schedule_usecase.dart';
import '../../domain/usecases/get_class_schedule_usecase.dart';
import '../../domain/usecases/get_schedule_options_usecase.dart';
import '../../domain/usecases/update_class_schedule_usecase.dart';
import '../../domain/usecases/assign_class_schedule_trainer_usecase.dart';
import '../bloc/class_schedule_bloc.dart';
import '../bloc/class_schedule_event.dart';
import '../bloc/class_schedule_state.dart';
import '../utils/schedule_days.dart';
import '../widgets/class_schedule_form_dialog.dart';
import '../widgets/schedule_list_view.dart';
import '../widgets/weekly_schedule_view.dart';
import '../widgets/trainer_assignment_view.dart';

class ClassSchedulePage extends StatefulWidget {
  const ClassSchedulePage({super.key});

  @override
  State<ClassSchedulePage> createState() => _ClassSchedulePageState();
}

class _ClassSchedulePageState extends State<ClassSchedulePage> {
  late final ApiClient _apiClient;
  late final ClassScheduleBloc _bloc;

  // Mientras el formulario está abierto, los errores se muestran dentro de él
  bool _formularioAbierto = false;

  @override
  void initState() {
    super.initState();

    _apiClient = ApiClient();
    final remoteDataSource = ClassScheduleRemoteDataSource(_apiClient);
    final repository = ClassScheduleRepositoryImpl(remoteDataSource);

    _bloc = ClassScheduleBloc(
      getSchedules: GetClassScheduleUseCase(repository),
      getOptions: GetScheduleOptionsUseCase(repository),
      createSchedule: CreateClassScheduleUseCase(repository),
      deleteSchedule: DeleteClassScheduleUseCase(repository),
      updateSchedule: UpdateClassScheduleUseCase(repository),
      changeScheduleStatus: ChangeClassScheduleStatusUseCase(repository),
      assignTrainer: AssignClassScheduleTrainerUseCase(repository),
    );

    _bloc.add(const LoadClassSchedulesEvent());
  }

  @override
  void dispose() {
    _bloc.close();
    _apiClient.dispose();
    super.dispose();
  }

  Future<void> _abrirFormulario(
    ScheduleOptionsEntity options, {
    ClassScheduleEntity? schedule,
  }) async {
    // Un horario necesita un tipo de clase activo (y un entrenador, si lo
    // asigna el administrador). Se avisa antes de abrir un formulario inútil.
    if (schedule == null) {
      if (options.tiposClase.isEmpty) {
        _mostrarMensaje(
          'Primero registre al menos un tipo de clase activo.',
          esError: true,
        );
        return;
      }

      if (options.puedeAsignarEntrenador && options.entrenadores.isEmpty) {
        _mostrarMensaje(
          'No hay entrenadores activos. Cree un usuario con rol entrenador.',
          esError: true,
        );
        return;
      }
    }

    _formularioAbierto = true;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BlocProvider<ClassScheduleBloc>.value(
        value: _bloc,
        child: ClassScheduleFormDialog(schedule: schedule, options: options),
      ),
    );

    _formularioAbierto = false;
  }

  Future<void> _cambiarEstado(ClassScheduleEntity schedule) async {
    // Desactivar pide confirmación; activar es inmediato.
    if (schedule.activo) {
      final dia = scheduleDayNames[schedule.diaSemana] ?? '';

      final confirmar = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Desactivar horario'),
          content: Text(
            '¿Desea desactivar el horario de ${schedule.tipoClaseNombre} '
            'del $dia (${schedule.rangoHoras})?\n\n'
            'No se eliminará: dejará de aparecer en la programación y podrá '
            'activarlo de nuevo cuando quiera.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Desactivar'),
            ),
          ],
        ),
      );

      if (confirmar != true || !mounted) return;
    }

    _bloc.add(ChangeClassScheduleStatusEvent(
      id: schedule.id,
      activo: !schedule.activo,
    ));
  }

  Future<void> _eliminarHorario(ClassScheduleEntity schedule) async {
    final dia = scheduleDayNames[schedule.diaSemana] ?? '';
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar horario'),
        content: Text(
          '¿Desea eliminar definitivamente el horario de '
          '${schedule.tipoClaseNombre} del $dia (${schedule.rangoHoras})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;
    _bloc.add(DeleteClassScheduleEvent(schedule.id));
  }

  void _mostrarMensaje(String mensaje, {bool esError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: esError ? AppColors.error : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ClassScheduleBloc, ClassScheduleState>(
      bloc: _bloc,
      listener: (context, state) {
        if (state is ClassScheduleSuccess) {
          _mostrarMensaje(state.message);
        } else if (state is ClassScheduleActionFailure && !_formularioAbierto) {
          _mostrarMensaje(state.message, esError: true);
        }
      },
      builder: (context, state) {
        final guardando = state is ClassScheduleSaving;
        final options = state is ClassScheduleDataState
            ? state.options
            : const ScheduleOptionsEntity();

        return LayoutBuilder(
          builder: (context, constraints) {
            final angosto = constraints.maxWidth < 600;

            return Padding(
              padding: EdgeInsets.all(angosto ? 16 : 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Horarios',
                    style: TextStyle(
                      fontSize: angosto ? 22 : 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Crea y modifica la programación semanal de clases.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: guardando || state is! ClassScheduleDataState
                        ? null
                        : () => _abrirFormulario(options),
                    icon: const Icon(Icons.add),
                    label: const Text('Nuevo horario'),
                  ),
                  const SizedBox(height: 16),
                  Expanded(child: _construirContenido(state, guardando)),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _construirContenido(ClassScheduleState state, bool guardando) {
    if (state is ClassScheduleInitial || state is ClassScheduleLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is ClassScheduleLoadFailure) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 45),
            const SizedBox(height: 12),
            const Text('No se pudieron cargar los horarios.'),
            const SizedBox(height: 8),
            Text(state.message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _bloc.add(const LoadClassSchedulesEvent()),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    final datos = state as ClassScheduleDataState;
    final puedeAsignar = datos.options.puedeAsignarEntrenador;
    final cantidadPestanas = puedeAsignar ? 3 : 2;

    return DefaultTabController(
      length: cantidadPestanas,
      child: Column(
        children: [
          TabBar(
            labelColor: AppColors.primary,
            indicatorColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            tabs: [
              const Tab(text: 'Horarios semanales'),
              const Tab(text: 'Programación semanal'),
              if (puedeAsignar)
                const Tab(text: 'Asignación de entrenadores'),
            ],
          ),
          if (guardando) const LinearProgressIndicator(),
          Expanded(
            child: TabBarView(
              children: [
                ScheduleListView(
                  schedules: datos.schedules,
                  onEdit: (horario) =>
                      _abrirFormulario(datos.options, schedule: horario),
                  onToggleStatus: _cambiarEstado,
                  onDelete: puedeAsignar ? _eliminarHorario : null,
                  saving: guardando,
                ),
                WeeklyScheduleView(schedules: datos.schedules),
                if (puedeAsignar)
                  TrainerAssignmentView(
                    schedules: datos.schedules,
                    entrenadores: datos.options.entrenadores,
                    onAssign: (horario, entrenadorId) {
                      _bloc.add(AssignClassScheduleTrainerEvent(
                        id: horario.id,
                        entrenadorId: entrenadorId,
                      ));
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
