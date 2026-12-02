
import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/sources/product_remote_data_source.dart';
import '../../data/sources/sale_remote_data_source.dart';
import '../widgets/sale_product_dialog.dart';
import '../widgets/sale_cart.dart';
import '../../../../core/utils/format_utils.dart';
import 'sale_history_page.dart';

class SalePage extends StatefulWidget {
  const SalePage({super.key});

  @override
  State<SalePage> createState() => _SalePageState();
}

class _SalePageState extends State<SalePage> {
  final ApiClient _apiClient = ApiClient();

  late final ProductRemoteDataSource _productDataSource;
  late final SaleRemoteDataSource _saleDataSource;

// Método de pago seleccionado
String _metodoPago = 'efectivo';

// Indica si estamos registrando una venta
bool _registrandoVenta = false;

  List<Map<String, dynamic>> _productos = [];

  // Búsqueda local dentro de los productos ya cargados.
  final TextEditingController _controladorBusqueda = TextEditingController();
  String _busqueda = '';

  // Productos seleccionados para la venta
  final List<Map<String, dynamic>> _carrito = [];

  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();

    _productDataSource = ProductRemoteDataSource(
      _apiClient,
    );

    _saleDataSource = SaleRemoteDataSource(
      _apiClient,
    );

    _cargarProductos();
  }

  // ==========================================
  // CONSULTAR PRODUCTOS
  // ==========================================

  Future<void> _cargarProductos() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final productos =
          await _productDataSource.obtenerProductos();

      if (!mounted) return;

      setState(() {
        _productos = productos
            .where((producto) => producto['activo'] == true)
            .toList();

        _cargando = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _cargando = false;
      });
    }
  }


  // ==========================================
  // SELECCIONAR PRODUCTO PARA UNA VENTA
  // ==========================================

  Future<void> _seleccionarProducto(
    Map<String, dynamic> producto,
  ) async {

    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) {
        return SaleProductDialog(
          producto: producto,
        );
      },
    );

    if (!mounted || resultado == null) {
      return;
    }

    
    
    final productoId = resultado['productoId'];
    final sku = resultado['varianteSku'];
    final cantidadNueva = resultado['cantidad'] as int;
    final stockDisponible =
        resultado['stockDisponible'] as int;

    final indiceExistente = _carrito.indexWhere(
      (item) =>
          item['productoId'] == productoId &&
          item['varianteSku'] == sku,
    );

    if (indiceExistente != -1) {
      final cantidadActual =
          _carrito[indiceExistente]['cantidad'] as int;

      final cantidadTotal = cantidadActual + cantidadNueva;

      if (cantidadTotal > stockDisponible) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'No puedes agregar $cantidadTotal unidades. '
              'Solo hay $stockDisponible disponibles.',
            ),
          ),
        );
        return;
      }

      setState(() {
        _carrito[indiceExistente]['cantidad'] =
            cantidadTotal;
      });
    } else {
      setState(() {
        _carrito.add(resultado);
      });
    }


    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Producto agregado al carrito',
        ),
      ),
    );

  }


  // ==========================================
  // ELIMINAR UN PRODUCTO DEL CARRITO
  // ==========================================

  void _eliminarDelCarrito(int index) {
    if (index < 0 || index >= _carrito.length) {
      return;
    }

    setState(() {
      _carrito.removeAt(index);
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Producto eliminado del carrito'),
      ),
    );
  }


  // ==========================================
  // CONFIRMAR REGISTRO DE VENTA
  // ==========================================

  Future<void> _confirmarVenta() async {
    if (_registrandoVenta || _carrito.isEmpty) {
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirmar venta'),
          content: Text(
            '¿Deseas registrar esta venta con '
            'el método de pago $_metodoPago?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Confirmar'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmar != true || _registrandoVenta) {
      return;
    }

    
    // ==========================================
    // ENVIAR LA VENTA AL BACKEND
    // ==========================================

    setState(() {
      _registrandoVenta = true;
    });

    try {
      final detalles = _carrito.map((producto) {
        final detalle = <String, dynamic>{
          'productoId': producto['productoId'],
          'cantidad': producto['cantidad'],
        };

        if (producto['varianteSku'] != null) {
          detalle['varianteSku'] = producto['varianteSku'];
        }

        return detalle;
      }).toList();

      final respuesta = await _saleDataSource.registrarVenta(
        metodoPago: _metodoPago,
        detalles: detalles,
      );

      if (!mounted) return;

      if (!respuesta.success) {
        throw Exception(
          respuesta.message.isNotEmpty
              ? respuesta.message
              : 'No se pudo registrar la venta.',
        );
      }

      // Limpiar carrito después de una respuesta exitosa
      setState(() {
        _carrito.clear();
        _metodoPago = 'efectivo';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Venta registrada correctamente'),
        ),
      );

      // Actualizar existencias consultadas desde MongoDB
      await _cargarProductos();

    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'No se pudo confirmar el resultado de la venta: $error. '
            'Si hubo un problema de conexión, comprueba el historial '
            'antes de volver a intentarlo.',
          ),
          duration: const Duration(seconds: 8),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _registrandoVenta = false;
        });
      }
    }

  }


  // ==========================================
  // LIBERAR RECURSOS
  // ==========================================

  @override
  void dispose() {
    _controladorBusqueda.dispose();
    _apiClient.dispose();
    super.dispose();
  }

  // ==========================================
  // CONSTRUIR INTERFAZ
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ventas',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Registra las ventas de productos del gimnasio.',
            style: TextStyle(
              color: AppColors.textSecondary,
            ),
          ),


