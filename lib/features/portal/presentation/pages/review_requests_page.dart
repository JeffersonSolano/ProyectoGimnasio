import 'package:flutter/material.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../physical_progress/presentation/widgets/progress_layout.dart';
import '../../domain/entities/portal_entity.dart';
import '../../domain/repositories/portal_repository.dart';
import '../../domain/usecases/update_portal_usecase.dart';
import '../portal_format.dart';
import '../portal_session.dart';
import '../widgets/comprobante_adjunto_dialog.dart';
import '../widgets/portal_card.dart';
import '../widgets/portal_loader.dart';

// HU-11: administración y recepción revisan las solicitudes de membresía
class ReviewRequestsPage extends StatefulWidget {
  final PortalRepository? repositorio;
  // Solo para pruebas: cómo se abre un enlace en el navegador
  final AbrirEnlace? abrirEnlace;

  const ReviewRequestsPage({super.key, this.repositorio, this.abrirEnlace});

  @override
  State<ReviewRequestsPage> createState() => _ReviewRequestsPageState();
}

String _mensajeError(Object e) => e is AppException
    ? e.message
    : e.toString().replaceFirst('Exception: ', '');

// 409: otra persona ya la revisó; hay que recargar el listado
bool _yaRevisada(Object e) => e is AppException && e.statusCode == 409;

