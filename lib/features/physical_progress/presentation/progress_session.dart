import '../../../core/network/api_client.dart';
import '../../portal/data/sources/portal_remote_data_source.dart';
import '../data/repositories/physical_progress_repository_impl.dart';
import '../data/sources/physical_progress_remote_data_source.dart';
import '../domain/repositories/physical_progress_repository.dart';

// ==========================================================
// Sesión del módulo 3.
//
// El login lo hace el módulo 1: ApiClient envía automáticamente el
// token guardado en SessionManager ("Authorization: Bearer ...").
// El servidor verifica siempre los permisos.
// ==========================================================
class ProgressSession {
  ProgressSession._();

  static ApiClient crearApiClient() => ApiClient();

  static PhysicalProgressRepository crearRepositorio(ApiClient apiClient) =>
      PhysicalProgressRepositoryImpl(
        PhysicalProgressRemoteDataSource(apiClient),
      );

  // Cliente asociado a la cuenta que inició sesión (rol cliente)
  static Future<String> obtenerClienteId(ApiClient apiClient) =>
      PortalRemoteDataSource(apiClient).obtenerMiClienteId();
}
