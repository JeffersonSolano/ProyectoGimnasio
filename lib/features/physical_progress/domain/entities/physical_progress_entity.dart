// Revisión física de un cliente (colección revisionesProgreso).
// Todas las mediciones son opcionales según la información disponible.
class PhysicalProgressEntity {
  final String id;
  final String clienteId;
  final String? entrenadorId;
  final String entrenadorNombre;
  final DateTime fechaRevision;

  // Peso en kg, estatura en cm y grasa corporal en %
  final double? peso;
  final double? altura;
  final double? grasaCorporal;

  // Otras medidas en cm (cintura, cadera, brazo, ...)
  final Map<String, double> medidasCorporales;

  final String? observaciones;

  const PhysicalProgressEntity({
    required this.id,
    required this.clienteId,
    required this.fechaRevision,
    this.entrenadorId,
    this.entrenadorNombre = '',
    this.peso,
    this.altura,
    this.grasaCorporal,
    this.medidasCorporales = const {},
    this.observaciones,
  });

  // Índice de masa corporal, si hay peso y estatura
  double? get imc {
    if (peso == null || altura == null || altura == 0) return null;
    final metros = altura! / 100;
    return peso! / (metros * metros);
  }

  // Indica si se registraron las mediciones principales
  bool get esCompleta =>
      peso != null && altura != null && grasaCorporal != null;
}

// Datos básicos del cliente (sin información de salud)
class ProgressClientSummary {
  final String id;
  final String codigoCliente;
  final String nombre;
  final String apellidos;
  final String estado;

  // Solo en "revisados recientemente": fecha de la última revisión
  final DateTime? ultimaRevision;

  const ProgressClientSummary({
    required this.id,
    required this.codigoCliente,
    required this.nombre,
    required this.apellidos,
    required this.estado,
    this.ultimaRevision,
  });

  String get nombreCompleto => '$nombre $apellidos'.trim();
  bool get activo => estado == 'activo';
}

// Historial de revisiones de un cliente
class ProgressHistory {
  final ProgressClientSummary cliente;
  final List<PhysicalProgressEntity> revisiones;

  const ProgressHistory({required this.cliente, required this.revisiones});
}

// ===== Gráficas de evolución (HU-17) =====

// Un valor de una medición en una fecha
class ProgressPoint {
  final DateTime fecha;
  final double valor;

  const ProgressPoint({required this.fecha, required this.valor});
}

// Evolución de una medición (peso, grasa, IMC, cintura, ...)
class ProgressSeries {
  final String clave;
  final String nombre;
  final String unidad;

  // Ordenados de la revisión más antigua a la más reciente
  final List<ProgressPoint> puntos;

  const ProgressSeries({
    required this.clave,
    required this.nombre,
    required this.unidad,
    required this.puntos,
  });

  ProgressPoint get inicial => puntos.first;
  ProgressPoint get actual => puntos.last;
  double get cambio => actual.valor - inicial.valor;
}

// Datos para la pantalla "Gráfica de progreso"
class ProgressChartData {
  final ProgressClientSummary cliente;
  final int totalRevisiones;
  final List<ProgressSeries> series;

  const ProgressChartData({
    required this.cliente,
    required this.totalRevisiones,
    required this.series,
  });
}
