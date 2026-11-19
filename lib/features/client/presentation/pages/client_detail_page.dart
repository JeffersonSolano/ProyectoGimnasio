import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/session_manager.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/client_repository_impl.dart';
import '../../data/sources/client_remote_data_source.dart';
import '../../domain/entities/client_entity.dart';
import '../../domain/usecases/create_client_usecase.dart';
import '../../domain/usecases/delete_client_usecase.dart';
import '../../domain/usecases/get_client_usecase.dart';
import '../../domain/usecases/update_client_usecase.dart';
import '../bloc/client_bloc.dart';
import '../bloc/client_event.dart';
import '../bloc/client_state.dart';
import 'client_form_page.dart';

// Detalle de un cliente. Devuelve true al padre si se editó o eliminó.
class ClientDetailPage extends StatefulWidget {
  final ClientEntity client;

  const ClientDetailPage({super.key, required this.client});

  @override
  State<ClientDetailPage> createState() => _ClientDetailPageState();
}

class _ClientDetailPageState extends State<ClientDetailPage> {
  late final ApiClient _apiClient;
  late final ClientBloc _bloc;
  bool _eliminando = false;

  ClientEntity get client => widget.client;

  @override
  void initState() {
    super.initState();

    _apiClient = ApiClient();
    final remoteDataSource = ClientRemoteDataSource(_apiClient);
    final repository = ClientRepositoryImpl(remoteDataSource);

    _bloc = ClientBloc(
      getClients: GetClientUseCase(repository),
      createClient: CreateClientUseCase(repository),
      updateClient: UpdateClientUseCase(repository),
      deleteClient: DeleteClientUseCase(repository),
    );
  }

  @override
  void dispose() {
    _bloc.close();
    _apiClient.dispose();
    super.dispose();
  }

  // Rol del usuario leído del JWT guardado en sesión.
  // Solo orienta la interfaz; la autorización real la hace el servidor.
  String? get _rolActual {
    final token = SessionManager.token;
    if (token == null) return null;
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final data = jsonDecode(payload);
      return data is Map<String, dynamic> ? data['rol'] as String? : null;
    } catch (_) {
      return null;
    }
  }

  String _formatearFecha(DateTime? fecha) {
    if (fecha == null) return 'No registrada';
    final d = fecha.toLocal();
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/'
        '${d.year}';
  }

  Future<void> _editar() async {
    final guardado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ClientFormPage(cliente: client)),
    );

    if (guardado == true && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  // Primera confirmación: advierte que la eliminación es definitiva.
  Future<bool> _confirmarPrimera() async {
    final resultado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Eliminar cliente definitivamente'),
        content: Text(
          'Estás a punto de eliminar a ${client.nombreCompleto} '
          '(código ${client.codigoCliente}).\n\n'
          'Se borrarán su cuenta de acceso, suscripciones, solicitudes '
          'de pago, revisiones físicas y todos sus datos.\n\n'
          'Esta acción NO se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Continuar'),
          ),
        ],
      ),
    );
    return resultado == true;
  }

  // Segunda confirmación: exige escribir el código del cliente.
  Future<bool> _confirmarSegunda() async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => _ConfirmarEliminacionDialog(
        codigoCliente: client.codigoCliente,
      ),
    );
    return confirmado == true;
  }

  Future<void> _eliminar() async {
    if (_eliminando) return;

    final primera = await _confirmarPrimera();
    if (!primera || !mounted) return;

    final segunda = await _confirmarSegunda();
    if (!segunda || !mounted) return;

    final id = client.id;
    if (id == null || id.isEmpty) return;

    setState(() => _eliminando = true);
    _bloc.add(DeleteClientEvent(id: id));
  }

  Widget _fila(String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              etiqueta,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              valor.isEmpty ? '—' : valor,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activo = client.estado == 'activo';
    final esAdmin = _rolActual == 'administrador';

    return BlocListener<ClientBloc, ClientState>(
      bloc: _bloc,
      listener: (context, state) {
        if (state is ClientSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Cliente eliminado definitivamente.'),
            ),
          );
          Navigator.of(context).pop(true);
        } else if (state is ClientError) {
          setState(() => _eliminando = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.red.shade700,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(client.nombreCompleto),
          actions: [
            IconButton(
              tooltip: 'Editar cliente',
              icon: const Icon(Icons.edit_outlined),
              onPressed: _editar,
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 28,
                                backgroundColor: AppColors.primary
                                    .withValues(alpha: 0.12),
                                child: Text(
                                  client.codigoCliente.isNotEmpty
                                      ? client.codigoCliente.substring(0, 2)
                                      : '?',
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      client.nombreCompleto,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Código ${client.codigoCliente}',
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Chip(
                                label: Text(activo ? 'Activo' : 'Inactivo'),
                                backgroundColor: activo
                                    ? Colors.green.shade100
                                    : Colors.grey.shade300,
                              ),
                            ],
                          ),
                          const Divider(height: 32),
                          _fila('Correo', client.correo),
                          _fila('Teléfono', client.telefono),
                          _fila(
                            'Fecha de nacimiento',
                            _formatearFecha(client.fechaNacimiento),
                          ),
                          _fila('Estado', activo ? 'Activo' : 'Inactivo'),
                          _fila(
                            'Fecha de registro',
                            _formatearFecha(client.fechaRegistro),
                          ),
                          _fila('Objetivos', client.objetivos),
                          _fila(
                            'Lesiones o afecciones',
                            client.lesionesAfecciones,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _editar,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Editar información'),
                  ),
                  if (esAdmin) ...[
                    const SizedBox(height: 24),
                    const Divider(),
                    const SizedBox(height: 8),
                    Text(
                      'Zona de peligro',
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _eliminando ? null : _eliminar,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red.shade700,
                        side: BorderSide(color: Colors.red.shade300),
                      ),
                      icon: _eliminando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.delete_forever_outlined),
                      label: Text(
                        _eliminando
                            ? 'Eliminando...'
                            : 'Eliminar definitivamente',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Segunda confirmación de eliminación: el usuario debe escribir
// el código del cliente para habilitar la acción.
class _ConfirmarEliminacionDialog extends StatefulWidget {
  final String codigoCliente;

  const _ConfirmarEliminacionDialog({required this.codigoCliente});

  @override
  State<_ConfirmarEliminacionDialog> createState() =>
      _ConfirmarEliminacionDialogState();
}

class _ConfirmarEliminacionDialogState
    extends State<_ConfirmarEliminacionDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Confirmación final'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Para confirmar, escribe el código del cliente: '
            '${widget.codigoCliente}',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(8),
            ],
            decoration: const InputDecoration(
              hintText: 'Código de 8 dígitos',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Colors.red.shade700,
          ),
          onPressed: () {
            final valor = _controller.text.trim();
            Navigator.pop(context, valor == widget.codigoCliente);
          },
          child: const Text('Eliminar definitivamente'),
        ),
      ],
    );
  }
}
