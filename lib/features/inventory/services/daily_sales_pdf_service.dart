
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

    // ==========================================
    // IDENTIFICAR EL TIPO DE REPORTE
    // ==========================================

    final esPeriodo =
        reporte.containsKey('fechaInicio') &&
        reporte.containsKey('fechaFin');

    final fecha = reporte['fecha']?.toString() ?? '';

    final fechaInicio =
        reporte['fechaInicio']?.toString() ?? '';

    final fechaFin =
        reporte['fechaFin']?.toString() ?? '';

    final tituloReporte = esPeriodo
        ? 'REPORTE DE VENTAS POR PERIODO'
        : 'REPORTE DIARIO DE VENTAS';

    final descripcionFecha = esPeriodo
        ? 'Del ${_formatearFecha(fechaInicio)} '
          'al ${_formatearFecha(fechaFin)}'
        : 'Fecha: ${_formatearFecha(fecha)}';

    final nombreArchivo = esPeriodo
        ? 'Berserkers_Reporte_${fechaInicio}_al_$fechaFin.pdf'
        : 'Berserkers_Reporte_$fecha.pdf';

    // ==========================================
    // OBTENER DATOS DEL REPORTE
    // ==========================================

    final cantidadVentas =
        reporte['cantidadVentas']?.toString() ?? '0';

    final totalVendido =
        reporte['totalVendido']?.toString() ?? '0.00';

    final ingresos = Map<String, dynamic>.from(
      (reporte['ingresosPorMetodo'] as Map?) ?? {},
    );

    final productos =
        (reporte['productosVendidos'] as List? ?? [])
            .map(
              (item) =>
                  Map<String, dynamic>.from(item as Map),
            )
            .toList();

    // Colores del gimnasio.
    const rojo = PdfColor.fromInt(0xFFB71C1C);
    const grisClaro = PdfColor.fromInt(0xFFF2F2F2);

    // ==========================================
    // CREAR DOCUMENTO PDF
    // ==========================================

    documento.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),

        // ENCABEZADO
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
            mainAxisAlignment:
                pw.MainAxisAlignment.spaceBetween,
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
  'SISTEMA DE GESTION',
  style: const pw.TextStyle(
    fontSize: 9,
    color: PdfColors.grey700,
  ),
),
            ],
          ),
        ),

        // PIE DE PAGINA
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

        // CONTENIDO PRINCIPAL
        build: (context) => [
          pw.Text(
            tituloReporte,
            style: pw.TextStyle(
              fontSize: 17,
              fontWeight: pw.FontWeight.bold,
            ),
          ),

          pw.SizedBox(height: 12),

          pw.Text(descripcionFecha),

          pw.SizedBox(height: 24),

          // ==================================
          // RESUMEN GENERAL
          // ==================================

          _tituloSeccion('RESUMEN GENERAL', rojo),

          pw.Container(
            padding: const pw.EdgeInsets.all(14),
            color: grisClaro,
            child: pw.Column(
              crossAxisAlignment:
                  pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Ventas realizadas: $cantidadVentas',
                ),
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

          // ==================================
          // INGRESOS POR METODO DE PAGO
          // ==================================

          _tituloSeccion(
            'INGRESOS POR METODO DE PAGO',
            rojo,
          ),

          pw.TableHelper.fromTextArray(
            headers: [
              'Metodo de pago',
              'Ingresos',
            ],
            data: [
              [
                'Efectivo',
                _monto(ingresos['efectivo']),
              ],
              [
                'SINPE',
                _monto(ingresos['sinpe']),
              ],
              [
                'Tarjeta',
                _monto(ingresos['tarjeta']),
              ],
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

          // ==================================
          // PRODUCTOS VENDIDOS
          // ==================================

          _tituloSeccion('PRODUCTOS VENDIDOS', rojo),

          if (productos.isEmpty)
            pw.Text(
              'No se registraron productos vendidos '
              'durante el intervalo seleccionado.',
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
                  producto['nombreProducto']
                          ?.toString() ??
                      '',
                  producto['varianteSku']
                          ?.toString() ??
                      '-',
                  producto['cantidadVendida']
                          ?.toString() ??
                      '0',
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

    // ==========================================
    // ABRIR VISTA PREVIA / GUARDAR PDF
    // ==========================================

    await Printing.layoutPdf(
      name: nombreArchivo,
      onLayout: (formato) async => documento.save(),
    );
  }

  // ==========================================
  // TITULOS DE SECCION
  // ==========================================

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

  // ==========================================
  // FORMATO DE FECHAS
  // 2026-11-19 -> 19/11/2026
  // ==========================================

  static String _formatearFecha(String fecha) {
    final partes = fecha.split('-');

    if (partes.length != 3 ||
        partes[0].length != 4 ||
        partes[1].length != 2 ||
        partes[2].length != 2) {
      return fecha;
    }

    final anio = partes[0];
    final mes = partes[1];
    final dia = partes[2];

    return '$dia/$mes/$anio';
  }

  // ==========================================
  // FORMATO MONETARIO EN COLONES
  // 26500.00 -> CRC 26.500,00
  // ==========================================

  static String _monto(dynamic valor) {
    final texto = valor?.toString() ?? '0.00';

    final coincidencia = RegExp(
      r'^(-?)(\d+)(?:\.(\d+))?$',
    ).firstMatch(texto);

    if (coincidencia == null) {
      return 'CRC $texto';
    }

    final signo = coincidencia.group(1) ?? '';
    final parteEntera = coincidencia.group(2) ?? '0';

    final decimales = (coincidencia.group(3) ?? '')
        .padRight(2, '0');

    final enteroFormateado = parteEntera.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (coincidencia) => '.',
    );

    return 'CRC $signo$enteroFormateado,$decimales';
  }
}
