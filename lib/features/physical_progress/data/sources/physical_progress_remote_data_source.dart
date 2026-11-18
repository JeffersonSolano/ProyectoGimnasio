import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response.dart';
import '../../domain/entities/physical_progress_entity.dart';
import '../models/physical_progress_model.dart';

class PhysicalProgressRemoteDataSource {
  final ApiClient _apiClient;

  PhysicalProgressRemoteDataSource(this._apiClient);

  // GET /api/progreso/clientes?buscar=texto
  Future<List<ProgressClientSummary>> buscarClientes(String texto) async {
    final consulta = Uri.encodeQueryComponent(texto.trim());
    final respuesta = await _apiClient.get(
      '/api/progreso/clientes?buscar=$consulta',
    );
    return _leerClientes(respuesta);
  }

  // GET /api/progreso/clientes/recientes
  Future<List<ProgressClientSummary>> clientesRecientes() async {
    final respuesta = await _apiClient.get('/api/progreso/clientes/recientes');
    return _leerClientes(respuesta);
  }

  List<ProgressClientSummary> _leerClientes(ApiResponse respuesta) {
    final datos = respuesta.data;
    if (datos is! List) {
      throw const FormatException('La API no devolvió una lista de clientes.');
    }
    return datos
        .whereType<Map<String, dynamic>>()
        .map(ProgressClientSummaryModel.fromJson)
        .toList();
  }

  // GET /api/clientes/:id/progreso
  Future<ProgressHistory> obtenerHistorial(String clienteId) async {
    final respuesta = await _apiClient.get('/api/clientes/$clienteId/progreso');

    final datos = respuesta.data;

    if (datos is! Map<String, dynamic> ||
        datos['cliente'] is! Map<String, dynamic> ||
        datos['revisiones'] is! List) {
      throw const FormatException(
        'La API no devolvió un historial de revisiones válido.',
      );
    }

    return ProgressHistory(
      cliente: ProgressClientSummaryModel.fromJson(datos['cliente']),
      revisiones: (datos['revisiones'] as List)
          .whereType<Map<String, dynamic>>()
          .map(PhysicalProgressModel.fromJson)
          .toList(),
    );
  }

  // GET /api/clientes/:id/progreso/grafica
  Future<ProgressChartData> obtenerGrafica(String clienteId) async {
    final respuesta = await _apiClient.get(
      '/api/clientes/$clienteId/progreso/grafica',
    );

    final datos = respuesta.data;

    if (datos is! Map<String, dynamic> || datos['series'] is! List) {
      throw const FormatException(
        'La API no devolvió los datos de la gráfica.',
      );
    }

    return ProgressChartModel.fromJson(datos);
  }

  // GET /api/progreso/:id
  Future<PhysicalProgressModel> obtenerRevision(String id) async {
    final respuesta = await _apiClient.get('/api/progreso/$id');
    return _leerRevision(respuesta);
  }

  // POST /api/clientes/:id/progreso
  Future<PhysicalProgressModel> crearRevision(
    String clienteId,
    Map<String, dynamic> datos,
  ) async {
    // Al crear no se envían los campos vacíos
    final cuerpo = Map<String, dynamic>.of(datos)
      ..removeWhere((_, valor) => valor == null);

    final respuesta = await _apiClient.post(
      '/api/clientes/$clienteId/progreso',
      cuerpo,
    );

    return _leerRevision(respuesta);
  }

  // PUT /api/progreso/:id
  Future<PhysicalProgressModel> actualizarRevision(
    String id,
    Map<String, dynamic> datos,
  ) async {
    final respuesta = await _apiClient.put('/api/progreso/$id', datos);
    return _leerRevision(respuesta);
  }

  // DELETE /api/progreso/:id
  Future<void> eliminarRevision(String id) async {
    await _apiClient.delete('/api/progreso/$id');
  }

  PhysicalProgressModel _leerRevision(ApiResponse respuesta) {
    final datos = respuesta.data;

    if (datos is! Map<String, dynamic>) {
      throw const FormatException('La API no devolvió una revisión válida.');
    }

    return PhysicalProgressModel.fromJson(datos);
  }
}
