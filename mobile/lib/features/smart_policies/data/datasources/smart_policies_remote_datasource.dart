import '../../../../core/network/api_client.dart';

abstract class SmartPoliciesRemoteDataSource {
  Future<dynamic> getActivePolicies();
  Future<dynamic> getPolicyById(String id);
  Future<dynamic> getMyApplicablePolicies();
}

class SmartPoliciesRemoteDataSourceImpl implements SmartPoliciesRemoteDataSource {
  final ApiClient _apiClient;
  SmartPoliciesRemoteDataSourceImpl(this._apiClient);

  @override
  Future<dynamic> getActivePolicies() async => (await _apiClient.getActivePolicies()).data;
  @override
  Future<dynamic> getPolicyById(String id) async => (await _apiClient.getPolicyById(id)).data;
  @override
  Future<dynamic> getMyApplicablePolicies() async => (await _apiClient.getMyApplicablePolicies()).data;
}
