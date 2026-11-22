
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

// ==========================================
// SERVICIO PARA EXPORTAR REPORTES EN PDF
// BERSERKERS GYM - MODULO 4
// ==========================================

class DailySalesPdfService {
  static Future<void> exportarReporte(
    Map<String, dynamic> reporte,
  ) async {
    final documento = pw.Document();

    // Obtener los datos del reporte.
    final fecha = reporte['fecha']?.toString() ?? '';
    final cantidadVentas =
        reporte['cantidadVentas']?.toString() ?? '0';
    final totalVendido =
        reporte['totalVendido']?.toString() ?? '0.00';

    final ingresos = Map<String, dynamic>.from(
      (reporte['ingresosPorMetodo'] as Map?) ?? {},
    );

    final productos = (reporte['productosVendidos'] as List? ?? [])
        .map(
          (item) => Map<String, dynamic>.from(item as Map),
        )
        .toList();

    // Colores del gimnasio.
    const rojo = PdfColor.fromInt(0xFFB71C1C);
    const grisClaro = PdfColor.fromInt(0xFFF2F2F2);

    documento.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),

        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 12),
          margin: const pw.EdgeInsets.only(bottom: 18),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(
                color: rojo,
                width: 2,
              ),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'BERSERKERS GYM',
                style: pw.TextStyle(
                  fontSize: 20,
                  fontWeight: pw.FontWeight.bold,
                  color: rojo,
                ),
              ),
              pw.Text(
                'MODULO 4 - VENTAS',
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
        ),

        footer: (context) => pw.Center(
          child: pw.Text(
            'Berserkers Gym - Pagina '
            '${context.pageNumber} de ${context.pagesCount}',
            style: const pw.TextStyle(
              fontSize: 9,
              color: PdfColors.grey600,
            ),
          ),
        ),

        build: (context) => [
          pw.Text(
            'REPORTE DIARIO DE VENTAS',
            style: pw.TextStyle(
              fontSize: 17,
              fontWeight: pw.FontWeight.bold,
            ),
          ),

          pw.SizedBox(height: 12),

          pw.Text('Fecha: $fecha'),

          pw.SizedBox(height: 24),

          // Resumen general.
          _tituloSeccion('RESUMEN GENERAL', rojo),

          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            color: grisClaro,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Ventas realizadas: $cantidadVentas'),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Total vendido: ${_monto(totalVendido)}',
                  style: pw.TextStyle(
                    fontSize: 15,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 24),

          // Ingresos por forma de pago.
          _tituloSeccion('INGRESOS POR METODO DE PAGO', rojo),

          pw.TableHelper.fromTextArray(
            headers: [
              'Metodo de pago',
              'Ingresos',
            ],
            data: [
              ['Efectivo', _monto(ingresos['efectivo'])],
              ['SINPE', _monto(ingresos['sinpe'])],
              ['Tarjeta', _monto(ingresos['tarjeta'])],
            ],
            headerStyle: pw.TextStyle(
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(
              color: rojo,
            ),
            cellPadding: const pw.EdgeInsets.all(9),
          ),

          pw.SizedBox(height: 24),

          // Productos vendidos.
          _tituloSeccion('PRODUCTOS VENDIDOS', rojo),

          if (productos.isEmpty)
            pw.Text(
              'No se registraron productos vendidos '
              'durante esta fecha.',
            )
          else
            pw.TableHelper.fromTextArray(
              headers: [
                'Producto',
                'SKU',
                'Cantidad',
              ],
              data: productos.map((producto) {
                return [
                  producto['nombreProducto']?.toString() ?? '',
                  producto['varianteSku']?.toString() ?? '-',
                  producto['cantidadVendida']?.toString() ?? '0',
                ];
              }).toList(),
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: rojo,
              ),
              cellPadding: const pw.EdgeInsets.all(8),
            ),

          pw.SizedBox(height: 24),

          pw.Text(
            'Reporte generado por el sistema de gestion '
            'de Berserkers Gym.',
            style: const pw.TextStyle(
              fontSize: 9,
              color: PdfColors.grey600,
            ),
          ),
        ],
      ),
    );

    // Abrir la vista previa / dialogo de impresion.
    await Printing.layoutPdf(
      name: 'Berserkers_Reporte_$fecha.pdf',
      onLayout: (formato) async => documento.save(),
    );
  }

  static pw.Widget _tituloSeccion(
    String titulo,
    PdfColor color,
  ) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 12),
      child: pw.Text(
        titulo,
        style: pw.TextStyle(
          fontSize: 13,
          fontWeight: pw.FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  // Utilizamos CRC para identificar los colones.
  // Evita problemas con el simbolo especial en fuentes PDF.
  static String _monto(dynamic valor) {
    return 'CRC ${valor?.toString() ?? '0.00'}';
  }
}
