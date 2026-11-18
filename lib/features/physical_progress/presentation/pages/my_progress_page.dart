import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/physical_progress_entity.dart';
import '../../domain/repositories/physical_progress_repository.dart';
import '../../domain/usecases/get_physical_progress_usecase.dart';
import '../progress_session.dart';
import '../widgets/physical_progress_card.dart';
import '../widgets/progress_layout.dart';
import 'progress_chart_page.dart';

// Pantalla del portal: "Mi progreso" (HU-17).
// El cliente consulta sus revisiones en modo de solo lectura.
class MyProgressPage extends StatefulWidget {
  // Cliente de la sesión. Por defecto se toma de la sesión simulada.
  final String? clienteId;

  // Permite inyectar un repositorio (pruebas)
  final PhysicalProgressRepository? repositorio;

  const MyProgressPage({super.key, this.clienteId, this.repositorio});

  @override
  State<MyProgressPage> createState() => _MyProgressPageState();
}

class _MyProgressPageState extends State<MyProgressPage> {
  ApiClient? _apiClient;
  late final PhysicalProgressRepository _repositorio;
  late final GetPhysicalProgressUseCase _obtener;

  // Cliente de la sesión; si no se indica, se obtiene del login
  late String _clienteId = widget.clienteId ?? '';

  ProgressHistory? _historial;
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();

    if (widget.repositorio != null) {
      _repositorio = widget.repositorio!;
    } else {
      _apiClient = ProgressSession.crearApiClient();
      _repositorio = ProgressSession.crearRepositorio(_apiClient!);
    }
    _obtener = GetPhysicalProgressUseCase(_repositorio);

    _cargar();
  }

  @override
  void dispose() {
    _apiClient?.dispose();
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final apiClient = _apiClient;
      if (_clienteId.isEmpty && apiClient != null) {
        _clienteId = await ProgressSession.obtenerClienteId(apiClient);
      }
      if (_clienteId.isEmpty) {
        throw Exception(
          'No se pudo identificar tu perfil de cliente. '
          'Inicia sesión nuevamente.',
        );
      }

      final historial = await _obtener.historial(_clienteId);
      if (!mounted) return;
      setState(() {
        _historial = historial;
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

  void _verGraficas() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ProgressChartPage(clienteId: _clienteId, repositorio: _repositorio),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final revisiones = _historial?.revisiones ?? const [];

    return ProgressLayout(
      titulo: 'Mi progreso',
      subtitulo:
          'Consulta tus revisiones físicas y tu evolución. '
          'Las mediciones las registra tu entrenador.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ElevatedButton.icon(
            onPressed: revisiones.isEmpty ? null : _verGraficas,
            icon: const Icon(Icons.show_chart),
            label: const Text('Ver gráficas'),
          ),
          const SizedBox(height: 30),
          Expanded(child: _contenido()),
        ],
      ),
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
            const Text('No se pudo cargar tu progreso.'),
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            if (_clienteId.isNotEmpty)
              ElevatedButton(
                onPressed: _cargar,
                child: const Text('Reintentar'),
              ),
          ],
        ),
      );
    }

    final revisiones = _historial!.revisiones;

    if (revisiones.isEmpty) {
      return const Center(
        child: Text(
          'Todavía no tienes revisiones físicas registradas.\n'
          'Tu entrenador las registrará en tus próximas evaluaciones.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    // Revisiones de la más reciente a la más antigua (solo lectura)
    return ListView.separated(
      itemCount: revisiones.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 15),
      itemBuilder: (context, indice) {
        if (indice == 0) return _resumen(revisiones);

        final i = indice - 1;
        return PhysicalProgressCard(
          revision: revisiones[i],
          anterior: i + 1 < revisiones.length ? revisiones[i + 1] : null,
        );
      },
    );
  }

  // Resumen rápido de la evolución
  Widget _resumen(List<PhysicalProgressEntity> revisiones) {
    final conPeso = revisiones.where((r) => r.peso != null).toList();
    String numero(double v) => PhysicalProgressCard.formatearNumero(v);

    String? cambioPeso;
    if (conPeso.length > 1) {
      final cambio = conPeso.first.peso! - conPeso.last.peso!;
      cambioPeso =
          '${cambio > 0 ? '+' : ''}${numero(cambio)} kg desde '
          '${PhysicalProgressCard.formatearFecha(conPeso.last.fechaRevision)}';
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          spacing: 40,
          runSpacing: 16,
          children: [
            _dato('Revisiones', '${revisiones.length}'),
            _dato(
              'Última revisión',
              PhysicalProgressCard.formatearFecha(
                revisiones.first.fechaRevision,
              ),
            ),
            _dato(
              'Peso actual',
              conPeso.isEmpty
                  ? 'Sin dato'
                  : '${numero(conPeso.first.peso!)} kg',
              detalle: cambioPeso,
            ),
          ],
        ),
      ),
    );
  }

  Widget _dato(String titulo, String valor, {String? detalle}) {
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
        if (detalle != null)
          Text(
            detalle,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
      ],
    );
  }
}
