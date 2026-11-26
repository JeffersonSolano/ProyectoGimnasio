import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../client/data/repositories/client_repository_impl.dart';
import '../../../client/data/sources/client_remote_data_source.dart';
import '../../../client/domain/usecases/get_client_usecase.dart';
import '../../../membership/domain/entities/membership_entity.dart';
import '../../../physical_progress/presentation/widgets/progress_layout.dart';
import '../../../portal/domain/entities/portal_entity.dart';
import '../../../portal/presentation/portal_format.dart';
import '../../../portal/presentation/widgets/comprobante_adjunto_dialog.dart';
import '../../data/repositories/payment_repository_impl.dart';
import '../../data/sources/payment_remote_data_source.dart';
import '../../domain/usecases/get_payment_usecase.dart';
import '../bloc/payment_bloc.dart';
import '../bloc/payment_event.dart';
import '../bloc/payment_state.dart';

// Consulta de pagos e historial del cliente (HU-08).
// Muestra los pagos confirmados con su comprobante interno.
class PaymentPage extends StatefulWidget {
  const PaymentPage({super.key});

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  final _busquedaController = TextEditingController();
  Timer? _esperaBusqueda;

  late final ApiClient _apiClient;
  late final PaymentBloc _bloc;

  @override
  void initState() {
    super.initState();

    _apiClient = ApiClient();

    final clientRepo = ClientRepositoryImpl(
      ClientRemoteDataSource(_apiClient),
    );
    final paymentRepo = PaymentRepositoryImpl(
      PaymentRemoteDataSource(_apiClient),
    );

    _bloc = PaymentBloc(
      getClients: GetClientUseCase(clientRepo),
      getPagos: GetPaymentUseCase(paymentRepo),
    );

    _bloc.add(const SearchClientsEvent(''));
  }

  @override
  void dispose() {
    _esperaBusqueda?.cancel();
    _busquedaController.dispose();
    _bloc.close();
    _apiClient.dispose();
    super.dispose();
  }

  void _alEscribir(String texto) {
    _esperaBusqueda?.cancel();
    _esperaBusqueda = Timer(
      const Duration(milliseconds: 350),
      () => _buscar(texto.trim()),
    );
  }

  void _buscar(String texto) {
    _bloc.add(SearchClientsEvent(texto));
  }

  void _limpiarBusqueda() {
    _busquedaController.clear();
    _buscar('');
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PaymentBloc, PaymentState>(
      bloc: _bloc,
      listener: (context, state) {
        if (state is PaymentError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.red.shade700,
            ),
          );
        }
      },
      builder: (context, state) {
        return ProgressLayout(
          titulo: 'Pagos',
          subtitulo: 'Consulta el historial de pagos de los clientes.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (state is PaymentsReady)
                    IconButton.filledTonal(
                      tooltip: 'Volver a la lista de clientes',
                      onPressed: () {
                        _bloc.add(const ClearClientEvent());
                        _busquedaController.clear();
                      },
                      icon: const Icon(Icons.arrow_back),
                    ),
                  if (state is! PaymentsReady)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 420),
                      child: TextField(
                        controller: _busquedaController,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          labelText: 'Buscar cliente por nombre o código',
                          prefixIcon:
                              const Icon(Icons.person_search_outlined),
                          suffixIcon:
                              _busquedaController.text.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Limpiar búsqueda',
                                      onPressed: _limpiarBusqueda,
                                      icon: const Icon(Icons.close),
                                    ),
                        ),
                        onChanged: _alEscribir,
                        onSubmitted: _buscar,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(child: _contenido(state)),
            ],
          ),
        );
      },
    );
  }

  Widget _contenido(PaymentState state) {
    if (state is PaymentLoading || state is PaymentInitial) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is ClientsReady) {
      if (state.clients.isEmpty) {
        return const Center(child: Text('No se encontraron clientes.'));
      }
      return ListView.separated(
        itemCount: state.clients.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final cliente = state.clients[index];
          return Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.white,
                child: Icon(Icons.person_outline),
              ),
              title: Text(cliente.nombreCompleto),
              subtitle: Text(
                'Código ${cliente.codigoCliente} · ${cliente.correo}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () =>
                  _bloc.add(SelectClientEvent(cliente.id ?? '')),
            ),
          );
        },
      );
    }

    if (state is PaymentsReady) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.white,
                    child: Icon(Icons.person_outline),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.cliente.nombreCompleto,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Código ${state.cliente.codigoCliente}',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Chip(
                    label: Text('${state.pagos.length} pagos'),
                    backgroundColor: Colors.blueGrey.shade50,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: state.pagos.isEmpty
                ? const Center(
                    child: Text('Este cliente no tiene pagos registrados.'),
                  )
                : ListView.separated(
                    itemCount: state.pagos.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) =>
                        _tarjetaPago(state.pagos[index]),
                  ),
          ),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Widget _tarjetaPago(SuscripcionEntity pago) {
    final comprobante = pago.comprobante;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    pago.plan?.nombre ?? 'Plan',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '₡${pago.montoPagado}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                Chip(
                  label: Text(
                    PortalFormato.metodoPago(pago.metodoPago),
                    style: const TextStyle(fontSize: 12),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                Chip(
                  label: Text(
                    pago.estadoPago,
                    style: const TextStyle(fontSize: 12),
                  ),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: Colors.green.shade50,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Fecha de pago: ${PortalFormato.fecha(pago.fechaPago)}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            Text(
              'Vigencia: ${PortalFormato.fecha(pago.fechaInicio)} → '
              '${PortalFormato.fecha(pago.fechaVencimiento)}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (pago.numeroComprobante != null)
              Text(
                'Comprobante ${pago.numeroComprobante}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            if (comprobante != null) ...[
              const SizedBox(height: 8),
              InkWell(
                onTap: () => mostrarComprobanteAdjunto(
                  context,
                  comprobante: ComprobanteAdjunto(
                    url: comprobante.url,
                    formato: comprobante.formato,
                    expiraEn: comprobante.expiraEn,
                  ),
                  detalle: 'Comprobante del pago',
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.receipt_long_outlined,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Ver comprobante (${comprobante.formato.toUpperCase()})',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
