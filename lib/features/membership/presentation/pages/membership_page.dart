import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../client/data/repositories/client_repository_impl.dart';
import '../../../client/data/sources/client_remote_data_source.dart';
import '../../../client/domain/usecases/get_client_usecase.dart';
import '../../../physical_progress/presentation/widgets/progress_layout.dart';
import '../../../plan/data/repositories/plan_repository_impl.dart';
import '../../../plan/data/sources/plan_remote_data_source.dart';
import '../../../plan/domain/entities/plan_entity.dart';
import '../../../plan/domain/usecases/get_plan_usecase.dart';
import '../../data/repositories/membership_repository_impl.dart';
import '../../data/sources/membership_remote_data_source.dart';
import '../../domain/entities/membership_entity.dart';
import '../../domain/usecases/get_membership_usecase.dart';
import '../../domain/usecases/register_payment_usecase.dart';
import '../bloc/membership_bloc.dart';
import '../bloc/membership_event.dart';
import '../bloc/membership_state.dart';
import '../../../portal/domain/entities/portal_entity.dart';
import '../../../portal/presentation/portal_format.dart';
import '../../../portal/presentation/widgets/comprobante_adjunto_dialog.dart';

// Registro y renovación presencial de membresías (HU-08).
// El recepcionista busca al cliente, ve su estado de membresía
// y registra el pago confirmado (efectivo, SINPE o transferencia).
class MembershipPage extends StatefulWidget {
  const MembershipPage({super.key});

  @override
  State<MembershipPage> createState() => _MembershipPageState();
}

class _MembershipPageState extends State<MembershipPage> {
  final _busquedaController = TextEditingController();
  Timer? _esperaBusqueda;

  late final ApiClient _apiClient;
  late final MembershipBloc _bloc;

