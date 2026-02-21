import '../../../../core/network/api_client.dart';

abstract class TimesheetsRemoteDataSource {
  Future<dynamic> getMyTimesheets(Map<String, dynamic>? params);
  Future<dynamic> getTimesheetById(String id);
  Future<dynamic> createTimesheet(Map<String, dynamic> data);
  Future<dynamic> submitTimesheet(String id, {String? notes});
  Future<dynamic> deleteTimesheet(String id);
  Future<dynamic> addEntry(String timesheetId, Map<String, dynamic> entry);
  Future<dynamic> getMyStats({String? startDate, String? endDate});
}

class TimesheetsRemoteDataSourceImpl implements TimesheetsRemoteDataSource {
  final ApiClient _apiClient;
  TimesheetsRemoteDataSourceImpl(this._apiClient);

  @override
  Future<dynamic> getMyTimesheets(Map<String, dynamic>? params) async => (await _apiClient.getMyTimesheets(params)).data;
  @override
  Future<dynamic> getTimesheetById(String id) async => (await _apiClient.getTimesheetById(id)).data;
  @override
  Future<dynamic> createTimesheet(Map<String, dynamic> data) async => (await _apiClient.createTimesheet(data)).data;
  @override
  Future<dynamic> submitTimesheet(String id, {String? notes}) async => (await _apiClient.submitTimesheet(id, notes: notes)).data;
  @override
  Future<dynamic> deleteTimesheet(String id) async => (await _apiClient.deleteTimesheet(id)).data;
  @override
  Future<dynamic> addEntry(String timesheetId, Map<String, dynamic> entry) async => (await _apiClient.addTimesheetEntry(timesheetId, entry)).data;
  @override
  Future<dynamic> getMyStats({String? startDate, String? endDate}) async => (await _apiClient.getMyTimesheetStats(startDate: startDate, endDate: endDate)).data;
}
