import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response.dart';

class ClassScheduleRemoteDataSource {
  final ApiClient apiClient;

  const ClassScheduleRemoteDataSource(this.apiClient);

  Future<ApiResponse> getSchedules() {
    return apiClient.get(ApiConstants.horarios);
  }

  Future<ApiResponse> getOptions() {
    return apiClient.get('${ApiConstants.horarios}/opciones');
  }

  Future<ApiResponse> createSchedule(Map<String, dynamic> payload) {
    return apiClient.post(ApiConstants.horarios, payload);
  }

  Future<ApiResponse> updateSchedule(
    String id,
    Map<String, dynamic> payload,
  ) {
    return apiClient.put('${ApiConstants.horarios}/$id', payload);
  }

  Future<ApiResponse> changeScheduleStatus(String id, bool activo) {
    return apiClient.patch(
      '${ApiConstants.horarios}/$id/estado',
      {'activo': activo},
    );
  }

  Future<ApiResponse> deleteSchedule(String id) {
    return apiClient.delete('${ApiConstants.horarios}/$id');
  }

  Future<ApiResponse> assignTrainer(String id, String entrenadorId) {
    return apiClient.patch(
      '${ApiConstants.horarios}/$id/entrenador',
      {'entrenadorId': entrenadorId},
    );
  }
}
