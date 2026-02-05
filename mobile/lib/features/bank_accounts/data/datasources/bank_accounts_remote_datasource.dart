import '../../../../core/network/api_client.dart';
import '../../domain/entities/bank_account_entity.dart';

/// Remote data source for bank accounts API calls
class BankAccountsRemoteDataSource {
  final ApiClient _apiClient;

  BankAccountsRemoteDataSource(this._apiClient);

  /// Get all bank accounts for current user
  Future<List<BankAccountEntity>> getMyBankAccounts() async {
    try {
      final response = await _apiClient.getMyBankAccounts();
      
      if (response.statusCode == 200) {
        final data = response.data;
        final List<dynamic> accounts = data is List 
            ? data 
            : (data is Map && data['data'] != null ? data['data'] as List : []);
        
        return accounts
            .map((json) => BankAccountEntity.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw Exception('Failed to load bank accounts: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching bank accounts: $e');
    }
  }

  /// Set a bank account as primary
  Future<void> setPrimary(String accountId) async {
    try {
      final response = await _apiClient.setPrimaryBankAccount(accountId);
      if (response.statusCode != 200) {
        throw Exception('Failed to set primary account: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error setting primary account: $e');
    }
  }

  /// Delete a bank account
  Future<void> deleteBankAccount(String accountId) async {
    try {
      final response = await _apiClient.deleteBankAccount(accountId);
      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Failed to delete bank account: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error deleting bank account: $e');
    }
  }
}
