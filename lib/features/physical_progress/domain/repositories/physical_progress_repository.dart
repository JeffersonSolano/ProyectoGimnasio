import '../entities/physical_progress_entity.dart';

// Operaciones disponibles para las revisiones físicas (HU-15)
abstract class PhysicalProgressRepository {
  // Búsqueda de clientes para el personal (nombre o código)
  Future<List<ProgressClientSummary>> buscarClientes(String texto);

  // Clientes revisados recientemente por el entrenador de la sesión
  Future<List<ProgressClientSummary>> clientesRecientes();

  Future<ProgressHistory> obtenerHistorial(String clienteId);

  Future<PhysicalProgressEntity> obtenerRevision(String id);

  Future<ProgressChartData> obtenerGrafica(String clienteId);

  Future<void> eliminarRevision(String id);

  Future<PhysicalProgressEntity> crearRevision(
    String clienteId,
    Map<String, dynamic> datos,
  );

  Future<PhysicalProgressEntity> actualizarRevision(
    String id,
    Map<String, dynamic> datos,
  );
}
