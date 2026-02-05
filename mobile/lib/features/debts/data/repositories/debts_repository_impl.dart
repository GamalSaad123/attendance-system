import '../datasources/debts_remote_datasource.dart';
import '../../domain/entities/debt_entity.dart';
import '../../domain/repositories/debts_repository.dart';

/// Implementation of DebtsRepository
class DebtsRepositoryImpl implements DebtsRepository {
  final DebtsRemoteDataSource _remoteDataSource;

  DebtsRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<DebtEntity>> getMyDebts({String? status}) async {
    return await _remoteDataSource.getMyDebts(status: status);
  }

  @override
  Future<TotalDebts> getMyTotalDebts() async {
    return await _remoteDataSource.getMyTotalDebts();
  }
}
