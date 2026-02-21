import '../../../../core/network/api_client.dart';

abstract class RetroPayRemoteDataSource {
  Future<dynamic> getMyRetroPay();
}

class RetroPayRemoteDataSourceImpl implements RetroPayRemoteDataSource {
  final ApiClient _apiClient;
  RetroPayRemoteDataSourceImpl(this._apiClient);

  @override
  Future<dynamic> getMyRetroPay() async {
    final response = await _apiClient.getMyRetroPay();
    return response.data;
  }
}