const SizedBox(height: 12),

Align(
  alignment: Alignment.centerRight,
  child: OutlinedButton.icon(
    onPressed: () {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) =>
              const SaleHistoryPage(),
        ),
      );
    },
    icon: const Icon(Icons.history),
    label: const Text('Ver historial'),
  ),
),


          const SizedBox(height: 24),


          // ==========================================
          // SELECCIONAR MÉTODO DE PAGO
          // ==========================================

          SizedBox(
            width: 300,
            child: DropdownButtonFormField<String>(
              initialValue: _metodoPago,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Método de pago',
                prefixIcon: Icon(Icons.payments_outlined),
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'efectivo',
                  child: Text('Efectivo'),
                ),
                DropdownMenuItem(
                  value: 'sinpe',
                  child: Text('SINPE'),
                ),
                DropdownMenuItem(
                  value: 'tarjeta',
                  child: Text('Tarjeta'),
                ),
              ],
              onChanged: (valor) {
                if (valor == null || _registrandoVenta) {
                  return;
                }

                setState(() {
                  _metodoPago = valor;
                });
              },
            ),
          ),

          const SizedBox(height: 16),

          
// Buscador visible para localizar productos durante la venta.
          TextField(
            controller: _controladorBusqueda,
            onChanged: (texto) {
              setState(() {
                _busqueda = texto;
              });
            },
            decoration: InputDecoration(
              labelText: 'Buscar producto',
              hintText: 'Escribe el nombre del producto',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _busqueda.isNotEmpty
                  ? IconButton(
                      tooltip: 'Limpiar búsqueda',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _controladorBusqueda.clear();
                        setState(() {
                          _busqueda = '';
                        });
                      },
                    )
                  : null,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),

          Expanded(
  child: LayoutBuilder(
    builder: (context, constraints) {
      final esPantallaAncha =
          constraints.maxWidth >= 850;

      final listaProductos = _construirContenido();

      final carrito = SaleCart(
        productos: _carrito,
        onEliminar: _eliminarDelCarrito,
      );

      if (esPantallaAncha) {
        return Row(
          children: [
            Expanded(
              flex: 3,
              child: listaProductos,
            ),
            const SizedBox(width: 24),
            Expanded(
              flex: 2,
              child: carrito,
            ),
          ],
        );
      }

      return Column(
        children: [
          Expanded(
            flex: 3,
            child: listaProductos,
          ),
          const Divider(),
          Expanded(
            flex: 2,
            child: carrito,
          ),
        ],
      );
    },
  ),
),


          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _carrito.isEmpty || _registrandoVenta
                  ? null
                  : _confirmarVenta,
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Confirmar venta'),
            ),
          ),


        ],
      ),
    );
  }

  Widget _construirContenido() {
    if (_cargando) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              size: 48,
            ),
            const SizedBox(height: 12),
            Text(
              'No se pudieron cargar los productos.\n$_error',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _cargarProductos,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    if (_productos.isEmpty) {
      return const Center(
        child: Text(
          'No hay productos activos disponibles.',
        ),
      );
    }

    final termino = _busqueda.trim().toLowerCase();
    final productosFiltrados = _productos.where((producto) {
      final nombre = (producto['nombre'] ?? '').toString().toLowerCase();
      return nombre.contains(termino);
    }).toList();

    if (productosFiltrados.isEmpty) {
      return const Center(
        child: Text('No se encontraron productos con ese nombre.'),
      );
    }

    return ListView.builder(
      itemCount: productosFiltrados.length,
      itemBuilder: (context, index) {
        final producto = productosFiltrados[index];

        return Card(
           child: ListTile(
                onTap: () {
            _seleccionarProducto(producto);
          },
            leading: const Icon(
              Icons.inventory_2_outlined,
              color: AppColors.primary,
            ),
            title: Text(
              producto['nombre']?.toString() ?? 'Sin nombre',
            ),
            subtitle: Text(
              producto['manejaVariantes'] == true
                  ? 'Varias presentaciones — Selecciona una variante para ver su precio'
                  : 'Precio: ${FormatUtils.formatearColones(producto['precio'])}',
            ),
            trailing: const Icon(
              Icons.chevron_right,
            ),
          ),
        );
      },
    );
  }
}
