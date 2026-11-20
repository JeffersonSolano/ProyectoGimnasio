import '../../domain/entities/class_schedule_entity.dart';

Map<String, dynamic>? _asMap(dynamic valor) {
  return valor is Map ? Map<String, dynamic>.from(valor) : null;
}

String _nombreCompleto(Map<String, dynamic>? datos) {
  if (datos == null) return '';
  return '${datos['nombre'] ?? ''} ${datos['apellidos'] ?? ''}'.trim();
}

class ClassScheduleModel extends ClassScheduleEntity {
  const ClassScheduleModel({
    required super.id,
    required super.tipoClaseId,
    required super.tipoClaseNombre,
    super.tipoClaseActivo,
    required super.entrenadorId,
    required super.entrenadorNombre,
    required super.diaSemana,
    required super.horaInicio,
    required super.horaFin,
    super.observaciones,
    super.activo,
  });

  // El servidor devuelve tipoClaseId y entrenadorId como objetos
  // (con nombre) cuando están "populados", o como texto si no lo están.
  factory ClassScheduleModel.fromJson(Map<String, dynamic> json) {
    final tipo = _asMap(json['tipoClaseId']);
    final entrenador = _asMap(json['entrenadorId']);

    return ClassScheduleModel(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      tipoClaseId:
          tipo?['_id']?.toString() ?? json['tipoClaseId']?.toString() ?? '',
      tipoClaseNombre: tipo?['nombre']?.toString() ?? '',
      tipoClaseActivo: tipo?['activo'] as bool? ?? true,
      entrenadorId: entrenador?['_id']?.toString() ??
          json['entrenadorId']?.toString() ??
          '',
      entrenadorNombre: _nombreCompleto(entrenador),
      diaSemana: (json['diaSemana'] as num?)?.toInt() ?? 1,
      horaInicio: json['horaInicio']?.toString() ?? '',
      horaFin: json['horaFin']?.toString() ?? '',
      observaciones: json['observaciones']?.toString() ?? '',
      activo: json['activo'] as bool? ?? true,
    );
  }
}

class ScheduleOptionsModel extends ScheduleOptionsEntity {
  const ScheduleOptionsModel({
    super.tiposClase,
    super.entrenadores,
    super.puedeAsignarEntrenador,
  });

  factory ScheduleOptionsModel.fromJson(Map<String, dynamic> json) {
    List<ScheduleOptionEntity> leer(dynamic lista) {
      if (lista is! List) return const [];

      return lista.whereType<Map>().map((item) {
        final datos = Map<String, dynamic>.from(item);
        return ScheduleOptionEntity(
          id: datos['_id']?.toString() ?? '',
          nombre: _nombreCompleto(datos),
        );
      }).toList();
    }

    return ScheduleOptionsModel(
      tiposClase: leer(json['tiposClase']),
      entrenadores: leer(json['entrenadores']),
      puedeAsignarEntrenador: json['puedeAsignarEntrenador'] as bool? ?? false,
    );
  }
}