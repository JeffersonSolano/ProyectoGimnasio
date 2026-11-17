import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response.dart';

class AuthRemoteDataSource {
  final ApiClient apiClient;

  const AuthRemoteDataSource(this.apiClient);

  Future<ApiResponse> login({
    required String correo,
    required String password,
  }) {
    return apiClient.post(ApiConstants.authLogin, {
      'correo': correo,
      'password': password,
    });
  }

  Future<ApiResponse> logout() {
    return apiClient.post(ApiConstants.authLogout, const {});
  }

  Future<ApiResponse> me() {
    return apiClient.get(ApiConstants.authMe);
  }
}
