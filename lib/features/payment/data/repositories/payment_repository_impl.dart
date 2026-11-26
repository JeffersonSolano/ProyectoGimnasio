import '../../../membership/data/models/membership_model.dart';
import '../../../membership/domain/entities/membership_entity.dart';
import '../../domain/repositories/payment_repository.dart';
import '../sources/payment_remote_data_source.dart';

class PaymentRepositoryImpl implements PaymentRepository {
  final PaymentRemoteDataSource remoteDataSource;

  const PaymentRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<SuscripcionEntity>> getPagos(String clienteId) async {
    final response = await remoteDataSource.getPagos(clienteId);
    final data = response.data;
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(MembershipModel.suscripcionFromJson)
        .toList();
  }
}
