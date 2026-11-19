import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/usecases/create_client_usecase.dart';
import '../../domain/usecases/delete_client_usecase.dart';
import '../../domain/usecases/get_client_usecase.dart';
import '../../domain/usecases/update_client_usecase.dart';
import 'client_event.dart';
import 'client_state.dart';

class ClientBloc extends Bloc<ClientEvent, ClientState> {
  final GetClientUseCase getClients;
  final CreateClientUseCase createClient;
  final UpdateClientUseCase updateClient;
  final DeleteClientUseCase deleteClient;

  ClientBloc({
    required this.getClients,
    required this.createClient,
    required this.updateClient,
    required this.deleteClient,
  }) : super(const ClientInitial()) {
    on<LoadClientsEvent>(_onLoadClients);
    on<CreateClientEvent>(_onCreateClient);
    on<UpdateClientEvent>(_onUpdateClient);
    on<DeleteClientEvent>(_onDeleteClient);
  }

  Future<void> _onLoadClients(
    LoadClientsEvent event,
    Emitter<ClientState> emit,
  ) async {
    emit(const ClientLoading());

    try {
      final clients = await getClients(buscar: event.buscar);
      emit(ClientsLoaded(clients));
    } on AppException catch (error) {
      emit(ClientError(error.message));
    } catch (_) {
      emit(const ClientError('No se pudieron cargar los clientes.'));
    }
  }

  Future<void> _onCreateClient(
    CreateClientEvent event,
    Emitter<ClientState> emit,
  ) async {
    emit(const ClientLoading());

    try {
      final resultado = await createClient(
        nombre: event.nombre,
        apellidos: event.apellidos,
        correo: event.correo,
        password: event.password.isEmpty ? null : event.password,
        fechaNacimiento: event.fechaNacimiento,
        telefono: event.telefono,
        objetivos: event.objetivos,
        lesionesAfecciones: event.lesionesAfecciones,
      );

      final clients = await getClients();
      emit(ClientSuccess(
        'Cliente registrado correctamente.',
        clients,
        passwordInicial: resultado.passwordInicial,
      ));
    } on AppException catch (error) {
      emit(ClientError(error.message));
    } catch (_) {
      emit(const ClientError('No se pudo registrar el cliente.'));
    }
  }

  Future<void> _onUpdateClient(
    UpdateClientEvent event,
    Emitter<ClientState> emit,
  ) async {
    emit(const ClientLoading());

    try {
      await updateClient(
        id: event.id,
        nombre: event.nombre,
        apellidos: event.apellidos,
        correo: event.correo,
        fechaNacimiento: event.fechaNacimiento,
        telefono: event.telefono,
        objetivos: event.objetivos,
        lesionesAfecciones: event.lesionesAfecciones,
        estado: event.estado,
      );

      final clients = await getClients();
      emit(ClientSuccess('Cliente actualizado correctamente.', clients));
    } on AppException catch (error) {
      emit(ClientError(error.message));
    } catch (_) {
      emit(const ClientError('No se pudo actualizar el cliente.'));
    }
  }

  Future<void> _onDeleteClient(
    DeleteClientEvent event,
    Emitter<ClientState> emit,
  ) async {
    emit(const ClientLoading());

    try {
      await deleteClient(id: event.id);
      final clients = await getClients();
      emit(ClientSuccess(
        'Cliente eliminado definitivamente.',
        clients,
      ));
    } on AppException catch (error) {
      emit(ClientError(error.message));
    } catch (_) {
      emit(const ClientError('No se pudo eliminar el cliente.'));
    }
  }
}
