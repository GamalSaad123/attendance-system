import '../../../../core/network/api_client.dart';

abstract class CustodyAuditRemoteDataSource {
  Future<dynamic> getMyCustodies();
  Future<dynamic> getCustodyAuditLog(String assignmentId);
}

class CustodyAuditRemoteDataSourceImpl implements CustodyAuditRemoteDataSource {
  final ApiClient _apiClient;
  CustodyAuditRemoteDataSourceImpl(this._apiClient);

  @override
  Future<dynamic> getMyCustodies() async => (await _apiClient.getMyCustodies()).data;
  @override
  Future<dynamic> getCustodyAuditLog(String assignmentId) async => (await _apiClient.getCustodyAuditLog(assignmentId)).data;
}
