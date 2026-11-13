
import 'package:flutter/material.dart';

class ProductCategoryForm extends StatefulWidget {
  final Map<String, dynamic>? categoria;

  const ProductCategoryForm({
    super.key,
    this.categoria,
  });

  @override
  State<ProductCategoryForm> createState() =>
      _ProductCategoryFormState();
}

class _ProductCategoryFormState
    extends State<ProductCategoryForm> {

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nombreController;
  late final TextEditingController _descripcionController;

  // Determinar si estamos creando o editando
  bool get _editando => widget.categoria != null;

  @override
  void initState() {
    super.initState();

    // Cargar los datos existentes al editar
    _nombreController = TextEditingController(
      text: widget.categoria?['nombre']?.toString() ?? '',
    );

    _descripcionController = TextEditingController(
      text: widget.categoria?['descripcion']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    Navigator.pop(context, {
      'nombre': _nombreController.text.trim(),
      'descripcion': _descripcionController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        _editando ? 'Editar categoría' : 'Nueva categoría',
      ),

      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nombreController,
                maxLength: 100,
                decoration: const InputDecoration(
                  labelText: 'Nombre de la categoría',
                  hintText: 'Ej. Accesorios deportivos',
                ),
                validator: (valor) {
                  if (valor == null || valor.trim().isEmpty) {
                    return 'El nombre es obligatorio';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),

              TextFormField(
                controller: _descripcionController,
                maxLines: 3,
                maxLength: 300,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  hintText: 'Descripción opcional',
                ),
              ),
            ],
          ),
        ),
      ),

      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),

        ElevatedButton(
          onPressed: _guardar,
          child: Text(
            _editando
                ? 'Guardar cambios'
                : 'Guardar categoría',
          ),
        ),
      ],
    );
  }
}
