
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response.dart';

// ==========================================
// CONEXIÓN DE FLUTTER CON EL BACKEND DE VENTAS
// ==========================================

class SaleRemoteDataSource {
  final ApiClient _apiClient;

  SaleRemoteDataSource(this._apiClient);

  // ==========================================
  // REGISTRAR UNA VENTA
  // ==========================================

  Future<ApiResponse> registrarVenta({
    required String metodoPago,
    required List<Map<String, dynamic>> detalles,
  }) async {
    return _apiClient.post(
      '/api/ventas',
      {
        'metodoPago': metodoPago,
        'detalles': detalles,
      },
    );
  }

  // ==========================================
  // CONSULTAR HISTORIAL DE VENTAS
  // ==========================================

  Future<ApiResponse> obtenerVentas({
    int pagina = 1,
    int limite = 20,
  }) async {
    return _apiClient.get(
      '/api/ventas?pagina=$pagina&limite=$limite',
    );
  }

  // ==========================================
  // CONSULTAR REPORTE DIARIO
  // ==========================================

  Future<ApiResponse> obtenerReporteDiario(
    String fecha,
  ) async {
    final fechaCodificada = Uri.encodeQueryComponent(
      fecha,
    );

    return _apiClient.get(
      '/api/ventas/reporte-diario?fecha=$fechaCodificada',
    );
  }


  // ==========================================
  // CONSULTAR REPORTE POR PERÍODO
  // ==========================================

  Future<ApiResponse> obtenerReportePeriodo({
    required String fechaInicio,
    required String fechaFin,
  }) async {
    final inicioCodificado =
        Uri.encodeQueryComponent(fechaInicio);

    final finCodificado =
        Uri.encodeQueryComponent(fechaFin);

    return _apiClient.get(
      '/api/ventas/reporte-periodo'
      '?fechaInicio=$inicioCodificado'
      '&fechaFin=$finCodificado',
    );
  }

}
