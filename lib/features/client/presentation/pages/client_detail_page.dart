import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/client_entity.dart';
import 'client_form_page.dart';

// Detalle de un cliente. Devuelve true al padre si se editó.
class ClientDetailPage extends StatelessWidget {
  final ClientEntity client;

  const ClientDetailPage({super.key, required this.client});

  String _formatearFecha(DateTime? fecha) {
    if (fecha == null) return 'No registrada';
    final d = fecha.toLocal();
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/'
        '${d.year}';
  }

  Future<void> _editar(BuildContext context) async {
    final guardado = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => ClientFormPage(cliente: client)),
    );

    if (guardado == true && context.mounted) {
      Navigator.of(context).pop(true);
    }
  }

  Widget _fila(String etiqueta, String valor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              etiqueta,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              valor.isEmpty ? '—' : valor,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activo = client.estado == 'activo';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(client.nombreCompleto),
        actions: [
          IconButton(
            tooltip: 'Editar cliente',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _editar(context),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor:
                                  AppColors.primary.withValues(alpha: 0.12),
                              child: Text(
                                client.codigoCliente.isNotEmpty
                                    ? client.codigoCliente.substring(0, 2)
                                    : '?',
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    client.nombreCompleto,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Código ${client.codigoCliente}',
                                    style: const TextStyle(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Chip(
                              label: Text(activo ? 'Activo' : 'Inactivo'),
                              backgroundColor: activo
                                  ? Colors.green.shade100
                                  : Colors.grey.shade300,
                            ),
                          ],
                        ),
                        const Divider(height: 32),
                        _fila('Correo', client.correo),
                        _fila('Teléfono', client.telefono),
                        _fila(
                          'Fecha de nacimiento',
                          _formatearFecha(client.fechaNacimiento),
                        ),
                        _fila('Estado', activo ? 'Activo' : 'Inactivo'),
                        _fila(
                          'Fecha de registro',
                          _formatearFecha(client.fechaRegistro),
                        ),
                        _fila('Objetivos', client.objetivos),
                        _fila(
                          'Lesiones o afecciones',
                          client.lesionesAfecciones,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => _editar(context),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Editar información'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
