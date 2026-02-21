import '../../../../core/network/api_client.dart';

abstract class SalesCommissionRemoteDataSource {
  Future<dynamic> getMyCommissions(Map<String, dynamic>? params);
  Future<dynamic> getMyCommissionSummary({String? period});
}

class SalesCommissionRemoteDataSourceImpl implements SalesCommissionRemoteDataSource {
  final ApiClient _apiClient;
  SalesCommissionRemoteDataSourceImpl(this._apiClient);

  @override
  Future<dynamic> getMyCommissions(Map<String, dynamic>? params) async => (await _apiClient.getMyCommissions(params)).data;
  @override
  Future<dynamic> getMyCommissionSummary({String? period}) async => (await _apiClient.getMyCommissionSummary(period: period)).data;
}
