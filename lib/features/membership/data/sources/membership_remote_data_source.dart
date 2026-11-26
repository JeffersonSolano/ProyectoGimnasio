import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/constants/api_constants.dart';
import '../../../../core/errors/auth_exception.dart';
import '../../../../core/errors/server_exception.dart';
import '../../../../core/errors/validation_exception.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/network/session_manager.dart';
import '../../../portal/domain/entities/portal_entity.dart';

class MembershipRemoteDataSource {
  final ApiClient apiClient;

  const MembershipRemoteDataSource(this.apiClient);

  Future<ApiResponse> getSuscripciones(String clienteId) =>
      apiClient.get('${ApiConstants.clientes}/$clienteId/suscripciones');

  // POST /api/suscripciones o /renovar.
  // Con archivo (SINPE) va multipart; sin archivo va JSON.
  Future<ApiResponse> registrarPago({
    required String clienteId,
    required String planId,
    required String metodoPago,
    String? monto,
    required bool renovar,
    ArchivoComprobante? archivo,
  }) async {
    final ruta = renovar
        ? '${ApiConstants.suscripciones}/renovar'
        : ApiConstants.suscripciones;

    if (archivo == null) {
      return apiClient.post(ruta, {
        'clienteId': clienteId,
        'planId': planId,
        'metodoPago': metodoPago,
        if (monto != null && monto.isNotEmpty) 'monto': monto,
      });
    }

    final peticion = http.MultipartRequest(
      'POST',
      Uri.parse('${apiClient.baseUrl}$ruta'),
    )
      ..headers['Accept'] = 'application/json'
      ..fields['clienteId'] = clienteId
      ..fields['planId'] = planId
      ..fields['metodoPago'] = metodoPago
      ..fields['monto'] = monto ?? ''
      ..files.add(
        http.MultipartFile.fromBytes(
          'comprobante',
          archivo.bytes,
          filename: archivo.nombre,
        ),
      );

    final token = SessionManager.token;
    if (token != null && token.isNotEmpty) {
      peticion.headers['Authorization'] = 'Bearer $token';
    }

    final cliente = http.Client();
    try {
      final stream = await cliente
          .send(peticion)
          .timeout(const Duration(seconds: 60));
      final respuesta = await http.Response.fromStream(stream);

      Map<String, dynamic>? json;
      try {
        json = jsonDecode(respuesta.body) as Map<String, dynamic>;
      } catch (_) {}

      final statusCode = respuesta.statusCode;
      if (statusCode < 200 || statusCode >= 300) {
        final message = json?['message']?.toString() ??
            'Error del servidor ($statusCode)';
        if (statusCode == 401 || statusCode == 403) {
          throw AuthException(message, statusCode: statusCode);
        }
        if (statusCode == 400 ||
            statusCode == 409 ||
            statusCode == 422) {
          throw ValidationException(message, statusCode: statusCode);
        }
        throw ServerException(message, statusCode: statusCode);
      }

      return ApiResponse(
        success: true,
        message: json?['message']?.toString() ?? 'Operación exitosa',
        data: json?['data'],
      );
    } finally {
      cliente.close();
    }
  }
}
