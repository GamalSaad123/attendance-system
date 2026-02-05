import '../../domain/entities/contract_entity.dart';

/// Abstract repository for contracts
abstract class ContractsRepository {
  /// Get all contracts for current user
  Future<List<ContractEntity>> getMyContracts();

  /// Sign contract
  Future<ContractEntity> signContract(String id, Map<String, dynamic> signatureData);

  /// Reject contract
  Future<ContractEntity> rejectContract(String id, String reason);
}
