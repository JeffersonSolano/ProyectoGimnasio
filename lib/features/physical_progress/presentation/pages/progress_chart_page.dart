import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/physical_progress_entity.dart';
import '../../domain/repositories/physical_progress_repository.dart';
import '../../domain/usecases/get_physical_progress_usecase.dart';
import '../widgets/physical_progress_card.dart';
import '../widgets/progress_layout.dart';
import '../widgets/progress_line_chart.dart';

// Pantalla: "Gráfica de progreso" (HU-17)
class ProgressChartPage extends StatefulWidget {
  final String clienteId;
  final PhysicalProgressRepository repositorio;

  const ProgressChartPage({
    super.key,
    required this.clienteId,
    required this.repositorio,
  });

  @override
  State<ProgressChartPage> createState() => _ProgressChartPageState();
}

class _ProgressChartPageState extends State<ProgressChartPage> {
  late final _obtener = GetPhysicalProgressUseCase(widget.repositorio);

  ProgressChartData? _datos;
  String? _claveSeleccionada;
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final datos = await _obtener.grafica(widget.clienteId);
      if (!mounted) return;
      setState(() {
        _datos = datos;
        // El peso se muestra primero si existe
        _claveSeleccionada = datos.series.isEmpty
            ? null
            : datos.series.first.clave;
        _cargando = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ProgressLayout(
      titulo: 'Gráfica de progreso',
      subtitulo:
          'Evolución de tus mediciones a partir de tus revisiones '
          'físicas.',
      onVolver: () => Navigator.pop(context),
      child: _contenido(),
    );
  }

  Widget _contenido() {
    if (_cargando) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 45),
            const SizedBox(height: 12),
            const Text('No se pudieron cargar las gráficas.'),
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _cargar, child: const Text('Reintentar')),
          ],
        ),
      );
    }

    final datos = _datos!;

    if (datos.series.isEmpty) {
      return Center(
        child: Text(
          datos.totalRevisiones == 0
              ? 'Todavía no tienes revisiones físicas registradas.'
              : 'Tus revisiones todavía no tienen mediciones para graficar.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    final serie = datos.series.firstWhere(
      (s) => s.clave == _claveSeleccionada,
      orElse: () => datos.series.first,
    );

    return ListView(
      children: [
        // Selector de medición
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: datos.series
              .map(
                (s) => ChoiceChip(
                  label: Text(s.nombre),
                  selected: s.clave == serie.clave,
                  selectedColor: AppColors.primary.withValues(alpha: 0.15),
                  onSelected: (_) =>
                      setState(() => _claveSeleccionada = s.clave),
                ),
              )
              .toList(),
        ),

        const SizedBox(height: 20),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  serie.unidad.isEmpty
                      ? serie.nombre
                      : '${serie.nombre} (${serie.unidad})',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pasa el cursor o toca la gráfica para ver cada valor.',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 20),
                ProgressLineChart(serie: serie),
                if (serie.puntos.length == 1) ...[
                  const SizedBox(height: 16),
                  _aviso(
                    'Solo hay una revisión con esta medición. La línea de '
                    'evolución aparecerá cuando tengas más revisiones.',
                  ),
                ],
              ],
            ),
          ),
        ),

        const SizedBox(height: 15),
        _resumen(serie),
      ],
    );
  }

  Widget _aviso(String texto) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.amber.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppColors.warning),
          const SizedBox(width: 10),
          Expanded(child: Text(texto)),
        ],
      ),
    );
  }

  Widget _resumen(ProgressSeries serie) {
    final unidad = serie.unidad.isEmpty ? '' : ' ${serie.unidad}';
    String numero(double v) => PhysicalProgressCard.formatearNumero(v);
    final cambio = serie.cambio;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          spacing: 40,
          runSpacing: 16,
          children: [
            _dato(
              'Inicial',
              '${numero(serie.inicial.valor)}$unidad',
              PhysicalProgressCard.formatearFecha(serie.inicial.fecha),
            ),
            _dato(
              'Actual',
              '${numero(serie.actual.valor)}$unidad',
              PhysicalProgressCard.formatearFecha(serie.actual.fecha),
            ),
            _dato(
              'Cambio',
              serie.puntos.length == 1
                  ? 'Sin datos'
                  : '${cambio > 0 ? '+' : ''}${numero(cambio)}$unidad',
              'desde la primera revisión',
            ),
            _dato(
              'Registros',
              '${serie.puntos.length}',
              serie.puntos.length == 1 ? 'revisión' : 'revisiones',
            ),
          ],
        ),
      ),
    );
  }

  Widget _dato(String titulo, String valor, String detalle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(titulo, style: const TextStyle(color: AppColors.textSecondary)),
        const SizedBox(height: 4),
        Text(
          valor,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        Text(
          detalle,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
  }
}
