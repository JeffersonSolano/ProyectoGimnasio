import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

// Estructura visual de las pantallas del módulo 3 (título + contenido).
//
// - Dentro de la pantalla principal (HomePage del módulo 1): solo se
//   dibuja el contenido; el menú lateral según el rol y el cierre de
//   sesión los pone HomePage, igual que en el módulo de inventario.
// - Abierta encima de otra pantalla (formulario, gráficas, accesos
//   rápidos): tiene su propia página con el botón "Volver".
//
// Se adapta al ancho: en teléfonos usa menos margen y un título menor.
class ProgressLayout extends StatelessWidget {
  final String titulo;
  final String subtitulo;
  final Widget child;

  // Acción del botón "Volver" (por defecto, cerrar la pantalla)
  final VoidCallback? onVolver;

  // Desactiva "Volver" temporalmente (por ejemplo, mientras se guarda)
  final bool volverDeshabilitado;

  const ProgressLayout({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.child,
    this.onVolver,
    this.volverDeshabilitado = false,
  });

  @override
  Widget build(BuildContext context) {
    final rutaPropia =
        onVolver != null || (ModalRoute.of(context)?.canPop ?? false);

    final contenido = LayoutBuilder(
      builder: (context, constraints) {
        final telefono = constraints.maxWidth < 600;

        return Padding(
          padding: EdgeInsets.all(telefono ? 16 : 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _encabezado(context, telefono, rutaPropia),
              SizedBox(height: telefono ? 16 : 25),
              Expanded(child: child),
            ],
          ),
        );
      },
    );

    if (!rutaPropia) {
      return Material(color: AppColors.background, child: contenido);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(child: contenido),
    );
  }

  Widget _encabezado(BuildContext context, bool telefono, bool rutaPropia) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (rutaPropia) ...[
              IconButton(
                tooltip: 'Volver',
                onPressed: volverDeshabilitado
                    ? null
                    : (onVolver ?? () => Navigator.maybePop(context)),
                icon: const Icon(Icons.arrow_back),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                titulo,
                style: TextStyle(
                  fontSize: telefono ? 22 : 28,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(subtitulo, style: const TextStyle(color: AppColors.textSecondary)),
      ],
    );
  }
}
