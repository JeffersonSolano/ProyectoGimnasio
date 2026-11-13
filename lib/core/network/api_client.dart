
import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiClient {
  // Dirección de nuestra API Express
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );

  final http.Client _client;

  ApiClient({http.Client? client})
      : _client = client ?? http.Client();

  // GET: Consultar información
  Future<Map<String, dynamic>> get(String endpoint) async {
    final response = await _client.get(
      Uri.parse('$baseUrl$endpoint'),
      headers: _headers,
    ).timeout(const Duration(seconds: 15));

    return _procesarRespuesta(response);
  }

  // POST: Crear registros
  Future<Map<String, dynamic>> post(
    String endpoint,
    Map<String, dynamic> datos,
  ) async {
    final response = await _client.post(
      Uri.parse('$baseUrl$endpoint'),
      headers: _headers,
      body: jsonEncode(datos),
    ).timeout(const Duration(seconds: 15));

    return _procesarRespuesta(response);
  }

  // PUT: Actualizar registros
  Future<Map<String, dynamic>> put(
    String endpoint,
    Map<String, dynamic> datos,
  ) async {
    final response = await _client.put(
      Uri.parse('$baseUrl$endpoint'),
      headers: _headers,
      body: jsonEncode(datos),
    ).timeout(const Duration(seconds: 15));

    return _procesarRespuesta(response);
  }

  // PATCH: Actualizar parcialmente un registro
  Future<Map<String, dynamic>> patch(
    String endpoint,
    Map<String, dynamic> datos,
  ) async {
    final response = await _client.patch(
      Uri.parse('$baseUrl$endpoint'),
      headers: _headers,
      body: jsonEncode(datos),
    ).timeout(const Duration(seconds: 15));

    return _procesarRespuesta(response);
  }

  // DELETE: Eliminar registros
  Future<Map<String, dynamic>> delete(String endpoint) async {
    final response = await _client.delete(
      Uri.parse('$baseUrl$endpoint'),
      headers: _headers,
    ).timeout(const Duration(seconds: 15));

    return _procesarRespuesta(response);
  }

  // Encabezados que utiliza nuestra API
  Map<String, String> get _headers => {
    'Content-Type': 'application/json; charset=utf-8',
    'Accept': 'application/json',
  };

  // Procesar las respuestas de Express
  Map<String, dynamic> _procesarRespuesta(
    http.Response response,
  ) {
    dynamic contenido;

    try {
      contenido = jsonDecode(
        utf8.decode(response.bodyBytes),
      );
    } on FormatException {
      throw Exception(
        'El servidor devolvió una respuesta JSON inválida.',
      );
    }

    if (contenido is! Map<String, dynamic>) {
      throw Exception(
        'La respuesta del servidor tiene un formato inválido.',
      );
    }

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        contenido['success'] != true) {
      throw Exception(
        contenido['message']?.toString() ??
            'Ocurrió un error en la solicitud.',
      );
    }

    return contenido;
  }

  // Liberar los recursos del cliente HTTP
  void dispose() {
    _client.close();
  }
}
