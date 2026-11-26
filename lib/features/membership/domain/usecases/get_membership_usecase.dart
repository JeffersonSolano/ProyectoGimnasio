import '../entities/membership_entity.dart';
import '../repositories/membership_repository.dart';

class GetMembershipUseCase {
  final MembershipRepository repository;

  const GetMembershipUseCase(this.repository);

  Future<({MembresiaEstado membresia, List<SuscripcionEntity> suscripciones})>
      call(String clienteId) => repository.getSuscripciones(clienteId);
}