  @override
  void initState() {
    super.initState();

    _apiClient = ApiClient();

    final clientRepo = ClientRepositoryImpl(
      ClientRemoteDataSource(_apiClient),
    );
    final planRepo = PlanRepositoryImpl(
      PlanRemoteDataSource(_apiClient),
    );
    final membershipRepo = MembershipRepositoryImpl(
      MembershipRemoteDataSource(_apiClient),
    );

    _bloc = MembershipBloc(
      getClients: GetClientUseCase(clientRepo),
      getSuscripciones: GetMembershipUseCase(membershipRepo),
      getPlanes: GetPlanUseCase(planRepo),
      registrarPago: RegisterPaymentUseCase(membershipRepo),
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

  void _seleccionarCliente(String clienteId) {
    _bloc.add(SelectClientEvent(clienteId));
  }

  void _deseleccionarCliente() {
    _bloc.add(const ClearClientEvent());
    _busquedaController.clear();
  }

  Future<void> _abrirRegistroPago(ClientDetailReady detalle) async {
    final registrado = await showDialog<bool>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: _bloc,
        child: _RegistrarPagoDialog(detalle: detalle),
      ),
    );

    if (registrado == true && mounted) {
      // El estado ya se actualizó en el bloc; solo confirmamos
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pago registrado correctamente.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MembershipBloc, MembershipState>(
      bloc: _bloc,
      listener: (context, state) {
        if (state is MembershipError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.red.shade700,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is ClientDetailReady) {
          return _vistaDetalle(state);
        }
        return _vistaBusqueda(state);
      },
    );
  }

  // ===================== VISTA DE BÚSQUEDA =====================

  Widget _vistaBusqueda(MembershipState state) {
    return ProgressLayout(
      titulo: 'Membresías',
      subtitulo: 'Registra pagos presenciales y activa membresías.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: TextField(
              controller: _busquedaController,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                labelText: 'Buscar cliente por nombre o código',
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
              onSubmitted: _buscar,
            ),
          ),
          const SizedBox(height: 20),
          Expanded(child: _resultados(state)),
        ],
      ),
    );
  }

  Widget _resultados(MembershipState state) {
    if (state is MembershipLoading || state is MembershipInitial) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state is ClientsReady) {
      if (state.clients.isEmpty) {
        return const Center(
          child: Text('No se encontraron clientes.'),
        );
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
                  _seleccionarCliente(cliente.id ?? ''),
            ),
          );
        },
      );
    }

    return const SizedBox.shrink();
  }

  // ===================== VISTA DE DETALLE =====================

  Widget _vistaDetalle(ClientDetailReady detalle) {
    final membresia = detalle.membresia;
    final suscripciones = detalle.suscripciones;

    return ProgressLayout(
      titulo: 'Membresía de ${detalle.cliente.nombreCompleto}',
      subtitulo:
          'Código ${detalle.cliente.codigoCliente} · '
          '${detalle.cliente.correo}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Estado actual de la membresía
          _tarjetaEstado(membresia),
          const SizedBox(height: 16),

          // Acciones
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IconButton.filledTonal(
                tooltip: 'Volver a la lista de clientes',
                onPressed: detalle.guardando ? null : _deseleccionarCliente,
                icon: const Icon(Icons.arrow_back),
              ),
              ElevatedButton.icon(
                onPressed: detalle.guardando
                    ? null
                    : () => _abrirRegistroPago(detalle),
                icon: const Icon(Icons.payments_outlined),
                label: Text(
                  membresia.vigente ? 'Registrar renovación' : 'Registrar pago',
                ),
              ),
            ],
          ),

          if (detalle.mensajeExito != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                detalle.mensajeExito!,
                style: TextStyle(
                  color: Colors.green.shade700,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          if (detalle.mensajeError != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                detalle.mensajeError!,
                style: TextStyle(
                  color: Colors.red.shade700,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

          const SizedBox(height: 20),

          // Historial de pagos/membresías
          Expanded(
            child: suscripciones.isEmpty
                ? const Center(
                    child: Text('Este cliente no tiene pagos registrados.'),
                  )
                : ListView.separated(
                    itemCount: suscripciones.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) =>
                        _tarjetaSuscripcion(suscripciones[index]),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _tarjetaEstado(MembresiaEstado membresia) {
    final (color, textoEstado) = switch (membresia.estado) {
      'vigente' => (Colors.green.shade700, 'Membresía vigente'),
      'vencida' => (Colors.red.shade700, 'Membresía vencida'),
      'programada' => (Colors.orange.shade800, 'Membresía programada'),
      _ => (AppColors.textSecondary, 'Sin membresía'),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.card_membership, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    textoEstado,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
                if (membresia.diasRestantes != null)
                  Chip(
                    label: Text(
                      '${membresia.diasRestantes} días restantes',
                    ),
                    backgroundColor: Colors.green.shade50,
                  ),
              ],
            ),
            if (membresia.plan != null || membresia.fechaVencimiento != null) ...[
              const Divider(height: 24),
              if (membresia.plan != null)
                _fila('Plan', membresia.plan!.nombre),
              if (membresia.fechaVencimiento != null)
                _fila(
                  'Vence',
                  PortalFormato.fecha(membresia.fechaVencimiento!),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tarjetaSuscripcion(SuscripcionEntity suscripcion) {
    final plan = suscripcion.plan;
    final comprobante = suscripcion.comprobante;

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
                    plan?.nombre ?? 'Plan',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Text(
                  '₡${suscripcion.montoPagado}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${suscripcion.metodoPago.toUpperCase()} · '
              '${suscripcion.estadoPago}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 4),
            Text(
              'Pagado: ${_fecha(suscripcion.fechaPago)} · '
              '${_fecha(suscripcion.fechaInicio)} → '
              '${_fecha(suscripcion.fechaVencimiento)}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            if (suscripcion.numeroComprobante != null) ...[
              const SizedBox(height: 4),
              Text(
                'Comprobante ${suscripcion.numeroComprobante}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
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

  Widget _fila(String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              etiqueta,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Expanded(child: Text(valor)),
        ],
      ),
    );
  }

  String _fecha(DateTime? fecha) {
    if (fecha == null) return '—';
    final d = fecha.toLocal();
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/${d.year}';
  }
}

// ===================== DIÁLOGO DE REGISTRO DE PAGO =====================

class _RegistrarPagoDialog extends StatefulWidget {
  final ClientDetailReady detalle;

  const _RegistrarPagoDialog({required this.detalle});

  @override
  State<_RegistrarPagoDialog> createState() => _RegistrarPagoDialogState();
}

class _RegistrarPagoDialogState extends State<_RegistrarPagoDialog> {
  final _formKey = GlobalKey<FormState>();
  final _montoController = TextEditingController();

  PlanEntity? _plan;
  String _metodoPago = 'efectivo';
  ArchivoComprobante? _archivo;

  bool get _esRenovacion => widget.detalle.membresia.vigente;

  bool get _sinpeRequiereArchivo => _metodoPago == 'sinpe';

  @override
  void dispose() {
    _montoController.dispose();
    super.dispose();
  }

  Future<void> _elegirArchivo() async {
    final archivo = await FilePicker.pickFile(
      dialogTitle: 'Comprobante de pago',
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (archivo == null) return;

    final bytes = await archivo.readAsBytes();
    if (!mounted) return;
    setState(() {
      _archivo = ArchivoComprobante(
        nombre: archivo.name,
        bytes: bytes,
      );
    });
  }

  void _confirmar() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_plan == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona un plan.')),
      );
      return;
    }
    if (_sinpeRequiereArchivo && _archivo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Para pagos por SINPE debes adjuntar el comprobante.',
          ),
        ),
      );
      return;
    }

    context.read<MembershipBloc>().add(
          RegisterPaymentEvent(
            clienteId: widget.detalle.cliente.id ?? '',
            planId: _plan!.id ?? '',
            metodoPago: _metodoPago,
            monto: _montoController.text.trim(),
            renovar: _esRenovacion,
            archivo: _archivo,
          ),
        );

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final planes = widget.detalle.planes.where((p) => p.activo).toList();

    return AlertDialog(
      title: Text(_esRenovacion ? 'Registrar renovación' : 'Registrar pago'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Cliente: ${widget.detalle.cliente.nombreCompleto}',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),

                DropdownButtonFormField<PlanEntity>(
                  initialValue: _plan,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Plan',
                    border: OutlineInputBorder(),
                  ),
                  items: planes.map((plan) {
                    return DropdownMenuItem(
                      value: plan,
                      child: Text(
                        '${plan.nombre} — ${plan.duracionMeses} mes(es) '
                        '· ₡${plan.precio}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (valor) {
                    setState(() {
                      _plan = valor;
                      // El monto se toma del precio vigente del plan;
                      // queda editable por si el personal aplica un
                      // ajuste manual.
                      _montoController.text = valor?.precio ?? '';
                    });
                  },
                  validator: (valor) =>
                      valor == null ? 'Selecciona un plan' : null,
                ),
                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  initialValue: _metodoPago,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Método de pago',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'efectivo',
                      child: Text('Efectivo'),
                    ),
                    DropdownMenuItem(
                      value: 'sinpe',
                      child: Text('SINPE'),
                    ),
                    DropdownMenuItem(
                      value: 'transferencia',
                      child: Text('Transferencia'),
                    ),
                  ],
                  onChanged: (valor) {
                    if (valor != null) {
                      setState(() => _metodoPago = valor);
                    }
                  },
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _montoController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  decoration: InputDecoration(
                    labelText: 'Monto',
                    hintText: _plan?.precio ?? 'Precio del plan',
                    border: const OutlineInputBorder(),
                    helperText: _plan == null
                        ? 'Se toma el precio del plan seleccionado.'
                        : 'Se usa el precio del plan (₡${_plan!.precio}); puedes ajustarlo.',
                  ),
                  validator: (valor) {
                    final texto = valor?.trim() ?? '';
                    if (texto.isEmpty) return null;
                    final numero = double.tryParse(texto);
                    if (numero == null || numero < 0.01) {
                      return 'Ingresa un monto válido';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Comprobante: obligatorio para SINPE, opcional para los demás
                OutlinedButton.icon(
                  onPressed: _elegirArchivo,
                  icon: const Icon(Icons.attach_file),
                  label: Text(
                    _archivo == null
                        ? (_sinpeRequiereArchivo
                            ? 'Adjuntar comprobante *'
                            : 'Adjuntar comprobante (opcional)')
                        : 'Cambiar: ${_archivo!.nombre}',
                  ),
                ),
                if (_archivo != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => setState(() => _archivo = null),
                      child: const Text('Quitar archivo'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton.icon(
          onPressed: _confirmar,
          icon: const Icon(Icons.check),
          label: Text(_esRenovacion ? 'Registrar renovación' : 'Registrar pago'),
        ),
      ],
    );
  }
}
