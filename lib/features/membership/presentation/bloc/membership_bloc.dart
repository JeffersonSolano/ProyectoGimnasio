import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../client/domain/entities/client_entity.dart';
import '../../../client/domain/usecases/get_client_usecase.dart';
import '../../../plan/domain/usecases/get_plan_usecase.dart';
import '../../domain/usecases/get_membership_usecase.dart';
import '../../domain/usecases/register_payment_usecase.dart';
import 'membership_event.dart';
import 'membership_state.dart';

class MembershipBloc extends Bloc<MembershipEvent, MembershipState> {
  final GetClientUseCase getClients;
  final GetMembershipUseCase getSuscripciones;
  final GetPlanUseCase getPlanes;
  final RegisterPaymentUseCase registrarPago;

  List<ClientEntity> _clientes = const [];

  MembershipBloc({
    required this.getClients,
    required this.getSuscripciones,
    required this.getPlanes,
    required this.registrarPago,
  }) : super(const MembershipInitial()) {
    on<SearchClientsEvent>(_onSearchClients);
    on<SelectClientEvent>(_onSelectClient);
    on<ClearClientEvent>(_onClearClient);
    on<RegisterPaymentEvent>(_onRegisterPayment);
  }

  Future<void> _onSearchClients(
    SearchClientsEvent event,
    Emitter<MembershipState> emit,
  ) async {
    emit(const MembershipLoading());

    try {
      final texto = event.texto.trim();
      _clientes = await getClients(buscar: texto.isEmpty ? null : texto);
      emit(ClientsReady(_clientes));
    } on AppException catch (error) {
      emit(MembershipError(error.message));
    } catch (_) {
      emit(const MembershipError('No se pudieron buscar los clientes.'));
    }
  }

  Future<void> _onSelectClient(
    SelectClientEvent event,
    Emitter<MembershipState> emit,
  ) async {
    emit(const MembershipLoading());

    try {
      final indice = _clientes.indexWhere((c) => c.id == event.clienteId);
      final cliente = indice >= 0
          ? _clientes[indice]
          : ClientEntity(
              id: event.clienteId,
              codigoCliente: '',
              nombre: '',
              apellidos: '',
              correo: '',
              fechaNacimiento: null,
              estado: '',
              telefono: '',
              objetivos: '',
              lesionesAfecciones: '',
            );

      final resultado = await getSuscripciones(event.clienteId);
      final planes = await getPlanes();

      emit(ClientDetailReady(
        cliente: cliente,
        membresia: resultado.membresia,
        suscripciones: resultado.suscripciones,
        planes: planes,
      ));
    } on AppException catch (error) {
      emit(MembershipError(error.message));
    } catch (_) {
      emit(const MembershipError(
        'No se pudo cargar la información del cliente.',
      ));
    }
  }

  void _onClearClient(
    ClearClientEvent event,
    Emitter<MembershipState> emit,
  ) {
    emit(const MembershipInitial());
    add(const SearchClientsEvent(''));
  }

  Future<void> _onRegisterPayment(
    RegisterPaymentEvent event,
    Emitter<MembershipState> emit,
  ) async {
    final actual = state;
    if (actual is! ClientDetailReady || actual.guardando) return;

    emit(actual.copyWith(guardando: true));

    try {
      await registrarPago(
        clienteId: event.clienteId,
        planId: event.planId,
        metodoPago: event.metodoPago,
        monto: event.monto,
        renovar: event.renovar,
        archivo: event.archivo,
      );

      // Recargar membresía, historial y refrescar la lista de clientes
      final resultado = await getSuscripciones(event.clienteId);
      _clientes = await getClients(
        buscar: actual.cliente.codigoCliente.isNotEmpty
            ? actual.cliente.codigoCliente
            : null,
      );

      emit(ClientDetailReady(
        cliente: actual.cliente,
        membresia: resultado.membresia,
        suscripciones: resultado.suscripciones,
        planes: actual.planes,
        mensajeExito: event.renovar
            ? 'Pago registrado. Membresía renovada.'
            : 'Pago registrado. Membresía activada.',
      ));
    } on AppException catch (error) {
      emit(actual.copyWith(
        guardando: false,
        mensajeError: error.message,
      ));
    } catch (_) {
      emit(actual.copyWith(
        guardando: false,
        mensajeError: 'No se pudo registrar el pago.',
      ));
    }
  }
}
