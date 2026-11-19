import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response.dart';

class ClientRemoteDataSource {
  final ApiClient apiClient;

  const ClientRemoteDataSource(this.apiClient);

  Future<ApiResponse> getClients({String? buscar}) {
    final texto = (buscar ?? '').trim();
    if (texto.isEmpty) {
      return apiClient.get(ApiConstants.clientes);
    }
    return apiClient.get(
      '${ApiConstants.clientes}?buscar=${Uri.encodeQueryComponent(texto)}',
    );
  }

  Future<ApiResponse> getClient(String id) {
    return apiClient.get('${ApiConstants.clientes}/$id');
  }

  Future<ApiResponse> createClient(Map<String, dynamic> payload) {
    return apiClient.post(ApiConstants.clientes, payload);
  }

  Future<ApiResponse> updateClient(String id, Map<String, dynamic> payload) {
    return apiClient.put('${ApiConstants.clientes}/$id', payload);
  }

  // DELETE /api/clientes/:id (solo administrador)
  Future<ApiResponse> deleteClient(String id) {
    return apiClient.delete('${ApiConstants.clientes}/$id');
  }
}
