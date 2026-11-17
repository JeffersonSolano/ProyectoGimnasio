import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import '../errors/auth_exception.dart';
import '../errors/network_exception.dart';
import '../errors/server_exception.dart';
import '../errors/validation_exception.dart';
import 'api_response.dart';
import 'session_manager.dart';

class ApiClient {
  final String baseUrl;
  final http.Client _client;

  ApiClient({String? baseUrl, http.Client? client})
      : baseUrl = baseUrl ?? ApiConstants.baseUrl,
        _client = client ?? http.Client();

  Future<ApiResponse> get(String path) => _send('GET', path);

  Future<ApiResponse> post(
    String path,
    Map<String, dynamic> body,
  ) =>
      _send('POST', path, body: body);

  Future<ApiResponse> put(
    String path,
    Map<String, dynamic> body,
  ) =>
      _send('PUT', path, body: body);

  Future<ApiResponse> patch(
    String path,
    Map<String, dynamic> body,
  ) =>
      _send('PATCH', path, body: body);

  Future<ApiResponse> delete(String path) => _send('DELETE', path);

  Future<ApiResponse> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    final sessionToken = SessionManager.token;
    if (sessionToken != null && sessionToken.isNotEmpty) {
      headers['Authorization'] = 'Bearer $sessionToken';
    }

    try {
      late final http.Response response;
      final encodedBody = body == null ? null : jsonEncode(body);

      switch (method) {
        case 'POST':
          response = await _client
              .post(uri, headers: headers, body: encodedBody)
              .timeout(const Duration(seconds: 15));
        case 'PUT':
          response = await _client
              .put(uri, headers: headers, body: encodedBody)
              .timeout(const Duration(seconds: 15));
        case 'PATCH':
          response = await _client
              .patch(uri, headers: headers, body: encodedBody)
              .timeout(const Duration(seconds: 15));
        case 'DELETE':
          response = await _client
              .delete(uri, headers: headers)
              .timeout(const Duration(seconds: 15));
        default:
          response = await _client
              .get(uri, headers: headers)
              .timeout(const Duration(seconds: 15));
      }

      return _parseResponse(response);
    } on TimeoutException {
      throw const NetworkException(
        'El servidor tardó demasiado en responder.',
      );
    } on http.ClientException {
      throw const NetworkException();
    }
  }

  ApiResponse _parseResponse(http.Response response) {
    Map<String, dynamic> json;

    try {
      json = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      json = {
        'success': response.statusCode >= 200 && response.statusCode < 300,
        'message': response.body,
        'data': null,
      };
    }

    final apiResponse = ApiResponse.fromJson(json);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return apiResponse;
    }

    final message = apiResponse.message.isNotEmpty
        ? apiResponse.message
        : 'Error del servidor (${response.statusCode})';

    if (response.statusCode == 401 || response.statusCode == 403) {
      throw AuthException(message, statusCode: response.statusCode);
    }

    if (response.statusCode == 400 ||
        response.statusCode == 409 ||
        response.statusCode == 422) {
      throw ValidationException(message, statusCode: response.statusCode);
    }

    throw ServerException(message, statusCode: response.statusCode);
  }

  void dispose() => _client.close();
}
