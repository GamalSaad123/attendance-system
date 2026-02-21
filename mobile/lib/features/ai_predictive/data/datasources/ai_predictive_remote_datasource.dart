import '../../../../core/network/api_client.dart';

abstract class AiPredictiveRemoteDataSource {
  Future<dynamic> getMyPredictions();
  Future<dynamic> getPerformanceAnalysis();
}

class AiPredictiveRemoteDataSourceImpl implements AiPredictiveRemoteDataSource {
  final ApiClient _apiClient;
  AiPredictiveRemoteDataSourceImpl(this._apiClient);

  @override
  Future<dynamic> getMyPredictions() async => (await _apiClient.getMyPredictions()).data;
  @override
  Future<dynamic> getPerformanceAnalysis() async => (await _apiClient.getPerformanceAnalysis()).data;
}
