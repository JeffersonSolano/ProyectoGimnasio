import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/portal_entity.dart';
import '../portal_format.dart';

// Tarjeta con título e ícono, en el estilo de las demás pantallas
class PortalSectionCard extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final Widget child;
  final Widget? accion;

  const PortalSectionCard({
    super.key,
    required this.icono,
    required this.titulo,
    required this.child,
    this.accion,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icono, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    titulo,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                ?accion,
              ],
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

// Dato con etiqueta (por ejemplo "Correo" → "ana@correo.com")
class PortalDato extends StatelessWidget {
  final String etiqueta;
  final String valor;
  final double ancho;

  const PortalDato(this.etiqueta, this.valor, {super.key, this.ancho = 220});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: ancho,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            etiqueta,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            valor,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

// Etiqueta de color reutilizable
class PortalEtiqueta extends StatelessWidget {
  final String texto;
  final Color color;
  final IconData? icono;

  const PortalEtiqueta(this.texto, this.color, {super.key, this.icono});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icono != null) ...[
            Icon(icono, size: 16, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            texto,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

// Estado de una solicitud de renovación
class EstadoSolicitudEtiqueta extends StatelessWidget {
  final EstadoSolicitud estado;

  const EstadoSolicitudEtiqueta(this.estado, {super.key});

  @override
  Widget build(BuildContext context) {
    switch (estado) {
      case EstadoSolicitud.pendiente:
        return const PortalEtiqueta(
          'Pendiente',
          Color(0xFFB45309),
          icono: Icons.hourglass_empty,
        );
      case EstadoSolicitud.aprobada:
        return const PortalEtiqueta(
          'Aprobada',
          AppColors.success,
          icono: Icons.check_circle_outline,
        );
      case EstadoSolicitud.rechazada:
        return const PortalEtiqueta(
          'Rechazada',
          AppColors.error,
          icono: Icons.cancel_outlined,
        );
    }
  }
}

// Tarjeta destacada con el estado de la membresía (vigente o vencida)
class MembershipStatusCard extends StatelessWidget {
  final MembershipStatus membresia;

  const MembershipStatusCard({super.key, required this.membresia});

  @override
  Widget build(BuildContext context) {
    final (color, icono, titulo, detalle, nota) = _contenido();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: color,
            foregroundColor: AppColors.white,
            child: Icon(icono),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  titulo,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  detalle,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (membresia.plan != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    membresia.plan!.descripcion,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
                if (nota != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    nota,
                    style: const TextStyle(color: AppColors.textPrimary),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // (color, ícono, título, detalle, nota)
  (Color, IconData, String, String, String?) _contenido() {
    final vence = membresia.fechaVencimiento;

    switch (membresia.estado) {
      case EstadoMembresia.vigente:
        final dias = membresia.diasRestantes ?? 0;
        final fecha = vence == null ? '' : PortalFormato.fechaLarga(vence);

        if (dias == 0) {
          return (
            AppColors.warning,
            Icons.event_available,
            'Membresía vigente',
            'Hoy es tu último día de vigencia ($fecha)',
            'Renueva tu membresía para seguir entrenando sin interrupciones.',
          );
        }

        return (
          dias <= 7 ? AppColors.warning : AppColors.success,
          Icons.verified_outlined,
          'Membresía vigente',
          'Vence el $fecha',
          dias <= 7
              ? 'Te ${dias == 1 ? 'queda' : 'quedan'} ${PortalFormato.dias(dias)}. '
                    'Recuerda renovarla a tiempo.'
              : 'Te ${dias == 1 ? 'queda' : 'quedan'} ${PortalFormato.dias(dias)} '
                    'de membresía.',
        );

      case EstadoMembresia.vencida:
        final dias = membresia.diasVencida ?? 0;
        return (
          AppColors.error,
          Icons.event_busy,
          'Membresía vencida',
          vence == null
              ? 'Tu membresía está vencida'
              : 'Venció el ${PortalFormato.fechaLarga(vence)}'
                    '${dias > 0 ? ' (hace ${PortalFormato.dias(dias)})' : ''}',
          'Tu cuenta sigue activa: puedes ingresar y consultar tu información. '
              'Para volver a entrenar, renueva tu membresía.',
        );

      case EstadoMembresia.programada:
        final inicio = membresia.fechaInicio;
        return (
          Colors.blue.shade700,
          Icons.schedule,
          'Membresía programada',
          inicio == null
              ? 'Tu membresía todavía no inicia'
              : 'Inicia el ${PortalFormato.fechaLarga(inicio)}',
          vence == null ? null : 'Vence el ${PortalFormato.fechaLarga(vence)}.',
        );

      case EstadoMembresia.sinMembresia:
        return (
          AppColors.textSecondary,
          Icons.card_membership_outlined,
          'Sin membresía',
          'Todavía no tienes una membresía registrada',
          'Acércate a recepción para adquirir un plan.',
        );
    }
  }
}

// Comprobante interno de un pago confirmado (para ver o imprimir)
class PaymentReceiptView extends StatelessWidget {
  final PaymentReceipt pago;
  final PortalClientSummary cliente;

  const PaymentReceiptView({
    super.key,
    required this.pago,
    required this.cliente,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Icon(Icons.fitness_center, color: AppColors.primary),
            SizedBox(width: 8),
            Text(
              'GYM',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Comprobante interno de pago',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        Text(
          pago.numeroComprobante,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const Divider(height: 28),
        _fila('Fecha de pago', PortalFormato.fechaHora(pago.fechaPago)),
        _fila('Cliente', cliente.nombreCompleto),
        _fila('Código de cliente', cliente.codigoCliente),
        _fila('Concepto', pago.plan?.descripcion ?? 'Membresía'),
        _fila(
          'Periodo',
          '${PortalFormato.fecha(pago.fechaInicio)} al '
              '${PortalFormato.fecha(pago.fechaVencimiento)}',
        ),
        _fila('Método de pago', PortalFormato.metodoPago(pago.metodoPago)),
        const Divider(height: 28),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Total pagado',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            Text(
              PortalFormato.moneda(pago.monto),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Align(
          alignment: Alignment.centerLeft,
          child: PortalEtiqueta(
            'Pago confirmado',
            AppColors.success,
            icono: Icons.check_circle_outline,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Documento interno del gimnasio. No sustituye una factura electrónica.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
  }

  Widget _fila(String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              etiqueta,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
