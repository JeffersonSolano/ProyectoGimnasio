import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/class_schedule_entity.dart';
import '../bloc/class_schedule_bloc.dart';
import '../bloc/class_schedule_event.dart';
import '../bloc/class_schedule_state.dart';
import '../utils/schedule_days.dart';

// Formulario para crear o modificar un horario semanal.
// Debe abrirse dentro de un BlocProvider<ClassScheduleBloc>.
// Si el servidor rechaza los datos, el cuadro permanece abierto y muestra
// el mensaje sin perder lo escrito.
class ClassScheduleFormDialog extends StatefulWidget {
  final ClassScheduleEntity? schedule;
  final ScheduleOptionsEntity options;

  const ClassScheduleFormDialog({
    super.key,
    this.schedule,
    required this.options,
  });

  @override
  State<ClassScheduleFormDialog> createState() =>
      _ClassScheduleFormDialogState();
}

class _ClassScheduleFormDialogState extends State<ClassScheduleFormDialog> {
  static const int _observacionesMax = 200;

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _inicioController;
  late final TextEditingController _finController;
  late final TextEditingController _observacionesController;

  String? _tipoClaseId;
  String? _entrenadorId;
  int? _dia;

  bool _enviando = false;
  String? _errorServidor;

  bool get _editando => widget.schedule != null;

  @override
  void initState() {
    super.initState();

    final horario = widget.schedule;

    _tipoClaseId = horario?.tipoClaseId;
    _entrenadorId = horario?.entrenadorId;
    _dia = horario?.diaSemana;

    _inicioController = TextEditingController(text: horario?.horaInicio ?? '');
    _finController = TextEditingController(text: horario?.horaFin ?? '');
    _observacionesController = TextEditingController(
      text: horario?.observaciones ?? '',
    );
  }

  @override
  void dispose() {
    _inicioController.dispose();
    _finController.dispose();
    _observacionesController.dispose();
    super.dispose();
  }

  // Opciones del desplegable. Al editar, si el valor actual ya no aparece
  // (por ejemplo, un tipo de clase desactivado), se agrega para no perderlo.
  List<ScheduleOptionEntity> _conActual(
    List<ScheduleOptionEntity> opciones,
    String? idActual,
    String nombreActual,
  ) {
    if (idActual == null ||
        idActual.isEmpty ||
        opciones.any((o) => o.id == idActual)) {
      return opciones;
    }

    return [
      ...opciones,
      ScheduleOptionEntity(
        id: idActual,
        nombre: nombreActual.isEmpty ? 'Actual' : nombreActual,
      ),
    ];
  }

  TimeOfDay? _leerHora(String texto) {
    final partes = texto.split(':');
    if (partes.length != 2) return null;

    final hora = int.tryParse(partes[0]);
    final minuto = int.tryParse(partes[1]);
    if (hora == null || minuto == null) return null;

    return TimeOfDay(hour: hora, minute: minuto);
  }

  Future<void> _elegirHora(TextEditingController controller) async {
    final inicial =
        _leerHora(controller.text) ?? const TimeOfDay(hour: 8, minute: 0);

    final elegida = await showTimePicker(
      context: context,
      initialTime: inicial,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (elegida == null || !mounted) return;

    final hora = elegida.hour.toString().padLeft(2, '0');
    final minuto = elegida.minute.toString().padLeft(2, '0');

    setState(() => controller.text = '$hora:$minuto');
  }

  void _guardar() {
    if (_enviando) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _enviando = true;
      _errorServidor = null;
    });

    final draft = ClassScheduleDraft(
      tipoClaseId: _tipoClaseId!,
      diaSemana: _dia!,
      horaInicio: _inicioController.text,
      horaFin: _finController.text,
      observaciones: _observacionesController.text.trim(),
      // Solo el administrador elige entrenador; al entrenador lo asigna el servidor
      entrenadorId: widget.options.puedeAsignarEntrenador
          ? _entrenadorId
          : null,
    );

    final bloc = context.read<ClassScheduleBloc>();

