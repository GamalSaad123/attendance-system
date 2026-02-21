import '../../../../core/network/api_client.dart';

abstract class AuditLogsRemoteDataSource {
  Future<dynamic> getMyAuditLogs(Map<String, dynamic>? params);
  Future<dynamic> getAuditLogById(String id);
}

class AuditLogsRemoteDataSourceImpl implements AuditLogsRemoteDataSource {
  final ApiClient _apiClient;
  AuditLogsRemoteDataSourceImpl(this._apiClient);

  @override
  Future<dynamic> getMyAuditLogs(Map<String, dynamic>? params) async => (await _apiClient.getMyAuditLogs(params)).data;
  @override
  Future<dynamic> getAuditLogById(String id) async => (await _apiClient.getAuditLogById(id)).data;
}
