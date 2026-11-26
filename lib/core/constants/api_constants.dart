import 'package:flutter/foundation.dart';

class ApiConstants {
  // URL base de la API.
  //
  // Prioridad:
  // 1. --dart-define=API_URL=... (por ejemplo para un dispositivo
  //    físico en la misma red: la IP del PC, ej. http://192.168.1.50:3000)
  // 2. Emulador de Android: 10.0.2.2 es el alias del host
  // 3. Resto (Chrome, iOS sim, macOS, web): localhost
  static String get baseUrl {
    const definida = String.fromEnvironment('API_URL');
    if (definida.isNotEmpty) return definida;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }

    return 'http://localhost:3000';
  }

  static const String authLogin = '/api/auth/login';
  static const String authLogout = '/api/auth/logout';
  static const String authMe = '/api/auth/me';
  static const String usuarios = '/api/usuarios';
  static const String clientes = '/api/clientes';
  static const String health = '/api/health';
  static const String tiposClase = '/api/tipos-clase';
  static const String horarios = '/api/horarios';
  static const String planes = '/api/planes';
  static const String suscripciones = '/api/suscripciones';
}