    if (_editando) {
      bloc.add(UpdateClassScheduleEvent(id: widget.schedule!.id, draft: draft));
    } else {
      bloc.add(CreateClassScheduleEvent(draft));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tipos = _conActual(
      widget.options.tiposClase,
      widget.schedule?.tipoClaseId,
      widget.schedule?.tipoClaseNombre ?? '',
    );
    final entrenadores = _conActual(
      widget.options.entrenadores,
      widget.schedule?.entrenadorId,
      widget.schedule?.entrenadorNombre ?? '',
    );

    return BlocListener<ClassScheduleBloc, ClassScheduleState>(
      listener: (context, state) {
        // Solo reaccionamos al resultado de lo que este cuadro envió.
        if (!_enviando) return;

        if (state is ClassScheduleSuccess) {
          Navigator.of(context).pop();
        } else if (state is ClassScheduleActionFailure) {
          setState(() {
            _enviando = false;
            _errorServidor = state.message;
          });
        }
      },
      child: AlertDialog(
        title: Text(_editando ? 'Editar horario' : 'Nuevo horario'),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _tipoClaseId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de clase',
                    ),
                    items: [
                      for (final tipo in tipos)
                        DropdownMenuItem(
                          value: tipo.id,
                          child: Text(tipo.nombre),
                        ),
                    ],
                    onChanged: _enviando
                        ? null
                        : (valor) => setState(() => _tipoClaseId = valor),
                    validator: (valor) =>
                        valor == null ? 'Seleccione un tipo de clase' : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<int>(
                    initialValue: _dia,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Día de la semana',
                    ),
                    items: [
                      for (final entrada in scheduleDayNames.entries)
                        DropdownMenuItem(
                          value: entrada.key,
                          child: Text(entrada.value),
                        ),
                    ],
                    onChanged: _enviando
                        ? null
                        : (valor) => setState(() => _dia = valor),
                    validator: (valor) =>
                        valor == null ? 'Seleccione un día' : null,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _inicioController,
                          readOnly: true,
                          enabled: !_enviando,
                          onTap: () => _elegirHora(_inicioController),
                          decoration: const InputDecoration(
                            labelText: 'Hora de inicio',
                            suffixIcon: Icon(Icons.access_time),
                          ),
                          validator: (valor) {
                            if ((valor ?? '').isEmpty) {
                              return 'Seleccione la hora de inicio';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _finController,
                          readOnly: true,
                          enabled: !_enviando,
                          onTap: () => _elegirHora(_finController),
                          decoration: const InputDecoration(
                            labelText: 'Hora de fin',
                            suffixIcon: Icon(Icons.access_time),
                          ),
                          validator: (valor) {
                            final fin = valor ?? '';
                            final inicio = _inicioController.text;

                            if (fin.isEmpty) {
                              return 'Seleccione la hora de fin';
                            }
                            // Con el formato HH:mm, comparar texto equivale
                            // a comparar horas
                            if (inicio.isNotEmpty &&
                                fin.compareTo(inicio) <= 0) {
                              return 'Debe ser posterior al inicio';
                            }
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  if (widget.options.puedeAsignarEntrenador) ...[
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: _entrenadorId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Entrenador',
                      ),
                      items: [
                        for (final entrenador in entrenadores)
                          DropdownMenuItem(
                            value: entrenador.id,
                            child: Text(entrenador.nombre),
                          ),
                      ],
                      onChanged: _enviando
                          ? null
                          : (valor) => setState(() => _entrenadorId = valor),
                      validator: (valor) =>
                          valor == null ? 'Seleccione un entrenador' : null,
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _observacionesController,
                    enabled: !_enviando,
                    maxLines: 2,
                    maxLength: _observacionesMax,
                    decoration: const InputDecoration(
                      labelText: 'Observaciones (opcional)',
                      hintText: 'Ej. Traer toalla',
                    ),
                  ),
                  if (_errorServidor != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: AppColors.error,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorServidor!,
                            style: const TextStyle(color: AppColors.error),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _enviando ? null : () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: _enviando ? null : _guardar,
            child: _enviando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_editando ? 'Guardar cambios' : 'Guardar'),
          ),
        ],
      ),
    );
  }
}
