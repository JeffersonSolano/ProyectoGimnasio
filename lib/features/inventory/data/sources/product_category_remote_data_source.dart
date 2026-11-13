
import '../../../../core/network/api_client.dart';

class ProductCategoryRemoteDataSource {
  final ApiClient _apiClient;

  ProductCategoryRemoteDataSource(this._apiClient);

  // Consultar todas las categorías
  Future<List<Map<String, dynamic>>> obtenerCategorias() async {
    final respuesta = await _apiClient.get('/api/categorias');

    final datos = respuesta['data'];

    if (datos is! List) {
      throw const FormatException(
        'La API no devolvió una lista de categorías.',
      );
    }

    return datos.map((categoria) {
      if (categoria is! Map<String, dynamic>) {
        throw const FormatException(
          'La API devolvió una categoría inválida.',
        );
      }

      return categoria;
    }).toList();
  }

  // Crear una nueva categoría
  Future<Map<String, dynamic>> crearCategoria({
    required String nombre,
    String? descripcion,
  }) async {
    final respuesta = await _apiClient.post(
      '/api/categorias',
      {
        'nombre': nombre.trim(),
        'descripcion': descripcion?.trim() ?? '',
      },
    );

    final datos = respuesta['data'];

    if (datos is! Map<String, dynamic>) {
      throw const FormatException(
        'La API no devolvió una categoría válida.',
      );
    }

    return datos;
  }

  // Actualizar una categoría existente
  Future<Map<String, dynamic>> actualizarCategoria({
    required String id,
    required String nombre,
    String? descripcion,
  }) async {
    final respuesta = await _apiClient.put(
      '/api/categorias/$id',
      {
        'nombre': nombre.trim(),
        'descripcion': descripcion?.trim() ?? '',
      },
    );

    final datos = respuesta['data'];

    if (datos is! Map<String, dynamic>) {
      throw const FormatException(
        'La API no devolvió una categoría válida.',
      );
    }

    return datos;
  }


  // Activar o desactivar una categoría
  Future<Map<String, dynamic>> cambiarEstadoCategoria({
    required String id,
    required bool activo,
  }) async {
    final respuesta = await _apiClient.patch(
      '/api/categorias/$id/estado',
      {
        'activo': activo,
      },
    );

    final datos = respuesta['data'];

    if (datos is! Map<String, dynamic>) {
      throw const FormatException(
        'La API no devolvió una categoría válida.',
      );
    }

    return datos;
  }


  // Eliminar una categoría
  Future<void> eliminarCategoria({
    required String id,
  }) async {
    await _apiClient.delete(
      '/api/categorias/$id',
    );
  }


}
