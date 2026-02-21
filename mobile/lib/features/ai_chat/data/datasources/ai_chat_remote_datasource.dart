import '../../../../core/network/api_client.dart';

abstract class AiChatRemoteDataSource {
  Future<dynamic> sendMessage(Map<String, dynamic> data);
  Future<dynamic> getHistory();
}

class AiChatRemoteDataSourceImpl implements AiChatRemoteDataSource {
  final ApiClient _apiClient;
  AiChatRemoteDataSourceImpl(this._apiClient);

  @override
  Future<dynamic> sendMessage(Map<String, dynamic> data) async => (await _apiClient.sendAIChatMessage(data)).data;
  @override
  Future<dynamic> getHistory() async => (await _apiClient.getAIChatHistory()).data;
}
