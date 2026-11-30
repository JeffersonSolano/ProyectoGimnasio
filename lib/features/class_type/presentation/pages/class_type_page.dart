import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/class_type_repository_impl.dart';
import '../../data/sources/class_type_remote_data_source.dart';
import '../../domain/entities/class_type_entity.dart';
import '../../domain/usecases/change_class_type_status_usecase.dart';
import '../../domain/usecases/create_class_type_usecase.dart';
import '../../domain/usecases/delete_class_type_usecase.dart';
import '../../domain/usecases/get_class_type_usecase.dart';
import '../../domain/usecases/update_class_type_usecase.dart';
import '../bloc/class_type_bloc.dart';
import '../bloc/class_type_event.dart';
import '../bloc/class_type_state.dart';
import '../widgets/class_type_card.dart';
import '../widgets/class_type_form_dialog.dart';

class ClassTypePage extends StatefulWidget {
  const ClassTypePage({super.key});

  @override
  State<ClassTypePage> createState() => _ClassTypePageState();
}

class _ClassTypePageState extends State<ClassTypePage> {
  late final ApiClient _apiClient;
  late final ClassTypeBloc _bloc;

  // Mientras el formulario está abierto, los errores se muestran dentro de él
  bool _formularioAbierto = false;

  @override
  void initState() {
    super.initState();

    _apiClient = ApiClient();
    final remoteDataSource = ClassTypeRemoteDataSource(_apiClient);
    final repository = ClassTypeRepositoryImpl(remoteDataSource);

    _bloc = ClassTypeBloc(
      getClassTypes: GetClassTypeUseCase(repository),
      createClassType: CreateClassTypeUseCase(repository),
      updateClassType: UpdateClassTypeUseCase(repository),
      changeClassTypeStatus: ChangeClassTypeStatusUseCase(repository),
      deleteClassType: DeleteClassTypeUseCase(repository),
    );

    _bloc.add(const LoadClassTypesEvent());
  }

  @override
  void dispose() {
    _bloc.close();
    _apiClient.dispose();
    super.dispose();
  }

  Future<void> _abrirFormulario({ClassTypeEntity? classType}) async {
    _formularioAbierto = true;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => BlocProvider<ClassTypeBloc>.value(
        value: _bloc,
        child: ClassTypeFormDialog(classType: classType),
      ),
    );

    _formularioAbierto = false;
  }

  Future<void> _cambiarEstado(ClassTypeEntity classType) async {
    // Desactivar pide confirmación; activar es inmediato.
    if (classType.activo) {
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Desactivar tipo de clase'),
          content: Text(
            '¿Desea desactivar "${classType.nombre}"?\n\n'
            'Sus horarios asociados quedarán desactivados y no aparecerán '
            'en la programación semanal. Podrá activarlo de nuevo cuando quiera.',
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

    _bloc.add(ChangeClassTypeStatusEvent(
      id: classType.id,
      activo: !classType.activo,
    ));
  }

  Future<void> _eliminar(ClassTypeEntity classType) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar tipo de clase'),
        content: Text(
          '¿Desea eliminar "${classType.nombre}"?\n\n'
          'Si tiene horarios asociados, primero debes eliminarlos todos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    _bloc.add(DeleteClassTypeEvent(id: classType.id));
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
    return BlocConsumer<ClassTypeBloc, ClassTypeState>(
      bloc: _bloc,
      listener: (context, state) {
        if (state is ClassTypeSuccess) {
          _mostrarMensaje(state.message);
        } else if (state is ClassTypeActionFailure && !_formularioAbierto) {
          _mostrarMensaje(state.message, esError: true);
        }
      },
      builder: (context, state) {
        final guardando = state is ClassTypeSaving;

        return Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tipos de clase',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Administra los tipos de clases funcionales del gimnasio.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: guardando ? null : () => _abrirFormulario(),
                icon: const Icon(Icons.add),
                label: const Text('Nuevo tipo de clase'),
              ),
              const SizedBox(height: 24),
              if (guardando) const LinearProgressIndicator(),
              Expanded(child: _construirContenido(state)),
            ],
          ),
        );
      },
    );
  }

  Widget _construirContenido(ClassTypeState state) {
    if (state is ClassTypeInitial || state is ClassTypeLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is ClassTypeLoadFailure) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.error,
              size: 45,
            ),
            const SizedBox(height: 12),
            const Text('No se pudieron cargar los tipos de clase.'),
            const SizedBox(height: 8),
            Text(state.message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _bloc.add(const LoadClassTypesEvent()),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    final tiposClase =
        state is ClassTypeListState ? state.classTypes : const <ClassTypeEntity>[];

    if (tiposClase.isEmpty) {
      return const Center(
        child: Text(
          'Todavía no hay tipos de clase registrados.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView.separated(
      itemCount: tiposClase.length,
      separatorBuilder: (context, index) => const SizedBox(height: 15),
      itemBuilder: (context, index) {
        final classType = tiposClase[index];

        return ClassTypeCard(
          classType: classType,
          onEdit: () => _abrirFormulario(classType: classType),
          onToggleStatus: () => _cambiarEstado(classType),
          onDelete: () => _eliminar(classType),
        );
      },
    );
  }
}
