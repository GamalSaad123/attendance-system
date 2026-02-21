import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/utils/error_handler.dart';
import '../../../../core/security/attendance_security_helper.dart';
import '../models/attendance_model.dart';

/// واجهة مصدر بيانات الحضور عن بعد
/// تدعم جميع الحقول الأمنية الـ 15 المطلوبة من Backend
abstract class AttendanceRemoteDataSource {
  /// تسجيل الحضور مع بيانات الأمان الكاملة
  Future<CheckInResponseModel> checkIn({
    required AttendanceSecurityPayload securityPayload,
  });

  /// تسجيل الانصراف مع بيانات الأمان الكاملة
  Future<CheckOutResponseModel> checkOut({
    required AttendanceSecurityPayload securityPayload,
    String? notes,
  });

  /// جلب حضور اليوم
  Future<TodayAttendanceResponseModel> getTodayAttendance();

  /// جلب سجل الحضور
  Future<AttendanceHistoryResponseModel> getAttendanceHistory({
    DateTime? startDate,
    DateTime? endDate,
    String? status,
    int page = 1,
    int limit = 30,
  });

  /// جلب إحصائيات الشهر
  Future<MonthlyStatsResponseModel> getMonthlyStats({
    required int year,
    required int month,
  });

  // === Legacy Methods (Backward Compatible) ===
  // سيتم إزالتها في الإصدار القادم

  @Deprecated('Use checkIn with AttendanceSecurityPayload instead')
  Future<CheckInResponseModel> checkInLegacy({
    required double latitude,
    required double longitude,
    required bool isMockLocation,
    String? deviceInfo,
    List<double>? faceEmbedding,
    String? faceImage,
  });

  @Deprecated('Use checkOut with AttendanceSecurityPayload instead')
  Future<CheckOutResponseModel> checkOutLegacy({
    required double latitude,
    required double longitude,
    required bool isMockLocation,
    String? deviceInfo,
    String? notes,
    List<double>? faceEmbedding,
    String? faceImage,
  });
}

/// تنفيذ مصدر بيانات الحضور مع الأمان الكامل
class AttendanceRemoteDataSourceImpl implements AttendanceRemoteDataSource {
  final ApiClient _apiClient;

  AttendanceRemoteDataSourceImpl(this._apiClient);

  @override
  Future<CheckInResponseModel> checkIn({
    required AttendanceSecurityPayload securityPayload,
  }) async {
    try {
      // إرسال جميع الـ 15 حقل للـ Backend
      final response = await _apiClient.checkIn(securityPayload.toCheckInPayload());

      if (response.statusCode == 200 || response.statusCode == 201) {
        return CheckInResponseModel.fromJson(response.data);
      }

      throw ServerException(
        message: response.data['message'] ?? 'فشل تسجيل الحضور',
        statusCode: response.statusCode,
      );
    } on DioException catch (e) {
      throw ServerException(
        message: ErrorHandler.handleDioError(e),
        statusCode: e.response?.statusCode,
      );
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException(message: ErrorHandler.handleError(e, defaultMessage: 'فشل تسجيل الحضور'));
    }
  }

  @override
  Future<CheckOutResponseModel> checkOut({
    required AttendanceSecurityPayload securityPayload,
    String? notes,
  }) async {
    try {
      // إرسال جميع الـ 15 حقل + الملاحظات للـ Backend
      final response = await _apiClient.checkOut(
        securityPayload.toCheckOutPayload(notes: notes),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return CheckOutResponseModel.fromJson(response.data);
      }

      throw ServerException(
        message: response.data['message'] ?? 'فشل تسجيل الانصراف',
        statusCode: response.statusCode,
      );
    } on DioException catch (e) {
      throw ServerException(
        message: ErrorHandler.handleDioError(e),
        statusCode: e.response?.statusCode,
      );
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException(message: ErrorHandler.handleError(e, defaultMessage: 'فشل تسجيل الانصراف'));
    }
  }

