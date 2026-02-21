import '../../../../core/network/api_client.dart';

abstract class ReportsRemoteDataSource {
  Future<dynamic> getAvailableReports();
  Future<dynamic> getReport(String reportId, Map<String, dynamic>? params);
  Future<dynamic> getMyDashboardSummary();
}

class ReportsRemoteDataSourceImpl implements ReportsRemoteDataSource {
  final ApiClient _apiClient;
  ReportsRemoteDataSourceImpl(this._apiClient);

  @override
  Future<dynamic> getAvailableReports() async => (await _apiClient.getAvailableReports()).data;
  @override
  Future<dynamic> getReport(String reportId, Map<String, dynamic>? params) async => (await _apiClient.getReport(reportId, params)).data;
  @override
  Future<dynamic> getMyDashboardSummary() async => (await _apiClient.getMyDashboardSummary()).data;
}
