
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

class _SaleProductDialogState extends State<SaleProductDialog> {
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

    return datos.whereType<Map<String, dynamic>>().toList();
  }

  // ==========================================
  // VARIANTE SELECCIONADA
  // ==========================================

  Map<String, dynamic>? get _varianteSeleccionada {
    if (_skuSeleccionado == null) return null;

    for (final variante in _variantes) {
      if (variante['sku'] == _skuSeleccionado) {
        return variante;
      }
    }

    return null;
  }

  // ==========================================
  // PRECIO DEL PRODUCTO O VARIANTE
  // ==========================================

  String? get _precioSeleccionado {
    if (_manejaVariantes) {
      return _varianteSeleccionada?['precio']?.toString();
    }

    return widget.producto['precio']?.toString();
  }

  // ==========================================
  // STOCK DISPONIBLE
  // ==========================================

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
    final precio = _precioSeleccionado;

    // Si todavía no se ha seleccionado una variante,
    // no existe un precio que podamos calcular.
    if (precio == null) {
      return FormatUtils.formatearColones('0');
    }

    final cantidad =
        int.tryParse(_cantidadController.text.trim()) ?? 0;

    if (cantidad < 1) {
      return FormatUtils.formatearColones('0');
    }

    // Validar formato decimal antes de realizar operaciones
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(precio)) {
      return FormatUtils.formatearColones('0');
    }

    final partes = precio.split('.');

    final entero = BigInt.tryParse(partes[0]) ?? BigInt.zero;

    final decimal = partes.length > 1
        ? partes[1].padRight(2, '0')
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
  // AGREGAR PRODUCTO AL CARRITO
  // ==========================================

  void _agregarProducto() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final cantidad = int.parse(
      _cantidadController.text.trim(),
    );

    // Un producto con variantes necesita una selección.
    if (_manejaVariantes && _varianteSeleccionada == null) {
      return;
    }

    final precio = _precioSeleccionado;

    if (precio == null ||
        !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(precio) ||
        (num.tryParse(precio) ?? 0) <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No se encontró un precio válido para este producto',
          ),
        ),
      );
      return;
    }

    // Mantener la estructura que utiliza el carrito.
    Navigator.of(context).pop({
      'productoId': widget.producto['_id'],
      'nombreProducto': widget.producto['nombre'],
      'precioUnitario': precio,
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
    final nombre =
        widget.producto['nombre']?.toString() ?? 'Producto';

    final precio = _precioSeleccionado;

    final precioFormateado = precio != null
        ? FormatUtils.formatearColones(precio)
        : 'Seleccione una variante';

    return AlertDialog(
      title: const Text('Agregar producto'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ==================================
                // NOMBRE DEL PRODUCTO
                // ==================================

                Text(
                  nombre,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                // ==================================
                // PRECIO UNITARIO
                // ==================================

                Text(
                  'Precio unitario: $precioFormateado',
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                  ),
                ),

                const SizedBox(height: 24),

                // ==================================
                // SELECCIONAR VARIANTE
                // ==================================

                if (_manejaVariantes) ...[
                  DropdownButtonFormField<String>(
                    initialValue: _skuSeleccionado,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Variante',
                      border: OutlineInputBorder(),
                    ),

                    items: _variantes.map((variante) {
                      final sku =
                          variante['sku']?.toString() ?? '';

                      final nombreVariante =
                          variante['nombreVariante']
                                  ?.toString() ??
                              '';

                      final precioVariante =
                          FormatUtils.formatearColones(
                        variante['precio'],
                      );

                      final stock =
                          variante['stock'] as int? ?? 0;

                      return DropdownMenuItem<String>(
                        value: sku,
                        enabled: stock > 0,
                        child: Text(
                          '$nombreVariante — '
                          '$precioVariante — '
                          '$stock disponibles',
                          overflow: TextOverflow.ellipsis,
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
                        return 'Selecciona una variante';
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

                    if (cantidad == null || cantidad < 1) {
                      return 'Ingresa una cantidad válida';
                    }

                    if (_manejaVariantes &&
                        _skuSeleccionado == null) {
                      return 'Selecciona primero una variante';
                    }

                    if (cantidad > _stockDisponible) {
                      return 'Solo hay $_stockDisponible '
                          'unidades disponibles';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // ==================================
                // EXISTENCIAS DISPONIBLES
                // ==================================

                Text(
                  'Stock disponible: $_stockDisponible',
                ),

                const SizedBox(height: 24),

                const Divider(),

                // ==================================
                // SUBTOTAL
                // ==================================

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

      // ==========================================
      // BOTONES
      // ==========================================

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
