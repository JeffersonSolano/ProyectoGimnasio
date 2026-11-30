import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response.dart';

class ClassTypeRemoteDataSource {
  final ApiClient apiClient;

  const ClassTypeRemoteDataSource(this.apiClient);

  Future<ApiResponse> getClassTypes() {
    return apiClient.get(ApiConstants.tiposClase);
  }

  Future<ApiResponse> createClassType(Map<String, dynamic> payload) {
    return apiClient.post(ApiConstants.tiposClase, payload);
  }

  Future<ApiResponse> updateClassType(
    String id,
    Map<String, dynamic> payload,
  ) {
    return apiClient.put('${ApiConstants.tiposClase}/$id', payload);
  }

  Future<ApiResponse> changeClassTypeStatus(String id, bool activo) {
    return apiClient.patch(
      '${ApiConstants.tiposClase}/$id/estado',
      {'activo': activo},
    );
  }

  Future<ApiResponse> deleteClassType(String id) {
    return apiClient.delete('${ApiConstants.tiposClase}/$id');
  }
}
