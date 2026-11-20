
import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/utils/format_utils.dart';
import '../../data/sources/sale_remote_data_source.dart';
import '../../../../core/theme/app_colors.dart';

class SaleHistoryPage extends StatefulWidget {
  const SaleHistoryPage({super.key});

  @override
  State<SaleHistoryPage> createState() =>
      _SaleHistoryPageState();
}

class _SaleHistoryPageState extends State<SaleHistoryPage> {
  final ApiClient _apiClient = ApiClient();
  late final SaleRemoteDataSource _saleDataSource;

  List<Map<String, dynamic>> _ventas = [];

  int _pagina = 1;
  int _totalPaginas = 1;

  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _saleDataSource = SaleRemoteDataSource(_apiClient);
    _cargarVentas();
  }

  Future<void> _cargarVentas() async {
    setState(() {
      _cargando = true;
      _error = null;
    });

    try {
      final respuesta = await _saleDataSource.obtenerVentas(
        pagina: _pagina,
        limite: 20,
      );

      final datos = respuesta.data as Map<String, dynamic>;
      final ventas = datos['ventas'] as List;
      final paginacion =
          datos['paginacion'] as Map<String, dynamic>;

      if (!mounted) return;

      setState(() {
        _ventas = ventas
            .map((venta) => Map<String, dynamic>.from(venta as Map))
            .toList();

        _totalPaginas =
            (paginacion['totalPaginas'] as num).toInt();

        _cargando = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _cargando = false;
      });
    }
  }

  String _formatearFecha(dynamic valor) {
    final fecha = DateTime.tryParse(valor?.toString() ?? '');

    if (fecha == null) return 'Fecha desconocida';

    final local = fecha.toUtc().subtract(
      const Duration(hours: 6),
    );

    String dosDigitos(int numero) =>
        numero.toString().padLeft(2, '0');

    return '${dosDigitos(local.day)}/'
        '${dosDigitos(local.month)}/'
        '${local.year} '
        '${dosDigitos(local.hour)}:'
        '${dosDigitos(local.minute)}';
  }

  @override
  void dispose() {
    _apiClient.dispose();
    super.dispose();
  }

  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de ventas'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Volver a Ventas',
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            

            const Text(
              'Consulta las ventas registradas en el gimnasio.',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
            ),

            const SizedBox(height: 24),

            Expanded(
              child: _construirContenido(),
            ),
          ],
        ),
      ),
    );
  }


  Widget _construirContenido() {
    if (_cargando) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('No se pudo cargar el historial.\n$_error'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _cargarVentas,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    if (_ventas.isEmpty) {
      return const Center(
        child: Text('No hay ventas registradas.'),
      );
    }

    return Column(
      children: [
        Expanded(
          child: ListView.builder(
            itemCount: _ventas.length,
            itemBuilder: (context, index) {
              final venta = _ventas[index];

              final detalles = venta['detalles'] as List;

              
                  return Card(
                    margin: const EdgeInsets.symmetric(vertical: 6),
                    child: ExpansionTile(
                      leading: const Icon(
                        Icons.receipt_long_outlined,
                        color: AppColors.primary,
                        size: 28,
                      ),
                      iconColor: AppColors.primary,
                      collapsedIconColor: AppColors.textSecondary,
                      title: Text(
                        FormatUtils.formatearColones(
                          venta['total'],
                        ),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),

                  subtitle: Text(
                    '${_formatearFecha(venta['fechaVenta'])} · '
                    '${venta['metodoPago']}',
                  ),
                  children: detalles.map<Widget>((detalle) {
                    final producto =
                        detalle as Map<String, dynamic>;

                    final sku = producto['varianteSku'];

                    return ListTile(
                      title: Text(
                        producto['nombreProducto'].toString(),
                      ),
                      subtitle: Text(
                        'Cantidad: ${producto['cantidad']}'
                        '${sku == null ? '' : ' · SKU: $sku'}',
                      ),
                      trailing: Text(
                        FormatUtils.formatearColones(
                          producto['subtotal'],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 12),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: 'Página anterior',
              onPressed: _pagina > 1 && !_cargando
                  ? () {
                      setState(() => _pagina--);
                      _cargarVentas();
                    }
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),

            Text(
              'Página $_pagina de $_totalPaginas',
            ),

            IconButton(
              tooltip: 'Página siguiente',
              onPressed:
                  _pagina < _totalPaginas && !_cargando
                  ? () {
                      setState(() => _pagina++);
                      _cargarVentas();
                    }
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    );
  }
}
