import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/physical_progress_entity.dart';

// Tarjeta con los datos de una revisión física del historial
class PhysicalProgressCard extends StatelessWidget {
  final PhysicalProgressEntity revision;

  // Revisión anterior (más antigua) para mostrar la variación de peso
  final PhysicalProgressEntity? anterior;

  // Acciones del personal; si son null no se muestran (portal del cliente)
  final VoidCallback? onEditar;
  final VoidCallback? onEliminar;

  const PhysicalProgressCard({
    super.key,
    required this.revision,
    this.anterior,
    this.onEditar,
    this.onEliminar,
  });

  static String formatearFecha(DateTime fecha) {
    String dos(int n) => n.toString().padLeft(2, '0');
    return '${dos(fecha.day)}/${dos(fecha.month)}/${fecha.year}';
  }

  static String formatearNumero(double valor) {
    return valor == valor.roundToDouble()
        ? valor.toStringAsFixed(0)
        : valor.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final medidas = revision.medidasCorporales.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final angosta = constraints.maxWidth < 420;
            // En teléfonos caben dos recuadros por fila
            final anchoDato = angosta ? (constraints.maxWidth - 12) / 2 : 150.0;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Encabezado: fecha, entrenador y acciones
                Row(
                  children: [
                    const Icon(
                      Icons.event_note_outlined,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatearFecha(revision.fechaRevision),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (revision.entrenadorNombre.isNotEmpty)
                            Text(
                              'Registrada por ${revision.entrenadorNombre}',
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          // En teléfonos, la etiqueta va debajo de la fecha
                          if (!revision.esCompleta && angosta) ...[
                            const SizedBox(height: 6),
                            _chipParcial(),
                          ],
                        ],
                      ),
                    ),
                    if (!revision.esCompleta && !angosta) _chipParcial(),
                    if (onEditar != null)
                      IconButton(
                        tooltip: 'Editar revisión',
                        onPressed: onEditar,
                        icon: const Icon(Icons.edit_outlined),
                      ),
                    if (onEliminar != null)
                      IconButton(
                        tooltip: 'Eliminar revisión',
                        onPressed: onEliminar,
                        icon: const Icon(
                          Icons.delete_outline,
                          color: AppColors.error,
                        ),
                      ),
                  ],
                ),

                const SizedBox(height: 16),

                // Mediciones principales
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _dato(
                      'Peso',
                      revision.peso,
                      'kg',
                      ancho: anchoDato,
                      variacion: _variacionPeso(),
                    ),
                    _dato('Estatura', revision.altura, 'cm', ancho: anchoDato),
                    _dato(
                      'Grasa corporal',
                      revision.grasaCorporal,
                      '%',
                      ancho: anchoDato,
                    ),
                    _dato('IMC', revision.imc, '', ancho: anchoDato),
                  ],
                ),

                if (medidas.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Otras medidas',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: medidas
                        .map(
                          (m) => Chip(
                            label: Text(
                              '${_capitalizar(m.key)}: '
                              '${formatearNumero(m.value)} cm',
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ],

                if ((revision.observaciones ?? '').isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Observaciones',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    revision.observaciones!,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _chipParcial() => Chip(
    label: const Text('Mediciones parciales'),
    backgroundColor: Colors.amber.shade100,
  );

  double? _variacionPeso() {
    final pesoAnterior = anterior?.peso;
    if (revision.peso == null || pesoAnterior == null) return null;
    return revision.peso! - pesoAnterior;
  }

  static String _capitalizar(String texto) =>
      texto.isEmpty ? texto : texto[0].toUpperCase() + texto.substring(1);

  Widget _dato(
    String titulo,
    double? valor,
    String unidad, {
    double ancho = 150,
    double? variacion,
  }) {
    return Container(
      width: ancho,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            valor == null
                ? 'Sin dato'
                : '${formatearNumero(valor)} $unidad'.trim(),
            style: TextStyle(
              fontSize: valor == null ? 14 : 18,
              fontWeight: FontWeight.bold,
              color: valor == null
                  ? AppColors.textSecondary
                  : AppColors.textPrimary,
            ),
          ),
          if (variacion != null && variacion.abs() >= 0.05)
            Text(
              '${variacion > 0 ? '+' : ''}'
              '${formatearNumero(variacion)} $unidad',
              style: TextStyle(
                fontSize: 12,
                color: variacion > 0 ? AppColors.warning : AppColors.success,
              ),
            ),
        ],
      ),
    );
  }
}
