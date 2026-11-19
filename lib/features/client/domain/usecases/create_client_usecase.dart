import '../entities/client_entity.dart';
import '../repositories/client_repository.dart';

class CreateClientUseCase {
  final ClientRepository repository;

  const CreateClientUseCase(this.repository);

  Future<ClientRegistrationResult> call({
    required String nombre,
    required String apellidos,
    required String correo,
    String? password,
    required String fechaNacimiento,
    String? telefono,
    String? objetivos,
    String? lesionesAfecciones,
  }) {
    return repository.createClient(
      nombre: nombre,
      apellidos: apellidos,
      correo: correo,
      password: password,
      fechaNacimiento: fechaNacimiento,
      telefono: telefono,
      objetivos: objetivos,
      lesionesAfecciones: lesionesAfecciones,
    );
  }
}
