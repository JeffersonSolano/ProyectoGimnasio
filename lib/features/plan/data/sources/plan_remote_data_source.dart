import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response.dart';

class PlanRemoteDataSource {
  final ApiClient apiClient;

  const PlanRemoteDataSource(this.apiClient);

  Future<ApiResponse> getPlans() =>
      apiClient.get(ApiConstants.planes);

  Future<ApiResponse> createPlan(Map<String, dynamic> payload) =>
      apiClient.post(ApiConstants.planes, payload);

  Future<ApiResponse> updatePlan(String id, Map<String, dynamic> payload) =>
      apiClient.put('${ApiConstants.planes}/$id', payload);
}