class _ReviewRequestsPageState extends State<ReviewRequestsPage>
    with PortalSessionMixin {
  late final UpdatePortalUseCase _revision;

  // pendiente | aprobada | rechazada | todas
  String _estado = 'pendiente';
  String _busqueda = '';
  int _version = 0;

  @override
  void initState() {
    super.initState();
    iniciarPortal(repositorio: widget.repositorio);
    _revision = UpdatePortalUseCase(repositorioPortal);
  }

  void _recargar() => setState(() => _version++);

  void _aviso(String texto, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: error ? AppColors.error : AppColors.success,
      ),
    );
  }

  Future<void> _verComprobante(SolicitudRevision s) async {
    try {
      final comprobante = await portal.comprobanteSolicitud(s.id);
      if (!mounted) return;
      await mostrarComprobanteAdjunto(
        context,
        comprobante: comprobante,
        detalle:
            '${s.cliente.nombreCompleto} · '
            '${PortalFormato.moneda(s.monto)} · '
            '${PortalFormato.metodoPago(s.metodoPago)}',
        abrirEnlace: widget.abrirEnlace,
      );
    } catch (e) {
      if (mounted) _aviso(_mensajeError(e), error: true);
    }
  }

  Future<void> _aprobar(SolicitudRevision s) async {
    final resultado = await showDialog<_Resultado<ResultadoAprobacion>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoAprobar(
        solicitud: s,
        aprobar: () => _revision.aprobar(s.id),
        verComprobante: () => _verComprobante(s),
      ),
    );
    if (!mounted || resultado == null) return;
    if (resultado.recargar) _recargar();

    final r = resultado.valor;
    if (r == null) return;

    await showDialog<void>(
      context: context,
      builder: (dialogo) => AlertDialog(
        icon: const Icon(
          Icons.check_circle,
          color: AppColors.success,
          size: 40,
        ),
        title: const Text('Membresía renovada'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Se registró el pago de ${s.cliente.nombreCompleto}.'),
            const SizedBox(height: 12),
            PortalDato('Comprobante interno', r.numeroComprobante),
            const SizedBox(height: 10),
            PortalDato(
              'Vigencia',
              '${PortalFormato.fecha(r.fechaInicio)} al '
                  '${PortalFormato.fecha(r.fechaVencimiento)}',
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogo),
            child: const Text('Entendido'),
          ),
        ],
      ),
    );
  }

  Future<void> _rechazar(SolicitudRevision s) async {
    final resultado = await showDialog<_Resultado<SolicitudRevision>>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DialogoRechazar(
        solicitud: s,
        rechazar: (motivo) => _revision.rechazar(s.id, motivo),
      ),
    );
    if (!mounted || resultado == null) return;
    if (resultado.recargar) _recargar();
    if (resultado.valor != null) {
      _aviso('Solicitud rechazada. El cliente verá el motivo.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ProgressLayout(
      titulo: 'Solicitudes de membresía',
      subtitulo:
          'Revisa el comprobante, verifica el ingreso del pago y '
          'aprueba o rechaza cada solicitud.',
      child: PortalLoader<ListaRevision>(
        key: ValueKey('$_estado-$_version'),
        cargar: () => _revision.listar(_estado),
        mensajeError: 'No se pudieron cargar las solicitudes.',
        builder: (context, datos) => _contenido(datos),
      ),
    );
  }

  List<SolicitudRevision> _filtrar(List<SolicitudRevision> todas) {
    final texto = _busqueda.trim().toLowerCase();
    if (texto.isEmpty) return todas;
    return todas
        .where(
          (s) =>
              s.cliente.nombreCompleto.toLowerCase().contains(texto) ||
              s.cliente.codigoCliente.toLowerCase().contains(texto),
        )
        .toList();
  }

  Widget _contenido(ListaRevision datos) {
    final visibles = _filtrar(datos.solicitudes);

    // Desplazamiento a todo el ancho, contenido centrado
    return LayoutBuilder(
      builder: (context, constraints) {
        final lado = constraints.maxWidth > 960
            ? (constraints.maxWidth - 960) / 2
            : 0.0;

        return RefreshIndicator(
          onRefresh: () async => _recargar(),
          child: ListView(
            padding: EdgeInsets.fromLTRB(lado, 0, lado, 24),
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _chip(
                    'Pendientes (${datos.total(EstadoSolicitud.pendiente)})',
                    'pendiente',
                  ),
                  _chip(
                    'Aprobadas (${datos.total(EstadoSolicitud.aprobada)})',
                    'aprobada',
                  ),
                  _chip(
                    'Rechazadas (${datos.total(EstadoSolicitud.rechazada)})',
                    'rechazada',
                  ),
                  _chip('Todas', 'todas'),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                decoration: const InputDecoration(
                  labelText: 'Buscar por cliente o código',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _busqueda = v),
              ),
              const SizedBox(height: 16),
              if (visibles.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Text(
                    _busqueda.trim().isNotEmpty
                        ? 'Ninguna solicitud coincide con la búsqueda.'
                        : _estado == 'pendiente'
                        ? 'No hay solicitudes pendientes por revisar.'
                        : 'No hay solicitudes con este estado.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                )
              else
                for (final s in visibles) ...[
                  _tarjeta(s),
                  const SizedBox(height: 12),
                ],
            ],
          ),
        );
      },
    );
  }

  Widget _chip(String texto, String estado) {
    return ChoiceChip(
      label: Text(texto),
      selected: _estado == estado,
      onSelected: (_) {
        if (_estado != estado) setState(() => _estado = estado);
      },
    );
  }

  static String _membresia(SolicitudRevision s) {
    final fecha = PortalFormato.fecha(s.vencimientoMembresia);
    return switch (s.estadoMembresia) {
      EstadoMembresia.vigente => 'Vigente hasta $fecha',
      EstadoMembresia.vencida => 'Vencida el $fecha',
      EstadoMembresia.programada => 'Programada (vence $fecha)',
      EstadoMembresia.sinMembresia => 'Sin membresía',
    };
  }

  Widget _tarjeta(SolicitudRevision s) {
    final pendiente = s.estado == EstadoSolicitud.pendiente;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  s.cliente.nombreCompleto.isEmpty
                      ? 'Cliente'
                      : s.cliente.nombreCompleto,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (s.cliente.codigoCliente.isNotEmpty)
                  Text(
                    'Código ${s.cliente.codigoCliente}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                EstadoSolicitudEtiqueta(s.estado),
                PortalEtiqueta(
                  s.tipo == TipoSolicitud.inicio
                      ? 'Inicio de membresía'
                      : 'Renovación',
                  AppColors.textSecondary,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 20,
              runSpacing: 12,
              children: [
                PortalDato(
                  'Plan',
                  s.plan?.descripcion ?? 'Sin dato',
                  ancho: 190,
                ),
                PortalDato('Monto', PortalFormato.moneda(s.monto), ancho: 130),
                PortalDato(
                  'Método de pago',
                  PortalFormato.metodoPago(s.metodoPago),
                  ancho: 130,
                ),
                PortalDato(
                  'Enviada',
                  PortalFormato.fechaHora(s.fechaSolicitud),
                  ancho: 150,
                ),
                PortalDato('Membresía actual', _membresia(s), ancho: 190),
              ],
            ),
            if (!pendiente) ...[const SizedBox(height: 12), _resultado(s)],
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _verComprobante(s),
                  icon: const Icon(Icons.attach_file),
                  label: const Text('Ver comprobante'),
                ),
                if (pendiente) ...[
                  OutlinedButton.icon(
                    onPressed: () => _rechazar(s),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                    ),
                    icon: const Icon(Icons.close),
                    label: const Text('Rechazar'),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _aprobar(s),
                    icon: const Icon(Icons.check),
                    label: const Text('Aprobar'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _resultado(SolicitudRevision s) {
    final revision = [
      if (s.fechaRevision != null) PortalFormato.fechaHora(s.fechaRevision!),
      if (s.revisadoPor != null) 'por ${s.revisadoPor}',
    ].join(' ');

    final aprobada = s.estado == EstadoSolicitud.aprobada;
    final color = aprobada ? AppColors.success : AppColors.error;
    final detalle = aprobada
        ? 'Comprobante ${s.numeroComprobante ?? 'sin número'}'
              '${s.inicioAprobado == null ? '' : ' · vigencia '
                        '${PortalFormato.fecha(s.inicioAprobado)} al '
                        '${PortalFormato.fecha(s.vencimientoAprobado)}'}'
        : 'Motivo: ${s.motivoRechazo ?? 'No se indicó'}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${aprobada ? 'Aprobada' : 'Rechazada'} $revision'.trim(),
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(detalle, style: TextStyle(color: color)),
        ],
      ),
    );
  }
}

