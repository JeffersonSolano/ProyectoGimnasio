import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../physical_progress/presentation/pages/my_progress_page.dart';
import '../../../physical_progress/presentation/widgets/progress_layout.dart';
import '../../domain/entities/portal_entity.dart';
import '../../domain/repositories/portal_repository.dart';
import '../portal_format.dart';
import '../portal_session.dart';
import '../widgets/portal_card.dart';
import '../widgets/portal_loader.dart';
import 'my_membership_page.dart';
import 'my_profile_page.dart';
import 'my_receipts_page.dart';
import 'my_requests_page.dart';
import 'my_schedule_page.dart';
import 'request_membership_page.dart';

// Pantalla: Inicio del portal del cliente (HU-18)
class PortalPage extends StatefulWidget {
  final String? clienteId;
  final PortalRepository? repositorio;

  const PortalPage({super.key, this.clienteId, this.repositorio});

  @override
  State<PortalPage> createState() => _PortalPageState();
}

typedef _Resumen = (MembershipInfo, RequestsInfo, PaymentsInfo);

class _PortalPageState extends State<PortalPage> with PortalSessionMixin {
  @override
  void initState() {
    super.initState();
    iniciarPortal(clienteId: widget.clienteId, repositorio: widget.repositorio);
  }

  Future<_Resumen> _cargar() async {
    await verificarSesion();
    final resultados = await Future.wait([
      portal.membresia(clienteId),
      portal.solicitudes(clienteId),
      portal.pagos(clienteId),
    ]);
    return (
      resultados[0] as MembershipInfo,
      resultados[1] as RequestsInfo,
      resultados[2] as PaymentsInfo,
    );
  }

  void _abrir(Widget pantalla) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => pantalla));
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
      titulo: 'Mi portal',
      subtitulo: 'Consulta tu membresía, tus pagos y tu progreso.',
      child: PortalLoader<_Resumen>(
        key: ValueKey(_version),
        cargar: _cargar,
        mensajeError: 'No se pudo cargar tu información.',
        builder: (context, datos) => _contenido(datos),
      ),
    );
  }

  Widget _contenido(_Resumen datos) {
    final (membresia, solicitudes, pagos) = datos;
    final ultimaSolicitud = solicitudes.solicitudes.isEmpty
        ? null
        : solicitudes.solicitudes.first;
    final ultimoPago = pagos.pagos.isEmpty ? null : pagos.pagos.first;

    return ListView(
      children: [
        Text(
          'Hola, ${membresia.cliente.nombreCompleto}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 16),
        MembershipStatusCard(membresia: membresia.membresia),
        const SizedBox(height: 20),

        LayoutBuilder(
          builder: (context, constraints) {
            final ancho = constraints.maxWidth < 700
                ? constraints.maxWidth
                : (constraints.maxWidth - 15) / 2;

            return Wrap(
              spacing: 15,
              runSpacing: 15,
              children: [
                SizedBox(
                  width: ancho,
                  child: PortalSectionCard(
                    icono: Icons.assignment_outlined,
                    titulo: 'Solicitud más reciente',
                    child: ultimaSolicitud == null
                        ? const Text(
                            'No has enviado solicitudes de renovación.',
                            style: TextStyle(color: AppColors.textSecondary),
                          )
                        : Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              EstadoSolicitudEtiqueta(ultimaSolicitud.estado),
                              Text(
                                'Enviada el '
                                '${PortalFormato.fecha(ultimaSolicitud.fechaSolicitud)}',
                              ),
                            ],
                          ),
                  ),
                ),
                SizedBox(
                  width: ancho,
                  child: PortalSectionCard(
                    icono: Icons.receipt_long_outlined,
                    titulo: 'Último pago',
                    child: ultimoPago == null
                        ? const Text(
                            'Todavía no tienes pagos confirmados.',
                            style: TextStyle(color: AppColors.textSecondary),
                          )
                        : Text(
                            '${PortalFormato.moneda(ultimoPago.monto)} · '
                            '${PortalFormato.fecha(ultimoPago.fechaPago)} · '
                            '${ultimoPago.numeroComprobante}',
                          ),
                  ),
                ),
              ],
            );
          },
        ),

        const SizedBox(height: 25),
        const Text(
          'Accesos rápidos',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _acceso(
              Icons.autorenew,
              membresia.membresia.estado == EstadoMembresia.sinMembresia
                  ? 'Solicitar membresía'
                  : 'Renovar membresía',
              'Plan y comprobante de pago',
              _solicitar,
            ),
            _acceso(
              Icons.person_outline,
              'Mi perfil',
              'Tus datos personales',
              () => _abrir(
                MyProfilePage(
                  clienteId: clienteId,
                  repositorio: widget.repositorio,
                ),
              ),
            ),
            _acceso(
              Icons.card_membership_outlined,
              'Mi membresía',
              'Estado e historial',
              () => _abrir(
                MyMembershipPage(
                  clienteId: clienteId,
                  repositorio: widget.repositorio,
                ),
              ),
            ),
            _acceso(
              Icons.assignment_outlined,
              'Mis solicitudes',
              'Renovaciones enviadas',
              () => _abrir(
                MyRequestsPage(
                  clienteId: clienteId,
                  repositorio: widget.repositorio,
                ),
              ),
            ),
            _acceso(
              Icons.receipt_long_outlined,
              'Mis comprobantes',
              'Pagos confirmados',
              () => _abrir(
                MyReceiptsPage(
                  clienteId: clienteId,
                  repositorio: widget.repositorio,
                ),
              ),
            ),
            _acceso(
              Icons.schedule,
              'Mis horarios',
              'Clases de la semana',
              () => _abrir(MySchedulePage(repositorio: widget.repositorio)),
            ),
            _acceso(
              Icons.monitor_weight_outlined,
              'Mi progreso',
              'Mediciones y gráficas',
              () => _abrir(MyProgressPage(clienteId: clienteId)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _acceso(
    IconData icono,
    String titulo,
    String descripcion,
    VoidCallback onTap,
  ) {
    return SizedBox(
      width: 200,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icono, color: AppColors.primary, size: 28),
                const SizedBox(height: 10),
                Text(
                  titulo,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  descripcion,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
