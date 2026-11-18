import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../physical_progress/presentation/widgets/progress_layout.dart';
import '../../domain/entities/portal_entity.dart';
import '../../domain/repositories/portal_repository.dart';
import '../portal_format.dart';
import '../portal_session.dart';
import '../widgets/portal_card.dart';
import '../widgets/portal_loader.dart';

// Pantalla: Mi perfil (solo lectura)
class MyProfilePage extends StatefulWidget {
  final String? clienteId;
  final PortalRepository? repositorio;

  const MyProfilePage({super.key, this.clienteId, this.repositorio});

  @override
  State<MyProfilePage> createState() => _MyProfilePageState();
}

class _MyProfilePageState extends State<MyProfilePage> with PortalSessionMixin {
  @override
  void initState() {
    super.initState();
    iniciarPortal(clienteId: widget.clienteId, repositorio: widget.repositorio);
  }

  Future<ClientProfile> _cargar() async {
    await verificarSesion();
    return portal.perfil(clienteId);
  }

  @override
  Widget build(BuildContext context) {
    return ProgressLayout(
      titulo: 'Mi perfil',
      subtitulo: 'Tus datos registrados en el gimnasio.',
      child: PortalLoader<ClientProfile>(
        cargar: _cargar,
        mensajeError: 'No se pudo cargar tu perfil.',
        builder: (context, perfil) => _contenido(perfil),
      ),
    );
  }

  Widget _contenido(ClientProfile perfil) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // En teléfonos, un dato por fila
        final ancho = constraints.maxWidth < 600 ? constraints.maxWidth : 240.0;

        return ListView(
          children: [
            PortalSectionCard(
              icono: Icons.person_outline,
              titulo: perfil.nombreCompleto,
              accion: PortalEtiqueta(
                perfil.activo ? 'Cuenta activa' : 'Cuenta inactiva',
                perfil.activo ? AppColors.success : AppColors.textSecondary,
              ),
              child: Wrap(
                spacing: 20,
                runSpacing: 18,
                children: [
                  PortalDato(
                    'Código de cliente',
                    perfil.codigoCliente,
                    ancho: ancho,
                  ),
                  PortalDato(
                    'Correo',
                    perfil.correo.isEmpty ? 'Sin dato' : perfil.correo,
                    ancho: ancho,
                  ),
                  PortalDato(
                    'Teléfono',
                    perfil.telefono ?? 'Sin dato',
                    ancho: ancho,
                  ),
                  PortalDato(
                    'Fecha de nacimiento',
                    PortalFormato.fecha(perfil.fechaNacimiento),
                    ancho: ancho,
                  ),
                  PortalDato(
                    'Cliente desde',
                    PortalFormato.fecha(perfil.fechaRegistro),
                    ancho: ancho,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            PortalSectionCard(
              icono: Icons.flag_outlined,
              titulo: 'Objetivos y salud',
              child: Wrap(
                spacing: 20,
                runSpacing: 18,
                children: [
                  PortalDato(
                    'Objetivos',
                    perfil.objetivos ?? 'Sin registrar',
                    ancho: constraints.maxWidth < 600
                        ? constraints.maxWidth
                        : 360,
                  ),
                  PortalDato(
                    'Lesiones o afecciones',
                    perfil.lesionesAfecciones ?? 'Ninguna registrada',
                    ancho: constraints.maxWidth < 600
                        ? constraints.maxWidth
                        : 360,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
            const Row(
              children: [
                Icon(Icons.info_outline, color: AppColors.textSecondary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Si algún dato es incorrecto, solicita la corrección en '
                    'recepción.',
                    style: TextStyle(color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
