import '../../../membership/domain/entities/membership_entity.dart';
import '../repositories/payment_repository.dart';

class GetPaymentUseCase {
  final PaymentRepository repository;

  const GetPaymentUseCase(this.repository);

  Future<List<SuscripcionEntity>> call(String clienteId) =>
      repository.getPagos(clienteId);
}
