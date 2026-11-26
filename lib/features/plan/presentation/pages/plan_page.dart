import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/plan_repository_impl.dart';
import '../../data/sources/plan_remote_data_source.dart';
import '../../domain/entities/plan_entity.dart';
import '../../domain/usecases/create_plan_usecase.dart';
import '../../domain/usecases/get_plan_usecase.dart';
import '../../domain/usecases/update_plan_usecase.dart';
import '../bloc/plan_bloc.dart';
import '../bloc/plan_event.dart';
import '../bloc/plan_state.dart';
import '../widgets/plan_card.dart';

// Administración de planes (HU-10). Solo administrador.
class PlanPage extends StatefulWidget {
  const PlanPage({super.key});

  @override
  State<PlanPage> createState() => _PlanPageState();
}

class _PlanPageState extends State<PlanPage> {
  late final ApiClient _apiClient;
  late final PlanBloc _bloc;

  @override
  void initState() {
    super.initState();

    _apiClient = ApiClient();
    final repository = PlanRepositoryImpl(
      PlanRemoteDataSource(_apiClient),
    );

    _bloc = PlanBloc(
      getPlans: GetPlanUseCase(repository),
      createPlan: CreatePlanUseCase(repository),
      updatePlan: UpdatePlanUseCase(repository),
    );

    _bloc.add(const LoadPlansEvent());
  }

  @override
  void dispose() {
    _bloc.close();
    _apiClient.dispose();
    super.dispose();
  }

  Future<void> _mostrarFormulario({PlanEntity? plan}) async {
    final guardado = await showDialog<bool>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: _bloc,
        child: _PlanFormDialog(plan: plan),
      ),
    );

    if (guardado == true && mounted) {
      _bloc.add(const LoadPlansEvent());
    }
  }

  Future<void> _confirmarCambioEstado(PlanEntity plan) async {
    final activar = !plan.activo;
    final resultado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(activar ? 'Activar plan' : 'Desactivar plan'),
        content: Text(
          activar
              ? '¿Activar "${plan.nombre}"? Volverá a estar disponible '
                  'para nuevas membresías.'
              : '¿Desactivar "${plan.nombre}"? Ya no estará disponible '
                  'para nuevas membresías, pero las existentes no se '
                  'verán afectadas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(activar ? 'Activar' : 'Desactivar'),
          ),
        ],
      ),
    );

    if (resultado == true && mounted) {
      _bloc.add(
        UpdatePlanEvent(id: plan.id!, activo: activar),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Planes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _mostrarFormulario(),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo plan'),
      ),
      body: BlocConsumer<PlanBloc, PlanState>(
        bloc: _bloc,
        listener: (context, state) {
          if (state is PlanSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message)),
            );
          } else if (state is PlanError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red.shade700,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is PlanLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final planes = state is PlansLoaded
              ? state.planes
              : state is PlanSuccess
                  ? state.planes
                  : <PlanEntity>[];

          if (state is PlanError && planes.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(state.message),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => _bloc.add(const LoadPlansEvent()),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }

          if (planes.isEmpty) {
            return const Center(
              child: Text('No hay planes registrados.'),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: planes.length,
            itemBuilder: (context, index) {
              final plan = planes[index];
              return PlanCard(
                plan: plan,
                onEdit: () => _mostrarFormulario(plan: plan),
                onToggleEstado: () => _confirmarCambioEstado(plan),
              );
            },
          );
        },
      ),
    );
  }
}

// Formulario de creación/edición de plan en diálogo.
class _PlanFormDialog extends StatefulWidget {
  final PlanEntity? plan;

  const _PlanFormDialog({this.plan});

  @override
  State<_PlanFormDialog> createState() => _PlanFormDialogState();
}

class _PlanFormDialogState extends State<_PlanFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreController;
  late final TextEditingController _descripcionController;
  late final TextEditingController _duracionController;
  late final TextEditingController _precioController;

  bool get _esEdicion => widget.plan != null;

  @override
  void initState() {
    super.initState();
    final plan = widget.plan;
    _nombreController = TextEditingController(text: plan?.nombre ?? '');
    _descripcionController =
        TextEditingController(text: plan?.descripcion ?? '');
    _duracionController = TextEditingController(
      text: plan != null ? '${plan.duracionMeses}' : '',
    );
    _precioController = TextEditingController(text: plan?.precio ?? '');
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    _duracionController.dispose();
    _precioController.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final bloc = context.read<PlanBloc>();
    final duracion = int.parse(_duracionController.text.trim());
    final precio = _precioController.text.trim();
    final descripcion = _descripcionController.text.trim();

    if (_esEdicion) {
      bloc.add(
        UpdatePlanEvent(
          id: widget.plan!.id!,
          nombre: _nombreController.text.trim(),
          descripcion: descripcion,
          duracionMeses: duracion,
          precio: precio,
        ),
      );
    } else {
      bloc.add(
        CreatePlanEvent(
          nombre: _nombreController.text.trim(),
          descripcion: descripcion.isEmpty ? null : descripcion,
          duracionMeses: duracion,
          precio: precio,
        ),
      );
    }

    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_esEdicion ? 'Editar plan' : 'Nuevo plan'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nombreController,
                decoration: const InputDecoration(
                  labelText: 'Nombre del plan',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Requerido' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descripcionController,
                decoration: const InputDecoration(
                  labelText: 'Descripción (opcional)',
                  border: OutlineInputBorder(),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _duracionController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Duración en meses',
                  hintText: '1, 3, 6, 12...',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  if (n == null || n < 1) return 'Meses inválidos';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _precioController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Precio',
                  prefixText: '₡ ',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final n = double.tryParse(v?.trim() ?? '');
                  if (n == null || n < 0.01) return 'Precio inválido';
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _guardar, child: const Text('Guardar')),
      ],
    );
  }
}