  @override
  Future<TodayAttendanceResponseModel> getTodayAttendance() async {
    try {
      final response = await _apiClient.getTodayAttendance();

      if (response.statusCode == 200) {
        return TodayAttendanceResponseModel.fromJson(response.data);
      }

      throw ServerException(
        message: response.data['message'] ?? 'فشل جلب بيانات الحضور',
      );
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException(message: 'فشل جلب بيانات الحضور');
    }
  }

  @override
  Future<AttendanceHistoryResponseModel> getAttendanceHistory({
    DateTime? startDate,
    DateTime? endDate,
    String? status,
    int page = 1,
    int limit = 30,
  }) async {
    try {
      final params = <String, dynamic>{
        'page': page,
        'limit': limit,
      };

      if (startDate != null) params['startDate'] = startDate.toIso8601String();
      if (endDate != null) params['endDate'] = endDate.toIso8601String();
      if (status != null) params['status'] = status;

      final response = await _apiClient.getAttendanceHistory(params);

      if (response.statusCode == 200) {
        return AttendanceHistoryResponseModel.fromJson(response.data);
      }

      throw ServerException(
        message: response.data['message'] ?? 'فشل جلب سجل الحضور',
      );
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException(message: 'فشل جلب سجل الحضور');
    }
  }

  @override
  Future<MonthlyStatsResponseModel> getMonthlyStats({
    required int year,
    required int month,
  }) async {
    try {
      final response = await _apiClient.getMonthlyStats(year, month);

      if (response.statusCode == 200) {
        return MonthlyStatsResponseModel.fromJson(response.data);
      }

      throw ServerException(
        message: response.data['message'] ?? 'فشل جلب الإحصائيات',
      );
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException(message: 'فشل جلب الإحصائيات');
    }
  }

  // === Legacy Methods (Backward Compatible) ===

  @override
  @Deprecated('Use checkIn with AttendanceSecurityPayload instead')
  Future<CheckInResponseModel> checkInLegacy({
    required double latitude,
    required double longitude,
    required bool isMockLocation,
    String? deviceInfo,
    List<double>? faceEmbedding,
    String? faceImage,
  }) async {
    try {
      final response = await _apiClient.checkIn({
        'latitude': latitude,
        'longitude': longitude,
        'isMockLocation': isMockLocation,
        'deviceInfo': deviceInfo,
        if (faceEmbedding != null) 'faceEmbedding': faceEmbedding,
        if (faceImage != null) 'faceImage': faceImage,
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        return CheckInResponseModel.fromJson(response.data);
      }

      throw ServerException(
        message: response.data['message'] ?? 'فشل تسجيل الحضور',
        statusCode: response.statusCode,
      );
    } on DioException catch (e) {
      throw ServerException(
        message: ErrorHandler.handleDioError(e),
        statusCode: e.response?.statusCode,
      );
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException(message: ErrorHandler.handleError(e, defaultMessage: 'فشل تسجيل الحضور'));
    }
  }

  @override
  @Deprecated('Use checkOut with AttendanceSecurityPayload instead')
  Future<CheckOutResponseModel> checkOutLegacy({
    required double latitude,
    required double longitude,
    required bool isMockLocation,
    String? deviceInfo,
    String? notes,
    List<double>? faceEmbedding,
    String? faceImage,
  }) async {
    try {
      final response = await _apiClient.checkOut({
        'latitude': latitude,
        'longitude': longitude,
        'isMockLocation': isMockLocation,
        'deviceInfo': deviceInfo,
        'notes': notes,
        if (faceEmbedding != null) 'faceEmbedding': faceEmbedding,
        if (faceImage != null) 'faceImage': faceImage,
      });

      if (response.statusCode == 200 || response.statusCode == 201) {
        return CheckOutResponseModel.fromJson(response.data);
      }

      throw ServerException(
        message: response.data['message'] ?? 'فشل تسجيل الانصراف',
        statusCode: response.statusCode,
      );
    } on DioException catch (e) {
      throw ServerException(
        message: ErrorHandler.handleDioError(e),
        statusCode: e.response?.statusCode,
      );
    } catch (e) {
      if (e is ServerException) rethrow;
      throw ServerException(message: ErrorHandler.handleError(e, defaultMessage: 'فشل تسجيل الانصراف'));
    }
  }
}
