
import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/format_utils.dart';
import '../../data/sources/sale_remote_data_source.dart';
import '../../services/daily_sales_pdf_service.dart';

// ==========================================
// REPORTES DE VENTAS: DIARIO Y POR PERIODO
// ==========================================

class DailySalesReportPage extends StatefulWidget {
  const DailySalesReportPage({super.key});

  @override
  State<DailySalesReportPage> createState() =>
      _DailySalesReportPageState();
}

class _DailySalesReportPageState
    extends State<DailySalesReportPage> {
  final ApiClient _apiClient = ApiClient();
  late final SaleRemoteDataSource _saleDataSource;

  late DateTime _fechaSeleccionada;
  late DateTimeRange _periodoSeleccionado;
  bool _esPeriodo = false;

  Map<String, dynamic>? _reporte;
  bool _cargando = true;
  String? _error;
  int _numeroSolicitud = 0;

  // Obtener la fecha actual de Costa Rica.
  DateTime _hoyCostaRica() {
    final ahora = DateTime.now()
        .toUtc()
        .subtract(const Duration(hours: 6));

    return DateTime(ahora.year, ahora.month, ahora.day);
  }

  String _formatearFechaApi(DateTime fecha) {
    String dosDigitos(int valor) =>
        valor.toString().padLeft(2, '0');

    return '${fecha.year}-'
        '${dosDigitos(fecha.month)}-'
        '${dosDigitos(fecha.day)}';
  }

  String _formatearFechaVisible(DateTime fecha) {
    String dosDigitos(int valor) =>
        valor.toString().padLeft(2, '0');

    return '${dosDigitos(fecha.day)}/'
        '${dosDigitos(fecha.month)}/'
        '${fecha.year}';
  }

  @override
  void initState() {
    super.initState();

    _saleDataSource = SaleRemoteDataSource(_apiClient);
    _fechaSeleccionada = _hoyCostaRica();
    _periodoSeleccionado = DateTimeRange(
      start: _fechaSeleccionada,
      end: _fechaSeleccionada,
    );

    _cargarReporte();
  }

  // ==========================================
  // CONSULTAR EL REPORTE EN EL BACKEND
  // ==========================================

  Future<void> _cargarReporte() async {
    final solicitudActual = ++_numeroSolicitud;
    final esPeriodo = _esPeriodo;
    final fecha = _formatearFechaApi(_fechaSeleccionada);
    final inicio = _formatearFechaApi(_periodoSeleccionado.start);
    final fin = _formatearFechaApi(_periodoSeleccionado.end);

    setState(() {
      _cargando = true;
      _error = null;
      _reporte = null;
    });

    try {
      final respuesta = esPeriodo
          ? await _saleDataSource.obtenerReportePeriodo(
              fechaInicio: inicio,
              fechaFin: fin,
            )
          : await _saleDataSource.obtenerReporteDiario(fecha);

      if (!respuesta.success) {
        throw Exception(
          respuesta.message.isEmpty
              ? 'No se pudo consultar el reporte.'
              : respuesta.message,
        );
      }

      if (respuesta.data is! Map) {
        throw const FormatException(
          'El servidor devolvió un reporte no válido.',
        );
      }

      final datos = Map<String, dynamic>.from(
        respuesta.data as Map,
      );

      if (!mounted || solicitudActual != _numeroSolicitud) {
        return;
      }

      setState(() {
        _reporte = datos;
        _cargando = false;
      });
    } catch (error) {
      if (!mounted || solicitudActual != _numeroSolicitud) {
        return;
      }

      setState(() {
        _error = error.toString();
        _cargando = false;
      });
    }
  }

  // ==========================================
  // SELECCIONAR FECHA
  // ==========================================

  Future<void> _seleccionarFecha() async {
    final hoy = _hoyCostaRica();

    final fecha = await showDatePicker(
      context: context,
      initialDate: _fechaSeleccionada,
      firstDate: DateTime(2020),
      lastDate: hoy,
      helpText: 'Seleccionar fecha del reporte',
      cancelText: 'Cancelar',
      confirmText: 'Aceptar',
    );

    if (!mounted || fecha == null) return;

    if (fecha.year == _fechaSeleccionada.year &&
        fecha.month == _fechaSeleccionada.month &&
        fecha.day == _fechaSeleccionada.day) {
      return;
    }

    setState(() {
      _fechaSeleccionada = fecha;
    });

    _cargarReporte();
  }

  // ==========================================
  // SELECCIONAR PERIODO
  // ==========================================

  Future<void> _seleccionarPeriodo() async {
    final periodo = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: _hoyCostaRica(),
      initialDateRange: _periodoSeleccionado,
      helpText: 'Seleccionar período de ventas',
      saveText: 'Aceptar',
    );

    if (!mounted || periodo == null) return;

    setState(() {
      _periodoSeleccionado = periodo;
    });
    _cargarReporte();
  }

  void _cambiarModo(bool esPeriodo) {
    if (_esPeriodo == esPeriodo || _exportandoPdf) return;
    setState(() {
      _esPeriodo = esPeriodo;
    });
    _cargarReporte();
  }

  // ==========================================
  // EXPORTAR REPORTE A PDF (DIARIO O POR PERIODO)
  // ==========================================

  bool _exportandoPdf = false;

  Future<void> _exportarPdf() async {
    if (_reporte == null || _cargando || _exportandoPdf) {
      return;
    }

    setState(() {
      _exportandoPdf = true;
    });

    try {
      await DailySalesPdfService.exportarReporte(_reporte!);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No se pudo exportar el PDF: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _exportandoPdf = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _numeroSolicitud++;
    _apiClient.dispose();
    super.dispose();
  }

  // ==========================================
  // INTERFAZ PRINCIPAL
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'Reportes de ventas',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),

        const SizedBox(height: 8),

        const Text(
          'Consulta los ingresos y productos vendidos '
          'en el gimnasio por día o por período.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 14,
          ),
        ),

        const SizedBox(height: 24),

        SegmentedButton<bool>(
          segments: const [
            ButtonSegment<bool>(
              value: false,
              label: Text('Diario'),
              icon: Icon(Icons.today),
            ),
            ButtonSegment<bool>(
              value: true,
              label: Text('Por período'),
              icon: Icon(Icons.date_range),
            ),
          ],
          selected: {_esPeriodo},
          onSelectionChanged: (seleccion) {
            _cambiarModo(seleccion.first);
          },
        ),

        const SizedBox(height: 16),

        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: _esPeriodo
                  ? _seleccionarPeriodo
                  : _seleccionarFecha,
              icon: const Icon(Icons.calendar_month),
              label: Text(
                _esPeriodo
                    ? '${_formatearFechaVisible(_periodoSeleccionado.start)}'
                        ' al ${_formatearFechaVisible(_periodoSeleccionado.end)}'
                    : _formatearFechaVisible(_fechaSeleccionada),
              ),
            ),
            ElevatedButton.icon(
              onPressed: _cargando ? null : _cargarReporte,
              icon: const Icon(Icons.refresh),
              label: const Text('Actualizar reporte'),
            ),
            ElevatedButton.icon(
              onPressed: _reporte == null ||
                      _cargando ||
                      _exportandoPdf
                  ? null
                  : _exportarPdf,
              icon: _exportandoPdf
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.picture_as_pdf),
              label: Text(
                _exportandoPdf ? 'Generando PDF...' : 'Exportar PDF',
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),

        _construirContenido(),
      ],
    );
  }

  // ==========================================
  // ESTADOS DE LA PANTALLA
  // ==========================================

  Widget _construirContenido() {
    if (_cargando) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.primary,
              size: 48,
            ),

            const SizedBox(height: 12),

            const Text(
              'No se pudo cargar el reporte.',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            SelectableText(
              _error!,
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 16),

            ElevatedButton(
              onPressed: _cargarReporte,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    if (_reporte == null) {
      return const Center(
        child: Text('No hay información disponible.'),
      );
    }

    return _construirReporte(_reporte!);
  }

  // ==========================================
  // MOSTRAR RESUMEN DEL REPORTE
  // ==========================================

  Widget _construirReporte(Map<String, dynamic> reporte) {
    final cantidadVentas =
        (reporte['cantidadVentas'] as num?)?.toInt() ?? 0;

    final totalVendido =
        reporte['totalVendido'] ?? '0.00';

    final ingresos = Map<String, dynamic>.from(
      (reporte['ingresosPorMetodo'] as Map?) ?? {},
    );

    final productos = List<Map<String, dynamic>>.from(
      ((reporte['productosVendidos'] as List?) ?? [])
          .map((item) => Map<String, dynamic>.from(item as Map)),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Resumen principal
        LayoutBuilder(
          builder: (context, constraints) {
            final ancho = constraints.maxWidth;
            final columnas = ancho >= 800
                ? 3
                : ancho >= 500
                    ? 2
                    : 1;

            final anchoTarjeta =
                (ancho - (columnas - 1) * 12) / columnas;

            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: anchoTarjeta,
                  child: _tarjetaResumen(
                    'Total vendido',
                    FormatUtils.formatearColones(totalVendido),
                    Icons.payments_outlined,
                  ),
                ),
                SizedBox(
                  width: anchoTarjeta,
                  child: _tarjetaResumen(
                    'Ventas realizadas',
                    '$cantidadVentas',
                    Icons.receipt_long_outlined,
                  ),
                ),
                SizedBox(
                  width: anchoTarjeta,
                  child: _tarjetaResumen(
                    'Unidades vendidas',
                    '${productos.fold<int>(
                      0,
                      (total, producto) =>
                          total +
                          ((producto['cantidadVendida'] as num?)
                                  ?.toInt() ??
                              0),
                    )}',
                    Icons.inventory_2_outlined,
                  ),
                ),
              ],
            );
          },
        ),

        const SizedBox(height: 30),

        const Text(
          'Ingresos por método de pago',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 14),

        _filaIngreso(
          'Efectivo',
          ingresos['efectivo'],
          Icons.money,
        ),

        _filaIngreso(
          'SINPE',
          ingresos['sinpe'],
          Icons.phone_android,
        ),

        _filaIngreso(
          'Tarjeta',
          ingresos['tarjeta'],
          Icons.credit_card,
        ),

        const SizedBox(height: 30),

        const Text(
          'Productos vendidos',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 14),

        if (productos.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'No se registraron productos vendidos '
                  'en el intervalo seleccionado.',
                ),
              ),
            ),
          )
        else
          ...productos.map((producto) {
            final sku = producto['varianteSku'];
            final nombre =
                producto['nombreProducto']?.toString() ??
                    'Producto desconocido';

            final cantidad =
                producto['cantidadVendida'] ?? 0;

            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: const Icon(
                  Icons.inventory_2_outlined,
                  color: AppColors.primary,
                ),
                title: Text(
                  nombre,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: sku == null ||
                        sku.toString().isEmpty
                    ? null
                    : Text('SKU: $sku'),
                trailing: Text(
                  '$cantidad unidades',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          }),

        if (cantidadVentas == 0)
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Center(
              child: Text(
                'No se registraron ventas en el intervalo seleccionado.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
      ],
    );
  }

  // ==========================================
  // TARJETAS Y FILAS REUTILIZABLES
  // ==========================================

  Widget _tarjetaResumen(
    String titulo,
    String valor,
    IconData icono,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              icono,
              color: AppColors.primary,
              size: 28,
            ),
            const SizedBox(height: 12),
            Text(
              titulo,
              style: const TextStyle(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              valor,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filaIngreso(
    String metodo,
    dynamic monto,
    IconData icono,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          icono,
          color: AppColors.primary,
        ),
        title: Text(metodo),
        trailing: Text(
          FormatUtils.formatearColones(monto ?? '0.00'),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
