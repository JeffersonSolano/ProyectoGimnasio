import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response.dart';

class PaymentRemoteDataSource {
  final ApiClient apiClient;

  const PaymentRemoteDataSource(this.apiClient);

  // GET /api/clientes/:id/pagos — historial de pagos confirmados
  Future<ApiResponse> getPagos(String clienteId) =>
      apiClient.get('${ApiConstants.clientes}/$clienteId/pagos');
}
