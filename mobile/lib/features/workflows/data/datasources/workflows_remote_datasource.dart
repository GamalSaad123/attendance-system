import '../../../../core/network/api_client.dart';

abstract class WorkflowsRemoteDataSource {
  Future<dynamic> getMyTasks(Map<String, dynamic>? params);
  Future<dynamic> getTaskById(String id);
  Future<dynamic> completeStep(String instanceId, String stepId, Map<String, dynamic> data);
}

class WorkflowsRemoteDataSourceImpl implements WorkflowsRemoteDataSource {
  final ApiClient _apiClient;
  WorkflowsRemoteDataSourceImpl(this._apiClient);

  @override
  Future<dynamic> getMyTasks(Map<String, dynamic>? params) async => (await _apiClient.getMyWorkflowTasks(params)).data;
  @override
  Future<dynamic> getTaskById(String id) async => (await _apiClient.getWorkflowTaskById(id)).data;
  @override
  Future<dynamic> completeStep(String instanceId, String stepId, Map<String, dynamic> data) async => (await _apiClient.completeWorkflowStep(instanceId, stepId, data)).data;
}
