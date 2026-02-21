import '../../../../core/network/api_client.dart';

abstract class LocationTrackingRemoteDataSource {
  Future<dynamic> getMyLocation();
  Future<dynamic> updateMyLocation(Map<String, dynamic> data);
  Future<dynamic> getMyLocationHistory(Map<String, dynamic>? params);
  Future<dynamic> getMyExitEvents({String? date});
}

class LocationTrackingRemoteDataSourceImpl implements LocationTrackingRemoteDataSource {
  final ApiClient _apiClient;
  LocationTrackingRemoteDataSourceImpl(this._apiClient);

  @override
  Future<dynamic> getMyLocation() async => (await _apiClient.getMyLocation()).data;
  @override
  Future<dynamic> updateMyLocation(Map<String, dynamic> data) async => (await _apiClient.updateMyLocation(data)).data;
  @override
  Future<dynamic> getMyLocationHistory(Map<String, dynamic>? params) async => (await _apiClient.getMyLocationHistory(params)).data;
  @override
  Future<dynamic> getMyExitEvents({String? date}) async => (await _apiClient.getMyExitEvents(date: date)).data;
}
