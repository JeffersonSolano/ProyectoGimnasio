import '../../domain/entities/physical_progress_entity.dart';

// Conversión entre el JSON de la API y las entidades del dominio
class PhysicalProgressModel extends PhysicalProgressEntity {
  const PhysicalProgressModel({
    required super.id,
    required super.clienteId,
    required super.fechaRevision,
    super.entrenadorId,
    super.entrenadorNombre,
    super.peso,
    super.altura,
    super.grasaCorporal,
    super.medidasCorporales,
    super.observaciones,
  });

  factory PhysicalProgressModel.fromJson(Map<String, dynamic> json) {
    // entrenadorId llega con nombre y apellidos (populate)
    final entrenador = json['entrenadorId'];
    String? entrenadorId;
    String entrenadorNombre = '';

    if (entrenador is Map<String, dynamic>) {
      entrenadorId = entrenador['_id']?.toString();
      entrenadorNombre =
          '${entrenador['nombre'] ?? ''} ${entrenador['apellidos'] ?? ''}'
              .trim();
    } else if (entrenador != null) {
      entrenadorId = entrenador.toString();
    }

    final medidas = <String, double>{};
    final medidasJson = json['medidasCorporales'];

    if (medidasJson is Map) {
      medidasJson.forEach((nombre, valor) {
        final numero = _aDouble(valor);
        if (numero != null) medidas[nombre.toString()] = numero;
      });
    }

    return PhysicalProgressModel(
      id: json['_id']?.toString() ?? '',
      clienteId: json['clienteId']?.toString() ?? '',
      entrenadorId: entrenadorId,
      entrenadorNombre: entrenadorNombre,
      fechaRevision:
          DateTime.tryParse(json['fechaRevision']?.toString() ?? '')
              ?.toLocal() ??
          DateTime.now(),
      peso: _aDouble(json['peso']),
      altura: _aDouble(json['altura']),
      grasaCorporal: _aDouble(json['grasaCorporal']),
      medidasCorporales: medidas,
      observaciones: json['observaciones']?.toString(),
    );
  }

  static double? _aDouble(dynamic valor) {
    if (valor is num) return valor.toDouble();
    if (valor is String) return double.tryParse(valor);
    return null;
  }

  // Cuerpo para POST/PUT. En una actualización se envía null para
  // borrar los datos que el entrenador dejó vacíos.
  static Map<String, dynamic> toRequestJson({
    required DateTime fechaRevision,
    double? peso,
    double? altura,
    double? grasaCorporal,
    Map<String, double> medidasCorporales = const {},
    String? observaciones,
  }) {
    final texto = observaciones?.trim() ?? '';

    return {
      'fechaRevision': fechaRevision.toUtc().toIso8601String(),
      'peso': peso,
      'altura': altura,
      'grasaCorporal': grasaCorporal,
      'medidasCorporales': medidasCorporales.isEmpty ? null : medidasCorporales,
      'observaciones': texto.isEmpty ? null : texto,
    };
  }
}

class ProgressClientSummaryModel extends ProgressClientSummary {
  const ProgressClientSummaryModel({
    required super.id,
    required super.codigoCliente,
    required super.nombre,
    required super.apellidos,
    required super.estado,
    super.ultimaRevision,
  });

  factory ProgressClientSummaryModel.fromJson(Map<String, dynamic> json) {
    return ProgressClientSummaryModel(
      id: json['_id']?.toString() ?? '',
      codigoCliente: json['codigoCliente']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      apellidos: json['apellidos']?.toString() ?? '',
      estado: json['estado']?.toString() ?? '',
      ultimaRevision: json['ultimaRevision'] == null
          ? null
          : DateTime.tryParse(json['ultimaRevision'].toString())?.toLocal(),
    );
  }
}

// Respuesta de GET /api/clientes/:id/progreso/grafica
class ProgressChartModel {
  static ProgressChartData fromJson(Map<String, dynamic> json) {
    final series = (json['series'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(_serie)
        .where((serie) => serie.puntos.isNotEmpty)
        .toList();

    return ProgressChartData(
      cliente: ProgressClientSummaryModel.fromJson(
        json['cliente'] as Map<String, dynamic>? ?? const {},
      ),
      totalRevisiones: (json['totalRevisiones'] as num?)?.toInt() ?? 0,
      series: series,
    );
  }

  static ProgressSeries _serie(Map<String, dynamic> json) {
    final puntos = <ProgressPoint>[];

    for (final punto in json['puntos'] as List? ?? const []) {
      if (punto is! Map) continue;
      final fecha = DateTime.tryParse(punto['fecha']?.toString() ?? '');
      final valor = punto['valor'];
      if (fecha == null || valor is! num) continue;
      puntos.add(
        ProgressPoint(fecha: fecha.toLocal(), valor: valor.toDouble()),
      );
    }

    return ProgressSeries(
      clave: json['clave']?.toString() ?? '',
      nombre: json['nombre']?.toString() ?? '',
      unidad: json['unidad']?.toString() ?? '',
      puntos: puntos,
    );
  }
}
