import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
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
import '../widgets/client_card.dart';
import 'client_detail_page.dart';
import 'client_form_page.dart';

class ClientPage extends StatefulWidget {
  const ClientPage({super.key});

  @override
  State<ClientPage> createState() => _ClientPageState();
}

class _ClientPageState extends State<ClientPage> {
  final _busquedaController = TextEditingController();
  Timer? _esperaBusqueda;

  late final ApiClient _apiClient;
  late final ClientBloc _bloc;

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

    _bloc.add(const LoadClientsEvent());
  }

  @override
  void dispose() {
    _esperaBusqueda?.cancel();
    _busquedaController.dispose();
    _bloc.close();
    _apiClient.dispose();
    super.dispose();
  }

  // Se espera a que deje de escribir para no consultar en cada tecla
  void _alEscribir(String texto) {
    _esperaBusqueda?.cancel();
    _esperaBusqueda = Timer(
      const Duration(milliseconds: 350),
      () => _buscar(texto.trim()),
    );
  }

  void _buscar(String texto) {
    _bloc.add(LoadClientsEvent(buscar: texto.isEmpty ? null : texto));
  }

  void _limpiarBusqueda() {
    _esperaBusqueda?.cancel();
    _busquedaController.clear();
    _bloc.add(const LoadClientsEvent());
  }

  Future<void> _nuevoCliente() async {
    final guardado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ClientFormPage()),
    );

    if (guardado == true && mounted) {
      _buscar(_busquedaController.text.trim());
    }
  }

  Future<void> _verDetalle(ClientEntity cliente) async {
    final editado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ClientDetailPage(client: cliente)),
    );

    if (editado == true && mounted) {
      _buscar(_busquedaController.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ClientBloc, ClientState>(
      bloc: _bloc,
      listener: (context, state) {
        if (state is ClientError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message)),
          );
        }
      },
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Clientes',
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Busca clientes por nombre, apellidos o código.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: TextField(
                      controller: _busquedaController,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        labelText: 'Buscar por nombre o código',
                        hintText: 'Ej. Solano o 12345678',
                        prefixIcon: const Icon(Icons.person_search_outlined),
                        suffixIcon: _busquedaController.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Limpiar búsqueda',
                                onPressed: _limpiarBusqueda,
                                icon: const Icon(Icons.close),
                              ),
                      ),
                      onChanged: _alEscribir,
                      onSubmitted: (texto) {
                        _esperaBusqueda?.cancel();
                        _buscar(texto.trim());
                      },
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: _nuevoCliente,
                    icon: const Icon(Icons.person_add_alt_1),
                    label: const Text('Nuevo cliente'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Expanded(child: _buildBody(state)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBody(ClientState state) {
    if (state is ClientLoading || state is ClientInitial) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is ClientError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline,
                color: AppColors.error, size: 45),
            const SizedBox(height: 12),
            Text(state.message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () =>
                  _buscar(_busquedaController.text.trim()),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    final List<ClientEntity> clients;
    if (state is ClientsLoaded) {
      clients = state.clients;
    } else if (state is ClientSuccess) {
      clients = state.clients;
    } else {
      clients = const [];
    }

    if (clients.isEmpty) {
      final hayBusqueda = _busquedaController.text.trim().isNotEmpty;
      return Center(
        child: Text(
          hayBusqueda
              ? 'No se encontraron clientes con ese criterio.'
              : 'Todavía no hay clientes registrados.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView.builder(
      itemCount: clients.length,
      itemBuilder: (context, index) => ClientCard(
        client: clients[index],
        onTap: () => _verDetalle(clients[index]),
      ),
    );
  }
}
