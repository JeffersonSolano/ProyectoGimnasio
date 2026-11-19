import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response.dart';

class UserRemoteDataSource {
  final ApiClient apiClient;

  const UserRemoteDataSource(this.apiClient);

  Future<ApiResponse> getEmployees() {
    return apiClient.get(ApiConstants.usuarios);
  }

  Future<ApiResponse> createEmployee(Map<String, dynamic> payload) {
    return apiClient.post(ApiConstants.usuarios, payload);
  }

  // PATCH /api/usuarios/:id/estado
  Future<ApiResponse> updateUserStatus(String id, bool activo) {
    return apiClient.patch(
      '${ApiConstants.usuarios}/$id/estado',
      {'activo': activo},
    );
  }

  // POST /api/usuarios/:id/restablecer-password
  Future<ApiResponse> resetPassword(String id, String password) {
    return apiClient.post(
      '${ApiConstants.usuarios}/$id/restablecer-password',
      {'password': password},
    );
  }
}
