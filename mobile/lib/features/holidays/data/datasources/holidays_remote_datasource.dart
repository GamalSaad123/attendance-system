import '../../../../core/network/api_client.dart';

abstract class HolidaysRemoteDataSource {
  Future<dynamic> getHolidays({int? year});
  Future<dynamic> getEmployeeHolidays(String employeeId, String startDate, String endDate);
  Future<dynamic> checkHoliday(String date, String employeeId);
}

class HolidaysRemoteDataSourceImpl implements HolidaysRemoteDataSource {
  final ApiClient _apiClient;
  HolidaysRemoteDataSourceImpl(this._apiClient);

  @override
  Future<dynamic> getHolidays({int? year}) async {
    final response = await _apiClient.getHolidays(year: year);
    return response.data;
  }

  @override
  Future<dynamic> getEmployeeHolidays(String employeeId, String startDate, String endDate) async {
    final response = await _apiClient.getEmployeeHolidays(employeeId, startDate, endDate);
    return response.data;
  }

  @override
  Future<dynamic> checkHoliday(String date, String employeeId) async {
    final response = await _apiClient.checkHoliday(date, employeeId);
    return response.data;
  }
}
