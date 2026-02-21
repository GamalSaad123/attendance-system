import '../../../../core/network/api_client.dart';

abstract class LoanPaymentsRemoteDataSource {
  Future<dynamic> getLoanPayments(String advanceId);
  Future<dynamic> getLoanSummary(String advanceId);
  Future<dynamic> getActiveLoans();
}

class LoanPaymentsRemoteDataSourceImpl implements LoanPaymentsRemoteDataSource {
  final ApiClient _apiClient;
  LoanPaymentsRemoteDataSourceImpl(this._apiClient);

  @override
  Future<dynamic> getLoanPayments(String advanceId) async {
    final response = await _apiClient.getLoanPayments(advanceId);
    return response.data;
  }

  @override
  Future<dynamic> getLoanSummary(String advanceId) async {
    final response = await _apiClient.getLoanSummary(advanceId);
    return response.data;
  }

  @override
  Future<dynamic> getActiveLoans() async {
    final response = await _apiClient.getActiveLoans();
    return response.data;
  }
}
