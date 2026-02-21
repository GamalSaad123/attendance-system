import '../../../../core/network/api_client.dart';

abstract class ExpenseClaimsRemoteDataSource {
  Future<dynamic> createExpenseClaim(Map<String, dynamic> data);
  Future<dynamic> getMyExpenseClaims(Map<String, dynamic>? params);
  Future<dynamic> getExpenseClaimById(String id);
  Future<dynamic> cancelExpenseClaim(String id);
  Future<dynamic> getPendingExpenseClaims(Map<String, dynamic>? params);
  Future<dynamic> approveExpenseClaim(String id, {String? notes});
  Future<dynamic> rejectExpenseClaim(String id, {String? notes});
}

class ExpenseClaimsRemoteDataSourceImpl implements ExpenseClaimsRemoteDataSource {
  final ApiClient _apiClient;
  ExpenseClaimsRemoteDataSourceImpl(this._apiClient);

  @override
  Future<dynamic> createExpenseClaim(Map<String, dynamic> data) async => (await _apiClient.createExpenseClaim(data)).data;
  @override
  Future<dynamic> getMyExpenseClaims(Map<String, dynamic>? params) async => (await _apiClient.getMyExpenseClaims(params)).data;
  @override
  Future<dynamic> getExpenseClaimById(String id) async => (await _apiClient.getExpenseClaimById(id)).data;
  @override
  Future<dynamic> cancelExpenseClaim(String id) async => (await _apiClient.cancelExpenseClaim(id)).data;
  @override
  Future<dynamic> getPendingExpenseClaims(Map<String, dynamic>? params) async => (await _apiClient.getPendingExpenseClaims(params)).data;
  @override
  Future<dynamic> approveExpenseClaim(String id, {String? notes}) async => (await _apiClient.approveExpenseClaim(id, notes: notes)).data;
  @override
  Future<dynamic> rejectExpenseClaim(String id, {String? notes}) async => (await _apiClient.rejectExpenseClaim(id, notes: notes)).data;
}
