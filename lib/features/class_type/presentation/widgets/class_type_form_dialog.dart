import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/class_type_entity.dart';
import '../bloc/class_type_bloc.dart';
import '../bloc/class_type_event.dart';
import '../bloc/class_type_state.dart';

// Formulario para registrar o editar un tipo de clase.
// Debe abrirse dentro de un BlocProvider<ClassTypeBloc>.
// Si el servidor rechaza los datos (por ejemplo, nombre repetido),
// el cuadro permanece abierto y muestra el mensaje sin perder lo escrito.
class ClassTypeFormDialog extends StatefulWidget {
  final ClassTypeEntity? classType;

  const ClassTypeFormDialog({super.key, this.classType});

  @override
  State<ClassTypeFormDialog> createState() => _ClassTypeFormDialogState();
}

class _ClassTypeFormDialogState extends State<ClassTypeFormDialog> {
  // Mismas reglas que valida el servidor
  static const int _nombreMin = 3;
  static const int _nombreMax = 100;
  static const int _descripcionMin = 10;
  static const int _descripcionMax = 300;

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nombreController;
  late final TextEditingController _descripcionController;

  bool _enviando = false;
  String? _errorServidor;

  bool get _editando => widget.classType != null;

  @override
  void initState() {
    super.initState();
    _nombreController = TextEditingController(
      text: widget.classType?.nombre ?? '',
    );
    _descripcionController = TextEditingController(
      text: widget.classType?.descripcion ?? '',
    );
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  void _guardar() {
    if (_enviando) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _enviando = true;
      _errorServidor = null;
    });

    final nombre = _nombreController.text.trim();
    final descripcion = _descripcionController.text.trim();
    final bloc = context.read<ClassTypeBloc>();

    if (_editando) {
      bloc.add(UpdateClassTypeEvent(
        id: widget.classType!.id,
        nombre: nombre,
        descripcion: descripcion,
      ));
    } else {
      bloc.add(CreateClassTypeEvent(
        nombre: nombre,
        descripcion: descripcion,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ClassTypeBloc, ClassTypeState>(
      listener: (context, state) {
        // Solo reaccionamos al resultado de lo que este cuadro envió.
        if (!_enviando) return;

        if (state is ClassTypeSuccess) {
          Navigator.of(context).pop();
        } else if (state is ClassTypeActionFailure) {
          setState(() {
            _enviando = false;
            _errorServidor = state.message;
          });
        }
      },
      child: AlertDialog(
        title: Text(
          _editando ? 'Editar tipo de clase' : 'Nuevo tipo de clase',
        ),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _nombreController,
                    enabled: !_enviando,
                    maxLength: _nombreMax,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del tipo de clase',
                      hintText: 'Ej. Crossfit',
                    ),
                    validator: (valor) {
                      final texto = valor?.trim() ?? '';
                      if (texto.isEmpty) {
                        return 'El nombre es obligatorio';
                      }
                      if (texto.length < _nombreMin) {
                        return 'El nombre debe tener al menos '
                            '$_nombreMin caracteres';
                      }
                      if (texto.length > _nombreMax) {
                        return 'El nombre no puede superar '
                            '$_nombreMax caracteres';
                      }
                      if (!RegExp(r'\p{L}', unicode: true).hasMatch(texto)) {
                        return 'El nombre debe incluir letras';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descripcionController,
                    enabled: !_enviando,
                    maxLines: 3,
                    maxLength: _descripcionMax,
                    decoration: const InputDecoration(
                      labelText: 'Descripción',
                      hintText: 'Describe brevemente en qué consiste la clase',
                    ),
                    validator: (valor) {
                      final texto = valor?.trim() ?? '';
                      if (texto.isEmpty) {
                        return 'La descripción es obligatoria';
                      }
                      if (texto.length < _descripcionMin) {
                        return 'La descripción debe tener al menos '
                            '$_descripcionMin caracteres';
                      }
                      if (texto.length > _descripcionMax) {
                        return 'La descripción no puede superar '
                            '$_descripcionMax caracteres';
                      }
                      return null;
                    },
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