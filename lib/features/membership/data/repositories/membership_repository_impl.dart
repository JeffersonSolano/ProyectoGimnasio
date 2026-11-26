import '../../../../core/errors/server_exception.dart';
import '../../../portal/domain/entities/portal_entity.dart';
import '../../domain/entities/membership_entity.dart';
import '../../domain/repositories/membership_repository.dart';
import '../models/membership_model.dart';
import '../sources/membership_remote_data_source.dart';

class MembershipRepositoryImpl implements MembershipRepository {
  final MembershipRemoteDataSource remoteDataSource;

  const MembershipRepositoryImpl(this.remoteDataSource);

  @override
  Future<
      ({
        MembresiaEstado membresia,
        List<SuscripcionEntity> suscripciones
      })> getSuscripciones(String clienteId) async {
    final response = await remoteDataSource.getSuscripciones(clienteId);
    final data = response.data as Map<String, dynamic>;

    final lista = (data['suscripciones'] as List? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(MembershipModel.suscripcionFromJson)
        .toList();

    return (
      membresia: MembershipModel.membresiaFromJson(
        data['membresia'] as Map<String, dynamic>? ?? const {},
      ),
      suscripciones: lista,
    );
  }

  @override
  Future<SuscripcionEntity> registrarPago({
    required String clienteId,
    required String planId,
    required String metodoPago,
    String? monto,
    required bool renovar,
    ArchivoComprobante? archivo,
  }) async {
    final response = await remoteDataSource.registrarPago(
      clienteId: clienteId,
      planId: planId,
      metodoPago: metodoPago,
      monto: monto,
      renovar: renovar,
      archivo: archivo,
    );

    final data = response.data;
    if (data is! Map<String, dynamic>) {
      throw const ServerException('Respuesta inesperada del servidor.');
    }
    return MembershipModel.suscripcionFromJson(
      data['suscripcion'] as Map<String, dynamic>? ?? const {},
    );
  }
}
