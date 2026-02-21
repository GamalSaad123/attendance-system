import '../../../../core/network/api_client.dart';

abstract class ExcusesRemoteDataSource {
  Future<dynamic> createExcuse(Map<String, dynamic> data);
  Future<dynamic> getMyExcuses(Map<String, dynamic>? params);
  Future<dynamic> getExcuseById(String id);
  Future<dynamic> cancelExcuse(String id);
  Future<dynamic> getPendingExcuses(Map<String, dynamic>? params);
  Future<dynamic> getExcuseStats();
  Future<dynamic> managerDecision(String id, String decision, {String? notes});
  Future<dynamic> hrDecision(String id, String decision, {String? notes});
}

class ExcusesRemoteDataSourceImpl implements ExcusesRemoteDataSource {
  final ApiClient _apiClient;
  ExcusesRemoteDataSourceImpl(this._apiClient);

  @override
  Future<dynamic> createExcuse(Map<String, dynamic> data) async {
    final response = await _apiClient.createAttendanceExcuse(data);
    return response.data;
  }

  @override
  Future<dynamic> getMyExcuses(Map<String, dynamic>? params) async {
    final response = await _apiClient.getMyExcuses(params);
    return response.data;
  }

  @override
  Future<dynamic> getExcuseById(String id) async {
    final response = await _apiClient.getExcuseById(id);
    return response.data;
  }

  @override
  Future<dynamic> cancelExcuse(String id) async {
    final response = await _apiClient.cancelExcuse(id);
    return response.data;
  }

  @override
  Future<dynamic> getPendingExcuses(Map<String, dynamic>? params) async {
    final response = await _apiClient.getPendingExcuses(params);
    return response.data;
  }

  @override
  Future<dynamic> getExcuseStats() async {
    final response = await _apiClient.getExcuseStats();
    return response.data;
  }

  @override
  Future<dynamic> managerDecision(String id, String decision, {String? notes}) async {
    final response = await _apiClient.managerExcuseDecision(id, decision, notes: notes);
    return response.data;
  }

  @override
  Future<dynamic> hrDecision(String id, String decision, {String? notes}) async {
    final response = await _apiClient.hrExcuseDecision(id, decision, notes: notes);
    return response.data;
  }
}
