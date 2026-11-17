import 'app_exception.dart';

class NetworkException extends AppException {
  const NetworkException([
    super.message = 'No se pudo conectar con el servidor. Verifique su conexión.',
  ]);
}
