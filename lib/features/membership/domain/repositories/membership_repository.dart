import '../entities/membership_entity.dart';
import '../../../portal/domain/entities/portal_entity.dart';

abstract class MembershipRepository {
  Future<({MembresiaEstado membresia, List<SuscripcionEntity> suscripciones})>
      getSuscripciones(String clienteId);

  Future<SuscripcionEntity> registrarPago({
    required String clienteId,
    required String planId,
    required String metodoPago,
    String? monto,
    required bool renovar,
    ArchivoComprobante? archivo,
  });
}
