import '../entities/client_entity.dart';

abstract class ClientRepository {
  Future<List<ClientEntity>> getClients({String? buscar});

  Future<ClientRegistrationResult> createClient({
    required String nombre,
    required String apellidos,
    required String correo,
    String? password,
    required String fechaNacimiento,
    String? telefono,
    String? objetivos,
    String? lesionesAfecciones,
  });

  Future<ClientEntity> updateClient({
    required String id,
    String? nombre,
    String? apellidos,
    String? correo,
    String? fechaNacimiento,
    String? telefono,
    String? objetivos,
    String? lesionesAfecciones,
    String? estado,
  });

  Future<void> deleteClient({required String id});
}
