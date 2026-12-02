
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../data/sources/product_remote_data_source.dart';
import '../../data/sources/product_category_remote_data_source.dart';
import '../widgets/product_form.dart';
import '../../../../core/utils/format_utils.dart';

class ProductPage extends StatefulWidget {
  const ProductPage({super.key});

  @override
  State<ProductPage> createState() => _ProductPageState();
}

class _ProductPageState extends State<ProductPage> {

  // Cliente HTTP compartido
  final ApiClient _apiClient = ApiClient();

  late final ProductRemoteDataSource _dataSource =
      ProductRemoteDataSource(_apiClient);

  // Productos obtenidos desde MongoDB
  List<Map<String, dynamic>> _productos = [];
  String _busqueda = '';

  bool _cargando = true;
  String? _error;


  @override
  void initState() {
    super.initState();
    _cargarProductos();
  }


  // ==========================================
  // CONSULTAR PRODUCTOS
  // ==========================================

  Future<void> _cargarProductos() async {

    try {

      final productos = await _dataSource.obtenerProductos();

      if (!mounted) return;

      setState(() {
        _productos = productos;
        _cargando = false;
        _error = null;
      });

    } catch (error) {

      if (!mounted) return;

      setState(() {
        _cargando = false;
        _error = error.toString();
      });

    }
  }

  // ==========================================
  // CREAR NUEVO PRODUCTO
  // ==========================================

  Future<void> _nuevoProducto() async {
    try {
      // Consultar categorías desde nuestra API
      final categoriasSource =
          ProductCategoryRemoteDataSource(_apiClient);

      final categorias = await categoriasSource.obtenerCategorias();

      if (!mounted) return;

      // Abrir formulario
      final datos = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) => ProductForm(
          categorias: categorias,
        ),
      );

      // No hacer nada si se cancela
      if (datos == null || !mounted) return;

      // Enviar el producto a Express
      await _dataSource.crearProducto(datos: datos);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Producto creado correctamente'),
        ),
      );

      // Actualizar listado desde MongoDB
      await _cargarProductos();

    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }


  // ==========================================
  // EDITAR PRODUCTO
  // ==========================================

  Future<void> _editarProducto(
    Map<String, dynamic> producto,
  ) async {

    try {

      // Consultar las categorías disponibles
      final categoriasSource =
          ProductCategoryRemoteDataSource(_apiClient);

      final categorias = await categoriasSource.obtenerCategorias();

      if (!mounted) return;

      // Abrir el formulario con los datos actuales
      final datos = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (context) => ProductForm(
          producto: producto,
          categorias: categorias,
        ),
      );

      // Si se cancela, no modificar nada
      if (datos == null || !mounted) return;

      // Enviar los cambios a Express
      await _dataSource.actualizarProducto(
        id: producto['_id'].toString(),
        datos: datos,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Producto actualizado correctamente'),
        ),
      );

      // Actualizar la lista desde MongoDB
      await _cargarProductos();

    } catch (error) {

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: AppColors.error,
        ),
      );

    }
  }

  // ==========================================
  // ACTIVAR O DESACTIVAR PRODUCTO
  // ==========================================

  Future<void> _cambiarEstadoProducto(
    Map<String, dynamic> producto,
  ) async {

    final bool estadoActual = producto['activo'] == true;
    final bool nuevoEstado = !estadoActual;

    try {

      await _dataSource.cambiarEstadoProducto(
        id: producto['_id'].toString(),
        activo: nuevoEstado,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nuevoEstado
                ? 'Producto activado correctamente'
                : 'Producto desactivado correctamente',
          ),
        ),
      );

      await _cargarProductos();

    } catch (error) {

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: AppColors.error,
        ),
      );

    }
  }


  // ==========================================
  // ELIMINAR PRODUCTO DEFINITIVAMENTE
  // ==========================================

  Future<void> _eliminarProducto(
    Map<String, dynamic> producto,
  ) async {

    final nombre = producto['nombre']?.toString() ?? '';
    final id = producto['_id']?.toString() ?? '';

    // Solicitar confirmación antes de eliminar
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar producto'),
        
        content: Text(
          '¿Deseas eliminar el producto "$nombre"?\n\n'
          'El producto desaparecerá definitivamente '
          'del inventario.\n\n'
          'Esta acción no se puede deshacer.',
        ),

        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Cancelar'),
          ),

          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    // No eliminar si se cancela
    if (confirmar != true || !mounted) return;

    try {

      // Solicitar eliminación definitiva a Express
      await _dataSource.eliminarProducto(id: id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Producto eliminado correctamente'),
        ),
      );

      // Consultar nuevamente los productos
      await _cargarProductos();

    } catch (error) {

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: AppColors.error,
        ),
      );

    }
  }


  @override
  void dispose() {
    _apiClient.dispose();
    super.dispose();
  }


  // ==========================================
  // CONSTRUIR PANTALLA
  // ==========================================

  @override
  Widget build(BuildContext context) {

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [

          const Text(
            'Productos',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Administra los productos y sus existencias.',
            style: TextStyle(
              color: AppColors.textSecondary,
            ),
          ),

          
          const SizedBox(height: 25),

          ElevatedButton.icon(
            onPressed: _nuevoProducto,
            icon: const Icon(Icons.add),
            label: const Text('Nuevo producto'),
          ),

          
          const SizedBox(height: 20),

          TextField(
            decoration: const InputDecoration(
              labelText: 'Buscar productos',
              hintText: 'Nombre, descripción o SKU',
              prefixIcon: Icon(Icons.search),
            ),
            onChanged: (valor) {
              setState(() {
                _busqueda = valor.trim().toLowerCase();
              });
            },
          ),

          const SizedBox(height: 20),

          Expanded(
            child: _construirListado(),
          ),



        ],
      ),
    );
  }


  // ==========================================
  // LISTADO DE PRODUCTOS
  // ==========================================

  Widget _construirListado() {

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
              color: AppColors.error,
              size: 45,
            ),

            const SizedBox(height: 12),

            const Text(
              'No se pudieron cargar los productos.',
            ),

            const SizedBox(height: 12),

            Text(
              _error!,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 16),

            ElevatedButton(
              onPressed: () {
                setState(() {
                  _cargando = true;
                  _error = null;
                });

                _cargarProductos();
              },
              child: const Text('Reintentar'),
            ),

          ],
        ),
      );
    }

    if (_productos.isEmpty) {
      return const Center(
        child: Text(
          'Todavía no hay productos registrados.',
          style: TextStyle(
            color: AppColors.textSecondary,
          ),
        ),
      );
    }


