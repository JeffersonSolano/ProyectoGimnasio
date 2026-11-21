import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../physical_progress/presentation/widgets/progress_layout.dart';
import '../../domain/entities/portal_entity.dart';
import '../../domain/repositories/portal_repository.dart';
import '../portal_format.dart';
import '../portal_session.dart';
import '../widgets/portal_card.dart';
import '../widgets/portal_loader.dart';
import 'my_receipts_page.dart';
import 'request_membership_page.dart';

// Pantalla: Mi membresía (estado vigente o vencida e historial)
class MyMembershipPage extends StatefulWidget {
  final String? clienteId;
  final PortalRepository? repositorio;

  const MyMembershipPage({super.key, this.clienteId, this.repositorio});

  @override
  State<MyMembershipPage> createState() => _MyMembershipPageState();
}

class _MyMembershipPageState extends State<MyMembershipPage>
    with PortalSessionMixin {
  @override
  void initState() {
    super.initState();
    iniciarPortal(clienteId: widget.clienteId, repositorio: widget.repositorio);
  }

  Future<MembershipInfo> _cargar() async {
    await verificarSesion();
    return portal.membresia(clienteId);
  }

  // Cambia para volver a cargar después de enviar una solicitud
  int _version = 0;

  Future<void> _solicitar() async {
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

  @override
  Widget build(BuildContext context) {
    return ProgressLayout(
      titulo: 'Mi membresía',
      subtitulo: 'Estado de tu membresía y fechas de vencimiento.',
      child: PortalLoader<MembershipInfo>(
        key: ValueKey(_version),
        cargar: _cargar,
        mensajeError: 'No se pudo cargar tu membresía.',
        builder: (context, datos) => _contenido(datos),
      ),
    );
  }

  Widget _contenido(MembershipInfo datos) {
    return ListView(
      children: [
        MembershipStatusCard(membresia: datos.membresia),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: ElevatedButton.icon(
            onPressed: _solicitar,
            icon: const Icon(Icons.autorenew),
            label: Text(
              datos.membresia.estado == EstadoMembresia.sinMembresia
                  ? 'Solicitar membresía'
                  : 'Renovar membresía',
            ),
          ),
        ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text(
              'Historial de membresías',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (datos.suscripciones.isNotEmpty)
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MyReceiptsPage(
                      clienteId: clienteId,
                      repositorio: widget.repositorio,
                    ),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                ),
                icon: const Icon(Icons.receipt_long_outlined),
                label: const Text('Ver comprobantes'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (datos.suscripciones.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Text(
              'Todavía no tienes membresías registradas.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ...datos.suscripciones.map(
          (s) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _tarjeta(s),
          ),
        ),
      ],
    );
  }

  Widget _tarjeta(SubscriptionRecord s) {
    final ahora = DateTime.now();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);

    final PortalEtiqueta etiqueta;
    if (s.fechaInicio.isAfter(hoy)) {
      etiqueta = PortalEtiqueta('Próxima', Colors.blue.shade700);
    } else if (s.fechaVencimiento.isBefore(hoy)) {
      etiqueta = const PortalEtiqueta('Finalizada', AppColors.textSecondary);
    } else {
      etiqueta = const PortalEtiqueta('En curso', AppColors.success);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.card_membership_outlined,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    s.plan?.descripcion ?? 'Membresía',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                etiqueta,
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 20,
              runSpacing: 12,
              children: [
                PortalDato(
                  'Inicio',
                  PortalFormato.fecha(s.fechaInicio),
                  ancho: 130,
                ),
                PortalDato(
                  'Vencimiento',
                  PortalFormato.fecha(s.fechaVencimiento),
                  ancho: 130,
                ),
                PortalDato(
                  'Monto pagado',
                  PortalFormato.moneda(s.montoPagado),
                  ancho: 130,
                ),
                PortalDato(
                  'Método de pago',
                  PortalFormato.metodoPago(s.metodoPago),
                  ancho: 130,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
