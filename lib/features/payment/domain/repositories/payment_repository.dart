import '../../../membership/domain/entities/membership_entity.dart';

abstract class PaymentRepository {
  Future<List<SuscripcionEntity>> getPagos(String clienteId);
}
