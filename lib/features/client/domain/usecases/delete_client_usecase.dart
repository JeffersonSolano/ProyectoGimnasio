import '../repositories/client_repository.dart';

class DeleteClientUseCase {
  final ClientRepository repository;

  const DeleteClientUseCase(this.repository);

  Future<void> call({required String id}) =>
      repository.deleteClient(id: id);
}
