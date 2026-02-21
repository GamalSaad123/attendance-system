import '../../../../core/network/api_client.dart';
import '../../domain/entities/debt_entity.dart';

/// Remote data source for debts API calls
class DebtsRemoteDataSource {
  final ApiClient _apiClient;

  DebtsRemoteDataSource(this._apiClient);

  /// Get all debts for current user
  Future<List<DebtEntity>> getMyDebts({String? status}) async {
    try {
      final response = await _apiClient.getMyDebts(status: status);
      
      if (response.statusCode == 200) {
        final data = response.data;
        final List<dynamic> debts = data is List 
            ? data 
            : (data is Map && data['data'] != null ? data['data'] as List : []);
        
        return debts
            .map((json) => DebtEntity.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw Exception('Failed to load debts: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching debts: $e');
    }
  }

  /// Get total debts summary
  Future<TotalDebts> getMyTotalDebts() async {
    try {
      final response = await _apiClient.getMyTotalDebts();
      
      if (response.statusCode == 200) {
        final data = response.data;
        final Map<String, dynamic> totals = data is Map<String, dynamic>
            ? data
            : (data is Map && data['data'] != null ? data['data'] as Map<String, dynamic> : {});
        
        return TotalDebts.fromJson(totals);
      } else {
        throw Exception('Failed to load total debts: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching total debts: $e');
    }
  }
}
