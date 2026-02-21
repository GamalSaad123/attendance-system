import '../datasources/contracts_remote_datasource.dart';
import '../../domain/entities/contract_entity.dart';
import '../../domain/repositories/contracts_repository.dart';

/// Implementation of ContractsRepository
class ContractsRepositoryImpl implements ContractsRepository {
  final ContractsRemoteDataSource _remoteDataSource;

  ContractsRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<ContractEntity>> getMyContracts() async {
    return await _remoteDataSource.getMyContracts();
  }

  @override
  Future<ContractEntity> signContract(String id, Map<String, dynamic> signatureData) async {
    return await _remoteDataSource.signContract(id, signatureData);
  }

  @override
  Future<ContractEntity> rejectContract(String id, String reason) async {
    return await _remoteDataSource.rejectContract(id, reason);
  }
}
