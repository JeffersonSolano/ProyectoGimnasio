import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../physical_progress/presentation/widgets/progress_layout.dart';
import '../../domain/entities/portal_entity.dart';
import '../../domain/repositories/portal_repository.dart';
import '../portal_format.dart';
import '../portal_session.dart';
import '../widgets/portal_card.dart';
import '../widgets/portal_loader.dart';

// Pantalla: Mis comprobantes (pagos confirmados)
class MyReceiptsPage extends StatefulWidget {
  final String? clienteId;
  final PortalRepository? repositorio;

  const MyReceiptsPage({super.key, this.clienteId, this.repositorio});

  @override
  State<MyReceiptsPage> createState() => _MyReceiptsPageState();
}

class _MyReceiptsPageState extends State<MyReceiptsPage>
    with PortalSessionMixin {
  @override
  void initState() {
    super.initState();
    iniciarPortal(clienteId: widget.clienteId, repositorio: widget.repositorio);
  }

  Future<PaymentsInfo> _cargar() async {
    await verificarSesion();
    return portal.pagos(clienteId);
  }

  void _verComprobante(PaymentReceipt pago, PortalClientSummary cliente) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PaymentReceiptView(pago: pago, cliente: cliente),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text('Cerrar'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ProgressLayout(
      titulo: 'Mis comprobantes',
      subtitulo: 'Comprobantes internos de tus pagos confirmados.',
      child: PortalLoader<PaymentsInfo>(
        cargar: _cargar,
        mensajeError: 'No se pudieron cargar tus comprobantes.',
        builder: (context, datos) => _contenido(datos),
      ),
    );
  }

  Widget _contenido(PaymentsInfo datos) {
    if (datos.pagos.isEmpty) {
      return const Center(
        child: Text(
          'Todavía no tienes pagos confirmados.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return ListView.separated(
      itemCount: datos.pagos.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _tarjeta(datos.pagos[i], datos.cliente),
    );
  }

  Widget _tarjeta(PaymentReceipt pago, PortalClientSummary cliente) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.receipt_long_outlined,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pago.numeroComprobante,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        pago.plan?.descripcion ?? 'Membresía',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                Text(
                  PortalFormato.moneda(pago.monto),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 20,
              runSpacing: 12,
              children: [
                PortalDato(
                  'Fecha de pago',
                  PortalFormato.fecha(pago.fechaPago),
                  ancho: 130,
                ),
                PortalDato(
                  'Método de pago',
                  PortalFormato.metodoPago(pago.metodoPago),
                  ancho: 130,
                ),
                PortalDato(
                  'Periodo',
                  '${PortalFormato.fecha(pago.fechaInicio)} al '
                      '${PortalFormato.fecha(pago.fechaVencimiento)}',
                  ancho: 220,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const PortalEtiqueta(
                  'Pago confirmado',
                  AppColors.success,
                  icono: Icons.check_circle_outline,
                ),
                ElevatedButton.icon(
                  onPressed: () => _verComprobante(pago, cliente),
                  icon: const Icon(Icons.visibility_outlined),
                  label: const Text('Ver comprobante'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