// Lo que devuelve un diálogo: el valor si se completó y si hay que recargar
class _Resultado<T> {
  final T? valor;
  final bool recargar;

  const _Resultado(this.valor, {this.recargar = true});
}

// Resumen de la solicitud dentro de los diálogos
class _Resumen extends StatelessWidget {
  final SolicitudRevision solicitud;

  const _Resumen(this.solicitud);

  @override
  Widget build(BuildContext context) {
    final s = solicitud;
    return Wrap(
      spacing: 16,
      runSpacing: 10,
      children: [
        PortalDato('Cliente', s.cliente.nombreCompleto, ancho: 200),
        PortalDato('Plan', s.plan?.descripcion ?? 'Sin dato', ancho: 200),
        PortalDato('Monto', PortalFormato.moneda(s.monto), ancho: 140),
        PortalDato(
          'Método',
          PortalFormato.metodoPago(s.metodoPago),
          ancho: 140,
        ),
      ],
    );
  }
}

class _MensajeError extends StatelessWidget {
  final String texto;

  const _MensajeError(this.texto);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(texto, style: const TextStyle(color: AppColors.error)),
    );
  }
}

class _DialogoAprobar extends StatefulWidget {
  final SolicitudRevision solicitud;
  final Future<ResultadoAprobacion> Function() aprobar;
  final VoidCallback verComprobante;

  const _DialogoAprobar({
    required this.solicitud,
    required this.aprobar,
    required this.verComprobante,
  });

  @override
  State<_DialogoAprobar> createState() => _DialogoAprobarState();
}

class _DialogoAprobarState extends State<_DialogoAprobar> {
  bool _verificado = false;
  bool _enviando = false;
  bool _recargar = false;
  String? _error;

