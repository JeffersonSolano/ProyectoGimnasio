import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../physical_progress/presentation/widgets/progress_layout.dart';
import '../../domain/entities/portal_entity.dart';
import '../../domain/repositories/portal_repository.dart';
import '../portal_format.dart';
import '../portal_session.dart';
import '../widgets/comprobante_adjunto_dialog.dart';
import '../widgets/portal_card.dart';
import '../widgets/portal_loader.dart';
import 'request_membership_page.dart';

// Pantalla: Mis solicitudes de renovación
class MyRequestsPage extends StatefulWidget {
  final String? clienteId;
  final PortalRepository? repositorio;
  // Solo para pruebas: cómo se abre un enlace en el navegador
  final AbrirEnlace? abrirEnlace;

  const MyRequestsPage({
    super.key,
    this.clienteId,
    this.repositorio,
    this.abrirEnlace,
  });

  @override
  State<MyRequestsPage> createState() => _MyRequestsPageState();
}

class _MyRequestsPageState extends State<MyRequestsPage>
    with PortalSessionMixin {
  // null = todas
  EstadoSolicitud? _filtro;

  @override
  void initState() {
    super.initState();
    iniciarPortal(clienteId: widget.clienteId, repositorio: widget.repositorio);
  }

  Future<RequestsInfo> _cargar() async {
    await verificarSesion();
    return portal.solicitudes(clienteId);
  }

  // El servidor verifica el permiso y entrega un enlace temporal
  Future<void> _verComprobante(RenewalRequest solicitud) async {
    ComprobanteAdjunto? comprobante;
    String? error;

    try {
      comprobante = await portal.comprobanteSolicitud(solicitud.id);
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    }

    if (!mounted) return;

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColors.error),
      );
      return;
    }

    await mostrarComprobanteAdjunto(
      context,
      comprobante: comprobante!,
      detalle: 'Solicitud del ${PortalFormato.fecha(solicitud.fechaSolicitud)}',
      abrirEnlace: widget.abrirEnlace,
    );
  }

  // Cambia para volver a cargar después de enviar una solicitud
  int _version = 0;

  Future<void> _nuevaSolicitud() async {
    final enviada = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RequestMembershipPage(
          clienteId: clienteId,
          repositorio: widget.repositorio,
        ),
      ),
    );
    if (enviada == true && mounted) setState(() => _version++);
  }

  Widget _botonNueva() => ElevatedButton.icon(
    onPressed: _nuevaSolicitud,
    icon: const Icon(Icons.add),
    label: const Text('Nueva solicitud'),
  );

  @override
  Widget build(BuildContext context) {
    return ProgressLayout(
      titulo: 'Mis solicitudes',
      subtitulo: 'Solicitudes de membresía que enviaste y su estado.',
      child: PortalLoader<RequestsInfo>(
        key: ValueKey(_version),
        cargar: _cargar,
        mensajeError: 'No se pudieron cargar tus solicitudes.',
        builder: (context, datos) => _contenido(datos),
      ),
    );
  }

  Widget _contenido(RequestsInfo datos) {
    final todas = datos.solicitudes;

    if (todas.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Todavía no has enviado solicitudes.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            _botonNueva(),
          ],
        ),
      );
    }

    int contar(EstadoSolicitud e) => todas.where((s) => s.estado == e).length;
    final visibles = _filtro == null
        ? todas
        : todas.where((s) => s.estado == _filtro).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _botonNueva(),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _chip('Todas (${todas.length})', null),
            _chip(
              'Pendientes (${contar(EstadoSolicitud.pendiente)})',
              EstadoSolicitud.pendiente,
            ),
            _chip(
              'Aprobadas (${contar(EstadoSolicitud.aprobada)})',
              EstadoSolicitud.aprobada,
            ),
            _chip(
              'Rechazadas (${contar(EstadoSolicitud.rechazada)})',
              EstadoSolicitud.rechazada,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: visibles.isEmpty
              ? const Center(
                  child: Text(
                    'No hay solicitudes con este estado.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                )
              : ListView.separated(
                  itemCount: visibles.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => _tarjeta(visibles[i]),
                ),
        ),
      ],
    );
  }

  Widget _chip(String texto, EstadoSolicitud? estado) {
    return ChoiceChip(
      label: Text(texto),
      selected: _filtro == estado,
      onSelected: (_) => setState(() => _filtro = estado),
    );
  }

  Widget _tarjeta(RenewalRequest s) {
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
                  s.plan?.descripcion ?? 'Renovación',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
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
            const SizedBox(height: 12),
            Wrap(
              spacing: 20,
              runSpacing: 12,
              children: [
                PortalDato(
                  'Enviada',
                  PortalFormato.fecha(s.fechaSolicitud),
                  ancho: 130,
                ),
                PortalDato('Monto', PortalFormato.moneda(s.monto), ancho: 130),
                PortalDato(
                  'Método de pago',
                  PortalFormato.metodoPago(s.metodoPago),
                  ancho: 130,
                ),
                if (s.fechaRevision != null)
                  PortalDato(
                    'Revisada',
                    PortalFormato.fecha(s.fechaRevision),
                    ancho: 130,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            _mensajeEstado(s),
            if (s.tieneComprobante) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () => _verComprobante(s),
                icon: const Icon(Icons.attach_file),
                label: const Text('Ver comprobante adjunto'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _mensajeEstado(RenewalRequest s) {
    final (color, texto) = switch (s.estado) {
      EstadoSolicitud.pendiente => (
        const Color(0xFFB45309),
        'Tu solicitud está en revisión. Te avisaremos cuando se confirme el pago.',
      ),
      EstadoSolicitud.aprobada => (
        AppColors.success,
        'Pago confirmado. El comprobante interno está en "Mis comprobantes".',
      ),
      EstadoSolicitud.rechazada => (
        AppColors.error,
        'Motivo del rechazo: ${s.motivoRechazo ?? 'No se indicó un motivo.'}',
      ),
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(texto, style: TextStyle(color: color)),
    );
  }
}
