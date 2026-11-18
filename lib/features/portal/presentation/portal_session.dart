import 'package:flutter/widgets.dart';

import '../../../core/network/api_client.dart';
import '../../physical_progress/presentation/progress_session.dart';
import '../data/repositories/portal_repository_impl.dart';
import '../data/sources/portal_remote_data_source.dart';
import '../domain/repositories/portal_repository.dart';
import '../domain/usecases/get_portal_usecase.dart';

// Datos de sesión que comparten las pantallas del portal.
// El cliente se obtiene de la cuenta que inició sesión; el servidor
// verifica siempre que solo consulte sus propios datos.
mixin PortalSessionMixin<T extends StatefulWidget> on State<T> {
  ApiClient? _apiClient;
  late final GetPortalUseCase portal;

  // Cliente de la sesión (o el indicado para pruebas)
  String clienteId = '';

  void iniciarPortal({String? clienteId, PortalRepository? repositorio}) {
    this.clienteId = clienteId ?? '';

    if (repositorio != null) {
      portal = GetPortalUseCase(repositorio);
      return;
    }

    final apiClient = ProgressSession.crearApiClient();
    _apiClient = apiClient;
    portal = GetPortalUseCase(
      PortalRepositoryImpl(PortalRemoteDataSource(apiClient)),
    );
  }

  // Obtiene el cliente de la sesión si todavía no se conoce
  Future<void> verificarSesion() async {
    if (clienteId.isNotEmpty) return;
    clienteId = await portal.miClienteId();
  }

  @override
  void dispose() {
    _apiClient?.dispose();
    super.dispose();
  }
}
