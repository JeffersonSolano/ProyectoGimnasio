import '../entities/membership_entity.dart';
import '../repositories/membership_repository.dart';
import '../../../portal/domain/entities/portal_entity.dart';

class RegisterPaymentUseCase {
  final MembershipRepository repository;

  const RegisterPaymentUseCase(this.repository);

  Future<SuscripcionEntity> call({
    required String clienteId,
    required String planId,
    required String metodoPago,
    String? monto,
    bool renovar = false,
    ArchivoComprobante? archivo,
  }) =>
      repository.registrarPago(
        clienteId: clienteId,
        planId: planId,
        metodoPago: metodoPago,
        monto: monto,
        renovar: renovar,
        archivo: archivo,
      );
}
