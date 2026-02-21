import '../../../../core/network/api_client.dart';

abstract class KpiRemoteDataSource {
  Future<dynamic> getMyAssignments({String? cycleId});
  Future<dynamic> getMySummary({String? cycleId});
  Future<dynamic> getAssignmentById(String id);
}

class KpiRemoteDataSourceImpl implements KpiRemoteDataSource {
  final ApiClient _apiClient;
  KpiRemoteDataSourceImpl(this._apiClient);

  @override
  Future<dynamic> getMyAssignments({String? cycleId}) async => (await _apiClient.getMyKPIAssignments(cycleId: cycleId)).data;
  @override
  Future<dynamic> getMySummary({String? cycleId}) async => (await _apiClient.getMyKPISummary(cycleId: cycleId)).data;
  @override
  Future<dynamic> getAssignmentById(String id) async => (await _apiClient.getKPIAssignmentById(id)).data;
}
