import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/physical_progress_entity.dart';
import 'physical_progress_card.dart';

// Gráfica de líneas de la evolución de una medición.
// Se dibuja con CustomPainter para no agregar dependencias externas.
// Al pasar el mouse o tocar la gráfica se muestra el valor exacto.
class ProgressLineChart extends StatefulWidget {
  final ProgressSeries serie;
  final double altura;

  const ProgressLineChart({super.key, required this.serie, this.altura = 280});

  @override
  State<ProgressLineChart> createState() => _ProgressLineChartState();
}

class _ProgressLineChartState extends State<ProgressLineChart> {
  // Punto resaltado; por defecto, la revisión más reciente
  late int _seleccionado;

  @override
  void initState() {
    super.initState();
    _seleccionado = widget.serie.puntos.length - 1;
  }

  @override
  void didUpdateWidget(ProgressLineChart anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.serie.clave != widget.serie.clave ||
        anterior.serie.puntos.length != widget.serie.puntos.length) {
      _seleccionado = widget.serie.puntos.length - 1;
    }
  }

  void _seleccionarCercano(Offset posicion, _Geometria geometria) {
    final indice = geometria.indiceCercano(posicion.dx);
    if (indice != _seleccionado) setState(() => _seleccionado = indice);
  }

  @override
  Widget build(BuildContext context) {
    final serie = widget.serie;
    final unidad = serie.unidad.isEmpty ? '' : ' ${serie.unidad}';
    String valor(double v) => PhysicalProgressCard.formatearNumero(v);

    return Semantics(
      label:
          'Gráfica de ${serie.nombre}: ${serie.puntos.length} '
          '${serie.puntos.length == 1 ? 'valor' : 'valores'}, '
          'de ${valor(serie.inicial.valor)}$unidad '
          'a ${valor(serie.actual.valor)}$unidad',
      child: SizedBox(
        height: widget.altura,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final geometria = _Geometria(
              serie.puntos,
              Size(constraints.maxWidth, widget.altura),
            );

            return MouseRegion(
              cursor: SystemMouseCursors.precise,
              onHover: (e) => _seleccionarCercano(e.localPosition, geometria),
              child: GestureDetector(
                onTapDown: (e) =>
                    _seleccionarCercano(e.localPosition, geometria),
                onHorizontalDragUpdate: (e) =>
                    _seleccionarCercano(e.localPosition, geometria),
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _GraficaPainter(
                    serie: serie,
                    geometria: geometria,
                    seleccionado: _seleccionado,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// Calcula la posición de cada punto dentro del área de dibujo
class _Geometria {
  static const double margenIzq = 52;
  static const double margenDer = 20;
  static const double margenSup = 20;
  static const double margenInf = 36;

  final List<ProgressPoint> puntos;
  final Size tamano;
  late final double yMin;
  late final double yMax;

  _Geometria(this.puntos, this.tamano) {
    final valores = puntos.map((p) => p.valor);
    var minimo = valores.reduce(math.min);
    var maximo = valores.reduce(math.max);

    if (maximo - minimo < 0.0001) {
      // Un solo valor (o todos iguales): margen alrededor del valor
      final margen = math.max(minimo.abs() * 0.05, 1.0);
      minimo -= margen;
      maximo += margen;
    } else {
      final margen = (maximo - minimo) * 0.15;
      minimo -= margen;
      maximo += margen;
    }

    yMin = puntos.every((p) => p.valor >= 0) ? math.max(0.0, minimo) : minimo;
    yMax = maximo;
  }

  double get ancho => tamano.width - margenIzq - margenDer;
  double get alto => tamano.height - margenSup - margenInf;

  // Borde inferior del área de dibujo
  double get fondo => margenSup + alto;

  double x(int indice) {
    if (puntos.length == 1) return margenIzq + ancho / 2;
    return margenIzq + indice * ancho / (puntos.length - 1);
  }

  double y(double valor) =>
      margenSup + (1 - (valor - yMin) / (yMax - yMin)) * alto;

  Offset punto(int indice) => Offset(x(indice), y(puntos[indice].valor));

  int indiceCercano(double dx) {
    var mejor = 0;
    for (var i = 1; i < puntos.length; i++) {
      if ((x(i) - dx).abs() < (x(mejor) - dx).abs()) mejor = i;
    }
    return mejor;
  }
}

class _GraficaPainter extends CustomPainter {
  final ProgressSeries serie;
  final _Geometria geometria;
  final int seleccionado;

  _GraficaPainter({
    required this.serie,
    required this.geometria,
    required this.seleccionado,
  });

  static const _estiloEje = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 11,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometria;
    final puntos = serie.puntos;

    _dibujarCuadricula(canvas, g);
    _dibujarFechas(canvas, g);

    final posiciones = [for (var i = 0; i < puntos.length; i++) g.punto(i)];

    if (posiciones.length > 1) {
      // Área sombreada bajo la línea
      final area = Path()..moveTo(posiciones.first.dx, g.fondo);
      for (final p in posiciones) {
        area.lineTo(p.dx, p.dy);
      }
      area
        ..lineTo(posiciones.last.dx, g.fondo)
        ..close();
      canvas.drawPath(
        area,
        Paint()..color = AppColors.primary.withValues(alpha: 0.08),
      );

      // Línea de evolución
      final linea = Path()..moveTo(posiciones.first.dx, posiciones.first.dy);
      for (final p in posiciones.skip(1)) {
        linea.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(
        linea,
        Paint()
          ..color = AppColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Línea guía del punto seleccionado
    final actual = posiciones[seleccionado];
    canvas.drawLine(
      Offset(actual.dx, _Geometria.margenSup),
      Offset(actual.dx, g.fondo),
      Paint()
        ..color = AppColors.border
        ..strokeWidth = 1,
    );

    // Puntos
    for (var i = 0; i < posiciones.length; i++) {
      final activo = i == seleccionado;
      canvas.drawCircle(
        posiciones[i],
        activo ? 6 : 4,
        Paint()..color = activo ? AppColors.primary : AppColors.surface,
      );
      canvas.drawCircle(
        posiciones[i],
        activo ? 6 : 4,
        Paint()
          ..color = AppColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }

    _dibujarEtiqueta(canvas, size, actual, puntos[seleccionado]);
  }

  void _dibujarCuadricula(Canvas canvas, _Geometria g) {
    const divisiones = 4;
    final linea = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    final rango = g.yMax - g.yMin;

    for (var i = 0; i <= divisiones; i++) {
      final valor = g.yMin + rango * i / divisiones;
      final y = g.y(valor);

      canvas.drawLine(
        Offset(_Geometria.margenIzq, y),
        Offset(g.tamano.width - _Geometria.margenDer, y),
        linea,
      );

      final texto = _texto(
        rango < 10 ? valor.toStringAsFixed(1) : valor.toStringAsFixed(0),
        _estiloEje,
      );
      texto.paint(
        canvas,
        Offset(_Geometria.margenIzq - texto.width - 8, y - texto.height / 2),
      );
    }
  }

  void _dibujarFechas(Canvas canvas, _Geometria g) {
    final puntos = serie.puntos;
    const anchoEtiqueta = 64.0;

    // Mostrar solo las fechas que caben sin encimarse
    final espacio = puntos.length == 1
        ? double.infinity
        : g.ancho / (puntos.length - 1);
    final paso = math.max(1, (anchoEtiqueta / espacio).ceil());

    for (var i = 0; i < puntos.length; i++) {
      final esUltimo = i == puntos.length - 1;
      if (i % paso != 0 && !esUltimo) continue;
      // Evitar que la última fecha se encime con la anterior mostrada
      if (esUltimo && i % paso != 0 && (i % paso) * espacio < anchoEtiqueta) {
        continue;
      }

      final f = puntos[i].fecha;
      final texto = _texto(
        '${f.day.toString().padLeft(2, '0')}/'
        '${f.month.toString().padLeft(2, '0')}/'
        '${(f.year % 100).toString().padLeft(2, '0')}',
        _estiloEje,
      );

      final dx = (g.x(i) - texto.width / 2).clamp(
        0.0,
        g.tamano.width - texto.width,
      );
      texto.paint(canvas, Offset(dx, g.fondo + 10));
    }
  }

  // Recuadro con el valor y la fecha del punto seleccionado
  void _dibujarEtiqueta(
    Canvas canvas,
    Size size,
    Offset posicion,
    ProgressPoint punto,
  ) {
    final unidad = serie.unidad.isEmpty ? '' : ' ${serie.unidad}';
    final valor = _texto(
      '${PhysicalProgressCard.formatearNumero(punto.valor)}$unidad',
      const TextStyle(
        color: AppColors.white,
        fontSize: 13,
        fontWeight: FontWeight.bold,
      ),
    );
    final fecha = _texto(
      PhysicalProgressCard.formatearFecha(punto.fecha),
      const TextStyle(color: Color(0xFFD1D5DB), fontSize: 11),
    );

    const relleno = 8.0;
    final ancho = math.max(valor.width, fecha.width) + relleno * 2;
    final alto = valor.height + fecha.height + relleno * 2;

    final izquierda = (posicion.dx - ancho / 2)
        .clamp(0.0, math.max(0.0, size.width - ancho))
        .toDouble();
    var arriba = posicion.dy - alto - 12;
    if (arriba < 0) arriba = posicion.dy + 12;

    final caja = RRect.fromRectAndRadius(
      Rect.fromLTWH(izquierda, arriba, ancho, alto),
      const Radius.circular(8),
    );
    canvas.drawRRect(caja, Paint()..color = AppColors.sidebar);

    valor.paint(canvas, Offset(izquierda + relleno, arriba + relleno));
    fecha.paint(
      canvas,
      Offset(izquierda + relleno, arriba + relleno + valor.height),
    );
  }

  TextPainter _texto(String texto, TextStyle estilo) {
    return TextPainter(
      text: TextSpan(text: texto, style: estilo),
      textDirection: TextDirection.ltr,
    )..layout();
  }

  @override
  bool shouldRepaint(_GraficaPainter anterior) =>
      anterior.serie != serie ||
      anterior.seleccionado != seleccionado ||
      anterior.geometria.tamano != geometria.tamano;
}
