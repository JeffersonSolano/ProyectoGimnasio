import '../entities/client_entity.dart';
import '../repositories/client_repository.dart';

class UpdateClientUseCase {
  final ClientRepository repository;

  const UpdateClientUseCase(this.repository);

  Future<ClientEntity> call({
    required String id,
    String? nombre,
    String? apellidos,
    String? correo,
    String? fechaNacimiento,
    String? telefono,
    String? objetivos,
    String? lesionesAfecciones,
    String? estado,
  }) {
    return repository.updateClient(
      id: id,
      nombre: nombre,
      apellidos: apellidos,
      correo: correo,
      fechaNacimiento: fechaNacimiento,
      telefono: telefono,
      objetivos: objetivos,
      lesionesAfecciones: lesionesAfecciones,
      estado: estado,
    );
  }
}