final productosFiltrados = _productos.where((producto) {
  if (_busqueda.isEmpty) return true;

  final nombre =
      producto['nombre']?.toString().toLowerCase() ?? '';

  final descripcion =
      producto['descripcion']?.toString().toLowerCase() ?? '';

  final variantes = producto['variantes'];

  final coincideSku = variantes is List &&
      variantes.any((variante) {
        if (variante is! Map) return false;

        final sku =
            variante['sku']?.toString().toLowerCase() ?? '';

        return sku.contains(_busqueda);
      });

  return nombre.contains(_busqueda) ||
      descripcion.contains(_busqueda) ||
      coincideSku;
}).toList();

if (productosFiltrados.isEmpty) {
  return const Center(
    child: Text(
      'No se encontraron productos con esa búsqueda.',
    ),
  );
}


    return ListView.separated(
      itemCount: productosFiltrados.length,
      separatorBuilder: (context, index) =>
          const SizedBox(height: 15),
      itemBuilder: (context, index) {

        final producto = productosFiltrados[index];

        return _productoCard(producto);
      },
    );
  }


  // ==========================================
  // TARJETA DE PRODUCTO
  // ==========================================

  Widget _productoCard(Map<String, dynamic> producto) {

    final nombre = producto['nombre']?.toString() ?? '';
    final descripcion = producto['descripcion']?.toString() ?? '';
    
    final activo = producto['activo'] == true;
    final manejaVariantes = producto['manejaVariantes'] == true;

    String informacionPrecios;

    if (manejaVariantes) {
      final variantes = producto['variantes'] as List? ?? [];

      if (variantes.isEmpty) {
        informacionPrecios = 'Sin variantes registradas';
      } else {
        informacionPrecios = variantes.map((variante) {
          final nombreVariante =
              variante['nombreVariante']?.toString() ?? '';

          final precio = FormatUtils.formatearColones(
            variante['precio'],
          );

          final stock = variante['stock']?.toString() ?? '0';

          return '$nombreVariante — $precio — Stock: $stock';
        }).join('\n');
      }
    } else {
      final precio = FormatUtils.formatearColones(
        producto['precio'],
      );

      final stock = producto['stock']?.toString() ?? '0';

      informacionPrecios = 'Precio: $precio — Stock: $stock';
    }


    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Row(
              children: [

                Expanded(
                  child: Text(
                    nombre,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                Chip(
                  
                  label: Text(activo ? 'Activo' : 'Inactivo'),
                  backgroundColor: activo
                      ? Colors.green.shade100
                      : Colors.grey.shade200,
                ),


                const SizedBox(width: 12),

                IconButton(
                  tooltip: 'Editar producto',
                  onPressed: () => _editarProducto(producto),
                  icon: const Icon(Icons.edit_outlined),
                ),

                IconButton(
                  tooltip: activo ? 'Desactivar producto' : 'Activar producto',
                  onPressed: () => _cambiarEstadoProducto(producto),
                  icon: const Icon(Icons.power_settings_new),
                ),

                IconButton(
                  tooltip: 'Eliminar producto',
                  onPressed: () => _eliminarProducto(producto),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                  ),
                ),

              ],
            ),

            const SizedBox(height: 10),

            Text(
              descripcion,
              style: const TextStyle(
                color: AppColors.textSecondary,
              ),
            ),

            const SizedBox(height: 12),

            
            
            // Mostrar precios y existencias del producto
            Text(
              informacionPrecios,
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
                height: 1.6,
              ),
            ),


          ],
        ),
      ),
    );
  }
}
