
import 'package:flutter/material.dart';

import '../../../../core/utils/format_utils.dart';

// ==========================================
// DIÁLOGO PARA SELECCIONAR UN PRODUCTO
// ==========================================

class SaleProductDialog extends StatefulWidget {
  final Map<String, dynamic> producto;

  const SaleProductDialog({
    super.key,
    required this.producto,
  });

  @override
  State<SaleProductDialog> createState() =>
      _SaleProductDialogState();
}

class _SaleProductDialogState
    extends State<SaleProductDialog> {

  final _formKey = GlobalKey<FormState>();

  final _cantidadController = TextEditingController(
    text: '1',
  );

  String? _skuSeleccionado;

  // ==========================================
  // DATOS DEL PRODUCTO
  // ==========================================

  bool get _manejaVariantes =>
      widget.producto['manejaVariantes'] == true;

  List<Map<String, dynamic>> get _variantes {
    final datos = widget.producto['variantes'];

    if (datos is! List) return [];

    return datos
        .whereType<Map<String, dynamic>>()
        .toList();
  }

  Map<String, dynamic>? get _varianteSeleccionada {
    if (_skuSeleccionado == null) return null;

    for (final variante in _variantes) {
      if (variante['sku'] == _skuSeleccionado) {
        return variante;
      }
    }

    return null;
  }

  int get _stockDisponible {
    if (_manejaVariantes) {
      return _varianteSeleccionada?['stock'] as int? ?? 0;
    }

    return widget.producto['stock'] as int? ?? 0;
  }

  // ==========================================
  // CALCULAR SUBTOTAL
  // ==========================================

  String _calcularSubtotal() {
    final precio = widget.producto['precio']
        .toString();

    final cantidad =
        int.tryParse(_cantidadController.text) ?? 0;

    if (cantidad < 1) {
      return FormatUtils.formatearColones('0');
    }

    final partes = precio.split('.');

    final entero = BigInt.tryParse(partes[0]) ?? BigInt.zero;

    final decimal = partes.length > 1
        ? partes[1].padRight(2, '0').substring(0, 2)
        : '00';

    final centimos = entero * BigInt.from(100) +
        (BigInt.tryParse(decimal) ?? BigInt.zero);

    final subtotal = centimos * BigInt.from(cantidad);

    final subtotalTexto =
        '${subtotal ~/ BigInt.from(100)}.'
        '${(subtotal % BigInt.from(100)).toString().padLeft(2, '0')}';

    return FormatUtils.formatearColones(subtotalTexto);
  }

  // ==========================================
  // AGREGAR PRODUCTO
  // ==========================================

  void _agregarProducto() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final cantidad = int.parse(
      _cantidadController.text,
    );

    if (_manejaVariantes &&
        _varianteSeleccionada == null) {
      return;
    }

    Navigator.of(context).pop({
      'productoId': widget.producto['_id'],
      'nombreProducto': widget.producto['nombre'],
      'precioUnitario': widget.producto['precio'],
      'cantidad': cantidad,
      'varianteSku': _manejaVariantes
          ? _skuSeleccionado
          : null,
      'stockDisponible': _stockDisponible,
    });
  }

  @override
  void dispose() {
    _cantidadController.dispose();
    super.dispose();
  }

  // ==========================================
  // CONSTRUIR FORMULARIO
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final nombre = widget.producto['nombre']
        ?.toString() ?? 'Producto';

    final precio = FormatUtils.formatearColones(
      widget.producto['precio'],
    );

    return AlertDialog(
      title: const Text('Agregar producto'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  nombre,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                Text('Precio unitario: $precio'),

                const SizedBox(height: 24),

                // ==================================
                // SELECCIONAR VARIANTE
                // ==================================

                if (_manejaVariantes) ...[
                  DropdownButtonFormField<String>(
                    initialValue: _skuSeleccionado,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Talla',
                      border: OutlineInputBorder(),
                    ),
                    items: _variantes.map((variante) {
                      final sku =
                          variante['sku'].toString();

                      final talla =
                          variante['talla'].toString();

                      final stock =
                          variante['stock'] as int? ?? 0;

                      return DropdownMenuItem<String>(
                        value: sku,
                        enabled: stock > 0,
                        child: Text(
                          '$talla — $stock disponibles',
                        ),
                      );
                    }).toList(),
                    onChanged: (sku) {
                      setState(() {
                        _skuSeleccionado = sku;
                      });

                      _formKey.currentState?.validate();
                    },
                    validator: (sku) {
                      if (sku == null) {
                        return 'Selecciona una talla';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),
                ],

                // ==================================
                // CANTIDAD
                // ==================================

                TextFormField(
                  controller: _cantidadController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Cantidad',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) {
                    setState(() {});
                  },
                  validator: (valor) {
                    final cantidad = int.tryParse(
                      valor?.trim() ?? '',
                    );

                    if (cantidad == null ||
                        cantidad < 1) {
                      return 'Ingresa una cantidad válida';
                    }

                    if (_manejaVariantes &&
                        _skuSeleccionado == null) {
                      return 'Selecciona primero una talla';
                    }

                    if (cantidad > _stockDisponible) {
                      return 'Solo hay $_stockDisponible unidades disponibles';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),

                Text(
                  'Stock disponible: $_stockDisponible',
                ),

                const SizedBox(height: 24),

                const Divider(),

                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Subtotal:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      _calcularSubtotal(),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _agregarProducto,
          icon: const Icon(Icons.add_shopping_cart),
          label: const Text('Agregar'),
        ),
      ],
    );
  }
}
