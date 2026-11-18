import '../entities/client_entity.dart';
import '../repositories/client_repository.dart';

class GetClientUseCase {
  final ClientRepository repository;

  const GetClientUseCase(this.repository);

  Future<List<ClientEntity>> call({String? buscar}) =>
      repository.getClients(buscar: buscar);
}
