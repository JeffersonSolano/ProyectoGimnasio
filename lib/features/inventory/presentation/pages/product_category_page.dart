
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/network/api_client.dart';
import '../../data/sources/product_category_remote_data_source.dart';
import '../widgets/product_category_form.dart';

class ProductCategoryPage extends StatefulWidget {
  const ProductCategoryPage({super.key});

  @override
  State<ProductCategoryPage> createState() =>
      _ProductCategoryPageState();
}

class _ProductCategoryPageState extends State<ProductCategoryPage> {
  // Cliente HTTP compartido
  final ApiClient _apiClient = ApiClient();

  late final ProductCategoryRemoteDataSource _dataSource =
      ProductCategoryRemoteDataSource(_apiClient);

  // Datos obtenidos desde nuestra API
  List<Map<String, dynamic>> _categorias = [];

  // Estados de carga y error
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargarCategorias();
  }

  // Consultar las categorías desde Express
  Future<void> _cargarCategorias() async {
    try {
      final categorias = await _dataSource.obtenerCategorias();

      if (!mounted) return;

      setState(() {
        _categorias = categorias;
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

  @override
  void dispose() {
    _apiClient.dispose();
    super.dispose();
  }


  // Mostrar formulario y guardar una categoría
  Future<void> _nuevaCategoria() async {
    final datos = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => const ProductCategoryForm(),
    );

    // Si se cancela el formulario, no hacemos nada
    if (datos == null || !mounted) return;

    try {
      // Enviar los datos a nuestra API
      await _dataSource.crearCategoria(
        nombre: datos['nombre'] ?? '',
        descripcion: datos['descripcion'],
      );

      if (!mounted) return;

      // Mostrar confirmación
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Categoría creada correctamente'),
        ),
      );

      // Actualizar la lista desde MongoDB
      await _cargarCategorias();

    } catch (error) {
      if (!mounted) return;

      // Mostrar el error sin cerrar la pantalla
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


  // Editar una categoría existente
  Future<void> _editarCategoria(
    Map<String, dynamic> categoria,
  ) async {
    // Abrir el formulario con los datos actuales
    final datos = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => ProductCategoryForm(
        categoria: categoria,
      ),
    );

    // Si se cancela, no modificamos nada
    if (datos == null || !mounted) return;

    try {
      // Enviar la actualización a Express
      await _dataSource.actualizarCategoria(
        id: categoria['_id'].toString(),
        nombre: datos['nombre'] ?? '',
        descripcion: datos['descripcion'],
      );

      if (!mounted) return;

      // Mostrar confirmación
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Categoría actualizada correctamente'),
        ),
      );

      // Consultar nuevamente las categorías
      await _cargarCategorias();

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

  // Activar o desactivar una categoría
  Future<void> _cambiarEstadoCategoria(
    Map<String, dynamic> categoria,
  ) async {
    final bool estadoActual = categoria['activo'] == true;
    final bool nuevoEstado = !estadoActual;

    try {
      await _dataSource.cambiarEstadoCategoria(
        id: categoria['_id'].toString(),
        activo: nuevoEstado,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            nuevoEstado
                ? 'Categoría activada correctamente'
                : 'Categoría desactivada correctamente',
          ),
        ),
      );

      // Actualizar las categorías desde MongoDB
      await _cargarCategorias();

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


  // Eliminar una categoría con confirmación
  Future<void> _eliminarCategoria(
    Map<String, dynamic> categoria,
  ) async {
    final nombre = categoria['nombre']?.toString() ?? '';

    // Solicitar confirmación
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar categoría'),
        content: Text(
          '¿Estás segura de que deseas eliminar '
          'la categoría "$nombre"?\n\n'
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
      // Solicitar eliminación a Express
      await _dataSource.eliminarCategoria(
        id: categoria['_id'].toString(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Categoría eliminada correctamente'),
        ),
      );

      // Actualizar el listado
      await _cargarCategorias();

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
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // MENÚ LATERAL
          Container(
            width: 230,
            color: AppColors.sidebar,
            child: Column(
              children: [
                const SizedBox(height: 35),

                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.fitness_center,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 10),
                    Text(
                      'GYM',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 40),

                _menuItem(
                  Icons.dashboard_outlined,
                  'Inicio',
                ),
                _menuItem(
                  Icons.inventory_2_outlined,
                  'Productos',
                ),
                _menuItem(
                  Icons.category_outlined,
                  'Categorías',
                  seleccionado: true,
                ),
                _menuItem(
                  Icons.warehouse_outlined,
                  'Inventario',
                ),
                _menuItem(
                  Icons.shopping_cart_outlined,
                  'Ventas',
                ),
                _menuItem(
                  Icons.bar_chart_outlined,
                  'Reportes',
                ),
              ],
            ),
          ),

          // CONTENIDO PRINCIPAL
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Categorías de productos',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Administra las categorías de los productos del gimnasio.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                    ),
                  ),

                  const SizedBox(height: 25),

                 ElevatedButton.icon(
                    onPressed: _nuevaCategoria,
                    icon: const Icon(Icons.add),
                    label: const Text('Nueva categoría'),
                  ),

                  const SizedBox(height: 30),

                  // LISTADO DE CATEGORÍAS
                  Expanded(
                    child: _construirListado(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Construir el listado según el estado de la consulta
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
              'No se pudieron cargar las categorías.',
            ),

            const SizedBox(height: 8),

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

                _cargarCategorias();
              },
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    if (_categorias.isEmpty) {
      return const Center(
        child: Text(
          'Todavía no hay categorías registradas.',
          style: TextStyle(
            color: AppColors.textSecondary,
          ),
        ),
      );
    }

    return ListView.separated(
      itemCount: _categorias.length,
      separatorBuilder: (context, index) =>
          const SizedBox(height: 15),
      itemBuilder: (context, index) {
        final categoria = _categorias[index];

        
      
    return _categoriaCard(
      nombre: categoria['nombre']?.toString() ?? '',
      descripcion: categoria['descripcion']?.toString() ?? '',
      activo: categoria['activo'] == true,
      onEditar: () => _editarCategoria(categoria),
      onCambiarEstado: () => _cambiarEstadoCategoria(categoria),
      onEliminar: () => _eliminarCategoria(categoria),
    );


      },
    );
  }

  // ELEMENTO VISUAL DEL MENÚ
  Widget _menuItem(
    IconData icono,
    String titulo, {
    bool seleccionado = false,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: seleccionado
            ? AppColors.primaryDark
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      
      child: ListTile(
        leading: Icon(
          icono,
          color: Colors.white,
        ),

        title: Text(
          titulo,
          style: const TextStyle(
            color: Colors.white,
          ),
        ),
        onTap: () {},
      ),
    );
  }

  // TARJETA DE CATEGORÍA
  

Widget _categoriaCard({
  required String nombre,
  required String descripcion,
  required bool activo,
  required VoidCallback onEditar,
  required VoidCallback onCambiarEstado,
  required VoidCallback onEliminar,
}) {


    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nombre,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    descripcion,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            Chip(
              label: Text(
                activo ? 'Activa' : 'Inactiva',
              ),
              backgroundColor: activo
                  ? Colors.green.shade100
                  : Colors.grey.shade200,
            ),

            const SizedBox(width: 20),

            IconButton(
              tooltip: 'Editar',
              onPressed: onEditar,
              icon: const Icon(Icons.edit_outlined),
            ),

            IconButton(
              tooltip: activo ? 'Desactivar' : 'Activar',
              onPressed: onCambiarEstado,
              icon: const Icon(Icons.power_settings_new),
            ),

            
            IconButton(
              tooltip: 'Eliminar',
              onPressed: onEliminar,
              icon: const Icon(
                Icons.delete_outline,
                color: AppColors.error,
              ),
            ),

          ],
        ),
      ),
    );
  }
}
