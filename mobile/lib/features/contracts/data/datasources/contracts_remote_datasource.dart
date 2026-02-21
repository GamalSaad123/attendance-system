import '../../../../core/network/api_client.dart';
import '../../domain/entities/contract_entity.dart';

/// Remote data source for contracts API calls
class ContractsRemoteDataSource {
  final ApiClient _apiClient;

  ContractsRemoteDataSource(this._apiClient);

  /// Get all contracts for current user
  Future<List<ContractEntity>> getMyContracts() async {
    try {
      final response = await _apiClient.getMyContracts();
      
      if (response.statusCode == 200) {
        final data = response.data;
        final List<dynamic> contracts = data is List 
            ? data 
            : (data is Map && data['data'] != null ? data['data'] as List : []);
        
        return contracts
            .map((json) => ContractEntity.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw Exception('Failed to load contracts: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching contracts: $e');
    }
  }

  /// Sign contract
  Future<ContractEntity> signContract(String id, Map<String, dynamic> signatureData) async {
    try {
      final response = await _apiClient.signContract(id, signatureData);
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        final Map<String, dynamic> contract = data is Map<String, dynamic>
            ? data
            : (data is Map && data['data'] != null ? data['data'] as Map<String, dynamic> : {});
        
        return ContractEntity.fromJson(contract);
      } else {
        throw Exception('Failed to sign contract: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error signing contract: $e');
    }
  }

  /// Reject contract
  Future<ContractEntity> rejectContract(String id, String reason) async {
    try {
      final response = await _apiClient.rejectContract(id, {'rejectionReason': reason});
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = response.data;
        final Map<String, dynamic> contract = data is Map<String, dynamic>
            ? data
            : (data is Map && data['data'] != null ? data['data'] as Map<String, dynamic> : {});
        
        return ContractEntity.fromJson(contract);
      } else {
        throw Exception('Failed to reject contract: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error rejecting contract: $e');
    }
  }
}
