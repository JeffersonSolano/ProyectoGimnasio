
import '../../../../core/network/api_client.dart';

class ProductRemoteDataSource {
  final ApiClient _apiClient;

  ProductRemoteDataSource(this._apiClient);

  // ==========================================
  // OBTENER TODOS LOS PRODUCTOS
  // ==========================================

  Future<List<Map<String, dynamic>>> obtenerProductos() async {
    final respuesta = await _apiClient.get('/api/productos');

    final datos = respuesta.data;

    if (datos is! List) {
      throw const FormatException(
        'La API no devolvió una lista de productos.',
      );
    }

    return datos.map((producto) {
      if (producto is! Map<String, dynamic>) {
        throw const FormatException(
          'La API devolvió un producto inválido.',
        );
      }

      return producto;
    }).toList();
  }

  // ==========================================
  // CREAR PRODUCTO
  // ==========================================

  Future<Map<String, dynamic>> crearProducto({
    required Map<String, dynamic> datos,
  }) async {
    final respuesta = await _apiClient.post(
      '/api/productos',
      datos,
    );

    return _obtenerProducto(respuesta.data);
  }

  // ==========================================
  // ACTUALIZAR PRODUCTO
  // ==========================================

  Future<Map<String, dynamic>> actualizarProducto({
    required String id,
    required Map<String, dynamic> datos,
  }) async {
    final respuesta = await _apiClient.put(
      '/api/productos/$id',
      datos,
    );

    return _obtenerProducto(respuesta.data);
  }

  // ==========================================
  // ACTIVAR O DESACTIVAR PRODUCTO
  // ==========================================

  Future<Map<String, dynamic>> cambiarEstadoProducto({
    required String id,
    required bool activo,
  }) async {
    final respuesta = await _apiClient.patch(
      '/api/productos/$id/estado',
      {
        'activo': activo,
      },
    );

    return _obtenerProducto(respuesta.data);
  }

  // ==========================================
  // ELIMINAR PRODUCTO DEFINITIVAMENTE
  // ==========================================

  Future<void> eliminarProducto({
    required String id,
  }) async {
    await _apiClient.delete('/api/productos/$id');
  }

  // ==========================================
  // VALIDAR RESPUESTA DE UN PRODUCTO
  // ==========================================

  Map<String, dynamic> _obtenerProducto(dynamic datos) {
    if (datos is! Map<String, dynamic>) {
      throw const FormatException(
        'La API no devolvió un producto válido.',
      );
    }

    return datos;
  }
}
