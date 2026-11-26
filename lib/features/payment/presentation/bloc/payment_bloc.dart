import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../client/domain/entities/client_entity.dart';
import '../../../client/domain/usecases/get_client_usecase.dart';
import '../../domain/usecases/get_payment_usecase.dart';
import 'payment_event.dart';
import 'payment_state.dart';

class PaymentBloc extends Bloc<PaymentEvent, PaymentState> {
  final GetClientUseCase getClients;
  final GetPaymentUseCase getPagos;

  List<ClientEntity> _clientes = const [];

  PaymentBloc({
    required this.getClients,
    required this.getPagos,
  }) : super(const PaymentInitial()) {
    on<SearchClientsEvent>(_onSearchClients);
    on<SelectClientEvent>(_onSelectClient);
    on<ClearClientEvent>(_onClearClient);
  }

  Future<void> _onSearchClients(
    SearchClientsEvent event,
    Emitter<PaymentState> emit,
  ) async {
    emit(const PaymentLoading());

    try {
      final texto = event.texto.trim();
      _clientes = await getClients(buscar: texto.isEmpty ? null : texto);
      emit(ClientsReady(_clientes));
    } on AppException catch (error) {
      emit(PaymentError(error.message));
    } catch (_) {
      emit(const PaymentError('No se pudieron buscar los clientes.'));
    }
  }

  Future<void> _onSelectClient(
    SelectClientEvent event,
    Emitter<PaymentState> emit,
  ) async {
    emit(const PaymentLoading());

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

      final pagos = await getPagos(event.clienteId);
      emit(PaymentsReady(cliente: cliente, pagos: pagos));
    } on AppException catch (error) {
      emit(PaymentError(error.message));
    } catch (_) {
      emit(const PaymentError('No se pudieron cargar los pagos.'));
    }
  }

  void _onClearClient(
    ClearClientEvent event,
    Emitter<PaymentState> emit,
  ) {
    emit(const PaymentInitial());
    add(const SearchClientsEvent(''));
  }
}
