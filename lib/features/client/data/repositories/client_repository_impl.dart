import '../../domain/entities/client_entity.dart';
import '../../domain/repositories/client_repository.dart';
import '../models/client_model.dart';
import '../sources/client_remote_data_source.dart';

class ClientRepositoryImpl implements ClientRepository {
  final ClientRemoteDataSource remoteDataSource;

  const ClientRepositoryImpl(this.remoteDataSource);

  ClientModel _parseCliente(dynamic data) {
    if (data is Map<String, dynamic>) {
      return ClientModel.fromJson(data);
    }
    if (data is Map) {
      return ClientModel.fromJson(Map<String, dynamic>.from(data));
    }
    throw StateError('La respuesta del servidor no contiene el cliente.');
  }

  @override
  Future<List<ClientEntity>> getClients({String? buscar}) async {
    final response = await remoteDataSource.getClients(buscar: buscar);
    final data = response.data;

    if (data is! List) {
      return const [];
    }

    return data
        .whereType<Map>()
        .map<ClientEntity>(
          (item) => ClientModel.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  @override
  Future<ClientRegistrationResult> createClient({
    required String nombre,
    required String apellidos,
    required String correo,
    String? password,
    required String fechaNacimiento,
    String? telefono,
    String? objetivos,
    String? lesionesAfecciones,
  }) async {
    final passwordValida =
        (password != null && password.isNotEmpty) ? password : null;

    final response = await remoteDataSource.createClient({
      'nombre': nombre,
      'apellidos': apellidos,
      'correo': correo,
      'password': ?passwordValida,
      'fechaNacimiento': fechaNacimiento,
      'telefono': ?telefono,
      'objetivos': ?objetivos,
      'lesionesAfecciones': ?lesionesAfecciones,
    });

    final data = response.data;

    if (data is! Map) {
      throw StateError('La respuesta del servidor no contiene el cliente.');
    }

    final mapa = Map<String, dynamic>.from(data);
    final clienteData = mapa['cliente'] ?? mapa['data'];

    return ClientRegistrationResult(
      client: _parseCliente(clienteData),
      passwordInicial: mapa['passwordInicial']?.toString(),
    );
  }

  @override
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
  }) async {
    final response = await remoteDataSource.updateClient(id, {
      'nombre': ?nombre,
      'apellidos': ?apellidos,
      'correo': ?correo,
      'fechaNacimiento': ?fechaNacimiento,
      'telefono': ?telefono,
      'objetivos': ?objetivos,
      'lesionesAfecciones': ?lesionesAfecciones,
      'estado': ?estado,
    });

    return _parseCliente(response.data);
  }

  @override
  Future<void> deleteClient({required String id}) async {
    await remoteDataSource.deleteClient(id);
  }
}
