
import 'package:flutter/material.dart';

class ProductForm extends StatefulWidget {
  final Map<String, dynamic>? producto;
  final List<Map<String, dynamic>> categorias;

  const ProductForm({
    super.key,
    this.producto,
    required this.categorias,
  });

  @override
  State<ProductForm> createState() => _ProductFormState();
}

// Controladores de cada variante

class _VarianteControllers {
  final TextEditingController sku;
  final TextEditingController nombreVariante;
  final TextEditingController precio;
  final TextEditingController stock;

  _VarianteControllers({
    String skuInicial = '',
    String nombreVarianteInicial = '',
    String precioInicial = '',
    String stockInicial = '0',
  })  : sku = TextEditingController(text: skuInicial),
        nombreVariante = TextEditingController(
          text: nombreVarianteInicial,
        ),
        precio = TextEditingController(text: precioInicial),
        stock = TextEditingController(text: stockInicial);

  void dispose() {
    sku.dispose();
    nombreVariante.dispose();
    precio.dispose();
    stock.dispose();
  }
}


class _ProductFormState extends State<ProductForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nombreController;
  late final TextEditingController _descripcionController;
  late final TextEditingController _precioController;
  late final TextEditingController _stockController;

  final List<_VarianteControllers> _variantes = [];

  String? _categoriaId;
  bool _manejaVariantes = false;

  bool get _editando => widget.producto != null;

  @override
  void initState() {
    super.initState();

    final producto = widget.producto;

    _nombreController = TextEditingController(
      text: producto?['nombre']?.toString() ?? '',
    );

    _descripcionController = TextEditingController(
      text: producto?['descripcion']?.toString() ?? '',
    );

    _precioController = TextEditingController(
      text: producto?['precio']?.toString() ?? '',
    );

    _stockController = TextEditingController(
      text: producto?['stock']?.toString() ?? '0',
    );

    _categoriaId = producto?['categoriaId']?.toString();

    _manejaVariantes = producto?['manejaVariantes'] == true;

    if (_manejaVariantes) {
      final variantes = producto?['variantes'];

      if (variantes is List) {
        for (final variante in variantes) {
          _variantes.add(
           _VarianteControllers(
            skuInicial: variante['sku']?.toString() ?? '',
            nombreVarianteInicial:
                variante['nombreVariante']?.toString() ?? '',
            precioInicial: variante['precio']?.toString() ?? '',
            stockInicial: variante['stock']?.toString() ?? '0',
          ),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _descripcionController.dispose();
    _precioController.dispose();
    _stockController.dispose();

    for (final variante in _variantes) {
      variante.dispose();
    }

    super.dispose();
  }

  // ==========================================
  // AGREGAR VARIANTE
  // ==========================================

  void _agregarVariante() {
    setState(() {
      _variantes.add(_VarianteControllers());
    });
  }

  // ==========================================
  // ELIMINAR VARIANTE DEL FORMULARIO
  // ==========================================

  void _eliminarVariante(int index) {
    setState(() {
      final variante = _variantes.removeAt(index);

      // Liberar controladores después de actualizar la interfaz
      WidgetsBinding.instance.addPostFrameCallback((_) {
        variante.dispose();
      });
    });
  }

  // ==========================================
  // VALIDAR CANTIDADES
  // ==========================================

  String? _validarStock(String? valor) {
    final numero = int.tryParse(valor?.trim() ?? '');

    if (numero == null || numero < 0 ||
        numero > 9007199254740991) {
      return 'Ingrese un entero válido mayor o igual a cero';
    }

    return null;
  }

  // ==========================================
  // GUARDAR FORMULARIO
  // ==========================================

  void _guardar() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_categoriaId == null) {
      return;
    }

    final datos = <String, dynamic>{
      'nombre': _nombreController.text.trim(),
      'descripcion': _descripcionController.text.trim(),
      'categoriaId': _categoriaId,
      'manejaVariantes': _manejaVariantes,
    };

    if (_manejaVariantes) {
      if (_variantes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Debe agregar al menos una variante'),
          ),
        );
        return;
      }

      final skus = <String>{};

      for (final variante in _variantes) {
        final sku = variante.sku.text.trim();

        if (!skus.add(sku)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No se permiten SKU duplicados'),
            ),
          );
          return;
        }
      }

      datos['variantes'] = _variantes.map((variante) {
      return {
        'sku': variante.sku.text.trim(),
        'nombreVariante': variante.nombreVariante.text.trim(),
        'precio': variante.precio.text.trim(),
        'stock': int.parse(variante.stock.text.trim()),
      };
    }).toList();
    } else {
      datos['precio'] = _precioController.text.trim();
      datos['stock'] = int.parse(_stockController.text.trim());
    }

    Navigator.pop(context, datos);
  }

  // ==========================================
  // CONSTRUIR FORMULARIO
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final categoriasDisponibles = widget.categorias.where((categoria) {
      return categoria['activo'] == true ||
          categoria['_id']?.toString() == _categoriaId;
    }).toList();

    return AlertDialog(
      title: Text(
        _editando ? 'Editar producto' : 'Nuevo producto',
      ),

      content: SizedBox(
        width: 560,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // NOMBRE
                  TextFormField(
                    controller: _nombreController,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del producto',
                      hintText: 'Ej. Bebida deportiva',
                    ),
                    validator: (valor) {
                      if (valor == null || valor.trim().isEmpty) {
                        return 'El nombre es obligatorio';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 12),

                  // DESCRIPCIÓN
                  TextFormField(
                    controller: _descripcionController,
                    maxLines: 2,
                    maxLength: 300,
                    decoration: const InputDecoration(
                      labelText: 'Descripción',
                      hintText: 'Descripción opcional',
                    ),
                  ),

                  const SizedBox(height: 12),

                  // CATEGORÍA
                  DropdownButtonFormField<String>(
                    initialValue: _categoriaId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Categoría',
                    ),
                    items: categoriasDisponibles.map((categoria) {
                      return DropdownMenuItem<String>(
                        value: categoria['_id'].toString(),
                        child: Text(
                          categoria['nombre']?.toString() ?? '',
                        ),
                      );
                    }).toList(),
                    onChanged: (valor) {
                      setState(() {
                        _categoriaId = valor;
                      });
                    },
                    validator: (valor) {
                      if (valor == null) {
                        return 'Seleccione una categoría';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  
                  // ==========================================
                  // PRECIO GENERAL (SOLO PRODUCTOS SIMPLES)
                  // ==========================================

                  if (!_manejaVariantes) ...[
                    TextFormField(
                      controller: _precioController,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Precio del producto',
                        prefixText: '₡ ',
                        hintText: 'Ej. 4500.00',
                      ),
                      validator: (valor) {
                        final texto = valor?.trim() ?? '';

                        if (!RegExp(r'^\d+(\.\d{1,2})?$')
                            .hasMatch(texto)) {
                          return 'Ingrese un precio válido con máximo 2 decimales';
                        }

                        if ((num.tryParse(texto) ?? 0) <= 0) {
                          return 'El precio debe ser mayor que cero';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 20),
                  ],


                  // TIPO DE PRODUCTO
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Maneja variantes'),
                    subtitle: const Text(
                      'Ej. tallas, sabores, tamaños o niveles de resistencia',
                    ),
                    value: _manejaVariantes,
                    onChanged: _editando
                        ? null
                        : (valor) {
                            setState(() {
                              _manejaVariantes = valor;

                              if (valor && _variantes.isEmpty) {
                                _variantes.add(_VarianteControllers());
                              }
                            });
                          },
                  ),

                  const SizedBox(height: 12),

                  if (!_manejaVariantes)

                    // STOCK GENERAL
                    TextFormField(
                      controller: _stockController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Stock disponible',
                      ),
                      validator: _validarStock,
                    ),

                  if (_manejaVariantes) ...[
                    const Divider(height: 30),

                    const Text(
                      'Variantes del producto',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),

                    const SizedBox(height: 12),

                    for (int i = 0; i < _variantes.length; i++)
                      _construirVariante(i),

                    const SizedBox(height: 12),

                    OutlinedButton.icon(
                      onPressed: _agregarVariante,
                      icon: const Icon(Icons.add),
                      label: const Text('Agregar variante'),
                    ),
                  ],
                ],
              ),
            ),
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
            _editando ? 'Guardar cambios' : 'Guardar producto',
          ),
        ),
      ],
    );
  }

  
  // ==========================================
  // CAMPOS DE CADA VARIANTE
  // ==========================================

  Widget _construirVariante(int index) {
    final variante = _variantes[index];

    return Card(
      key: ObjectKey(variante),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Variante ${index + 1}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Quitar variante',
                  onPressed: () => _eliminarVariante(index),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),

            // SKU
            TextFormField(
              controller: variante.sku,
              decoration: const InputDecoration(
                labelText: 'SKU',
                hintText: 'Ej. BANDA-LIGERA',
              ),
              validator: (valor) {
                if (valor == null || valor.trim().isEmpty) {
                  return 'El SKU es obligatorio';
                }
                return null;
              },
            ),

            const SizedBox(height: 10),

            // NOMBRE DE LA VARIANTE
            TextFormField(
              controller: variante.nombreVariante,
              decoration: const InputDecoration(
                labelText: 'Nombre de la variante',
                hintText: 'Ej. Resistencia ligera, 500 ml, Talla M',
              ),
              validator: (valor) {
                if (valor == null || valor.trim().isEmpty) {
                  return 'El nombre de la variante es obligatorio';
                }
                return null;
              },
            ),

            const SizedBox(height: 10),

            // PRECIO DE LA VARIANTE
            TextFormField(
              controller: variante.precio,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Precio de la variante',
                prefixText: '₡ ',
                hintText: 'Ej. 2500.00',
              ),
              validator: (valor) {
                final texto = valor?.trim() ?? '';

                if (!RegExp(r'^\d+(\.\d{1,2})?$')
                    .hasMatch(texto)) {
                  return 'Ingrese un precio válido con máximo 2 decimales';
                }

                if ((num.tryParse(texto) ?? 0) <= 0) {
                  return 'El precio debe ser mayor que cero';
                }

                return null;
              },
            ),

            const SizedBox(height: 10),

            // STOCK DE LA VARIANTE
            TextFormField(
              controller: variante.stock,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Stock de la variante',
              ),
              validator: _validarStock,
            ),
          ],
        ),
      ),
    );
  }

}
