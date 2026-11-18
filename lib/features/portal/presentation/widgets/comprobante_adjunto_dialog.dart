import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/portal_entity.dart';

typedef AbrirEnlace = Future<bool> Function(Uri enlace);

Future<bool> _abrirEnNavegador(Uri enlace) =>
    launchUrl(enlace, mode: LaunchMode.externalApplication);

// Muestra el comprobante adjunto de una solicitud.
// - Imagen (JPG/PNG): se ve dentro de la app.
// - PDF: se abre en el navegador o visor del dispositivo.
// El enlace vence a los pocos minutos; para verlo otra vez se pide uno nuevo.
Future<void> mostrarComprobanteAdjunto(
  BuildContext context, {
  required ComprobanteAdjunto comprobante,
  required String detalle,
  AbrirEnlace? abrirEnlace,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      Future<void> abrir() async {
        var abierto = false;
        try {
          abierto = await (abrirEnlace ?? _abrirEnNavegador)(
            Uri.parse(comprobante.url),
          );
        } catch (_) {
          abierto = false;
        }
        if (!abierto && dialogContext.mounted) {
          ScaffoldMessenger.of(dialogContext).showSnackBar(
            const SnackBar(
              content: Text('No se pudo abrir el comprobante.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
      }

      return AlertDialog(
        title: const Text('Comprobante adjunto'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  detalle,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 12),
                if (comprobante.esPdf)
                  const _AvisoPdf()
                else
                  _Imagen(url: comprobante.url),
                const SizedBox(height: 12),
                const Text(
                  'Por seguridad, este enlace vence en 5 minutos.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: abrir,
            icon: const Icon(Icons.open_in_new),
            label: Text(
              comprobante.esPdf ? 'Abrir PDF' : 'Abrir en el navegador',
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cerrar'),
          ),
        ],
      );
    },
  );
}

class _Imagen extends StatelessWidget {
  final String url;

  const _Imagen({required this.url});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        url,
        semanticLabel: 'Imagen del comprobante de pago',
        fit: BoxFit.contain,
        loadingBuilder: (context, child, progreso) => progreso == null
            ? child
            : const SizedBox(
                height: 200,
                child: Center(child: CircularProgressIndicator()),
              ),
        errorBuilder: (_, _, _) => const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Text(
            'No se pudo mostrar la imagen. Usa "Abrir en el navegador".',
          ),
        ),
      ),
    );
  }
}

class _AvisoPdf extends StatelessWidget {
  const _AvisoPdf();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Row(
        children: [
          Icon(Icons.picture_as_pdf, color: AppColors.error, size: 36),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'El comprobante es un archivo PDF. '
              'Usa "Abrir PDF" para verlo.',
            ),
          ),
        ],
      ),
    );
  }
}