  Future<void> _confirmar() async {
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      final r = await widget.aprobar();
      if (mounted) Navigator.pop(context, _Resultado(r));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _error = _mensajeError(e);
        _recargar = _recargar || _yaRevisada(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.solicitud;
    final cuenta = s.metodoPago == 'sinpe'
        ? 'el SINPE Móvil'
        : 'la cuenta bancaria';

    return AlertDialog(
      title: const Text('Aprobar solicitud'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Resumen(s),
              const SizedBox(height: 14),
              Text(
                'Antes de aprobar, revisa en $cuenta del gimnasio que '
                'ingresó ${PortalFormato.moneda(s.monto)}. Al aprobar se '
                'renueva la membresía y se registra el pago.',
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _enviando ? null : widget.verComprobante,
                icon: const Icon(Icons.attach_file),
                label: const Text('Ver comprobante'),
              ),
              CheckboxListTile(
                value: _verificado,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: _enviando || _recargar
                    ? null
                    : (v) => setState(() => _verificado = v ?? false),
                title: const Text(
                  'Verifiqué que el pago ingresó a la cuenta del gimnasio',
                ),
              ),
              if (_error != null) _MensajeError(_error!),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _enviando
              ? null
              : () => Navigator.pop(
                  context,
                  _Resultado<ResultadoAprobacion>(null, recargar: _recargar),
                ),
          child: Text(_recargar ? 'Cerrar' : 'Cancelar'),
        ),
        if (!_recargar)
          ElevatedButton.icon(
            onPressed: _verificado && !_enviando ? _confirmar : null,
            icon: _enviando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
            label: Text(_enviando ? 'Aprobando...' : 'Aprobar y renovar'),
          ),
      ],
    );
  }
}

class _DialogoRechazar extends StatefulWidget {
  final SolicitudRevision solicitud;
  final Future<SolicitudRevision> Function(String motivo) rechazar;

  const _DialogoRechazar({required this.solicitud, required this.rechazar});

  @override
  State<_DialogoRechazar> createState() => _DialogoRechazarState();
}

class _DialogoRechazarState extends State<_DialogoRechazar> {
  static const _minimo = 5;
  static const _maximo = 300;
  static const _sugerencias = [
    'El pago no ingresó a la cuenta',
    'El monto no coincide con el plan',
    'El comprobante no es legible',
  ];

  final _motivo = TextEditingController();
  bool _enviando = false;
  bool _recargar = false;
  String? _error;

  @override
  void dispose() {
    _motivo.dispose();
    super.dispose();
  }

  bool get _valido => _motivo.text.trim().length >= _minimo;

  Future<void> _confirmar() async {
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      final r = await widget.rechazar(_motivo.text.trim());
      if (mounted) Navigator.pop(context, _Resultado(r));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _enviando = false;
        _error = _mensajeError(e);
        _recargar = _recargar || _yaRevisada(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rechazar solicitud'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Resumen(widget.solicitud),
              const SizedBox(height: 14),
              const Text(
                'La membresía no cambia. El cliente verá este motivo en '
                '"Mis solicitudes".',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final texto in _sugerencias)
                    ActionChip(
                      label: Text(texto),
                      onPressed: _enviando || _recargar
                          ? null
                          : () => setState(() => _motivo.text = texto),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _motivo,
                enabled: !_enviando && !_recargar,
                maxLength: _maximo,
                maxLines: 3,
                minLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Motivo del rechazo',
                  helperText: 'Obligatorio (mínimo $_minimo caracteres)',
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
              if (_error != null) _MensajeError(_error!),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _enviando
              ? null
              : () => Navigator.pop(
                  context,
                  _Resultado<SolicitudRevision>(null, recargar: _recargar),
                ),
          child: Text(_recargar ? 'Cerrar' : 'Cancelar'),
        ),
        if (!_recargar)
          ElevatedButton.icon(
            onPressed: _valido && !_enviando ? _confirmar : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            icon: _enviando
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.close),
            label: Text(_enviando ? 'Rechazando...' : 'Rechazar'),
          ),
      ],
    );
  }
}
