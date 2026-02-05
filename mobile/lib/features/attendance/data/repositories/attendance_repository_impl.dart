import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/security/attendance_security_constants.dart';
import '../../../../core/security/attendance_security_helper.dart';
import '../../domain/repositories/attendance_repository.dart';
import '../datasources/attendance_remote_datasource.dart';

/// تنفيذ مستودع الحضور مع الأمان الكامل
/// يدعم نظام الـ 15 حقل الأمني
class AttendanceRepositoryImpl implements AttendanceRepository {
  final AttendanceRemoteDataSource _remoteDataSource;

  AttendanceRepositoryImpl(this._remoteDataSource);

  // === الطرق الآمنة الجديدة (Enterprise Security) ===

  @override
  Future<Either<Failure, CheckInResult>> checkInSecure({
    required AttendanceSecurityPayload securityPayload,
  }) async {
    try {
      // التحقق من صلاحية البيانات الأمنية
      final validationError = _validateSecurityPayload(securityPayload);
      if (validationError != null) {
        return Left(ValidationFailure(validationError));
      }

      final response = await _remoteDataSource.checkIn(
        securityPayload: securityPayload,
      );

      return Right(CheckInResult(
        attendance: response.attendance,
        lateMinutes: response.lateMinutes,
        isLate: response.isLate,
      ));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Left(ServerFailure('فشل تسجيل الحضور: ${e.toString()}'));
    }
  }

  @override
  Future<Either<Failure, CheckOutResult>> checkOutSecure({
    required AttendanceSecurityPayload securityPayload,
    String? notes,
  }) async {
    try {
      // التحقق من صلاحية البيانات الأمنية
      final validationError = _validateSecurityPayload(securityPayload);
      if (validationError != null) {
        return Left(ValidationFailure(validationError));
      }

      final response = await _remoteDataSource.checkOut(
        securityPayload: securityPayload,
        notes: notes,
      );

      return Right(CheckOutResult(
        attendance: response.attendance,
        earlyLeaveMinutes: response.earlyLeaveMinutes,
        isEarlyLeave: response.isEarlyLeave,
        workingMinutes: response.workingMinutes,
        overtimeMinutes: response.overtimeMinutes,
      ));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Left(ServerFailure('فشل تسجيل الانصراف: ${e.toString()}'));
    }
  }

  /// التحقق من صلاحية بيانات الأمان
  String? _validateSecurityPayload(AttendanceSecurityPayload payload) {
    // التحقق من الإحداثيات
    if (payload.latitude < -90 || payload.latitude > 90) {
      return 'خط العرض غير صالح';
    }
    if (payload.longitude < -180 || payload.longitude > 180) {
      return 'خط الطول غير صالح';
    }

    // التحقق من الموقع الوهمي
    if (payload.isMockLocation) {
      return 'تم رصد استخدام موقع وهمي. لا يمكن تسجيل الحضور.';
    }

    // التحقق من دقة GPS (مطابق للـ Backend: 100 متر كحد أقصى)
    if (payload.accuracy != null && payload.accuracy! > AttendanceSecurityConstants.MAX_GPS_ACCURACY) {
      return AttendanceSecurityConstants.ERROR_GPS_ACCURACY;
    }

    // التحقق من الفحص الأمني
    if (payload.securityCheck?.shouldBlockAttendance == true) {
      return payload.securityCheck?.blockReason ?? 'فشل الفحص الأمني';
    }

    return null; // صالح
  }

  // === الطرق العادية ===

  @override
  Future<Either<Failure, TodayAttendanceResult>> getTodayAttendance() async {
    try {
      final response = await _remoteDataSource.getTodayAttendance();

      return Right(TodayAttendanceResult(
        attendance: response.attendance,
        workSchedule: WorkSchedule(
          startTime: response.workSchedule.startTime,
          endTime: response.workSchedule.endTime,
          lateGracePeriod: response.workSchedule.lateGracePeriod,
          earlyCheckInPeriod: response.workSchedule.earlyCheckInPeriod,
        ),
      ));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return const Left(ServerFailure('فشل جلب بيانات الحضور'));
    }
  }

  @override
  Future<Either<Failure, AttendanceHistoryResult>> getAttendanceHistory({
    DateTime? startDate,
    DateTime? endDate,
    String? status,
    int page = 1,
    int limit = 30,
  }) async {
    try {
      final response = await _remoteDataSource.getAttendanceHistory(
        startDate: startDate,
        endDate: endDate,
        status: status,
        page: page,
        limit: limit,
      );

      return Right(AttendanceHistoryResult(
        data: response.data,
        total: response.pagination.total,
        page: response.pagination.page,
        totalPages: response.pagination.totalPages,
      ));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return const Left(ServerFailure('فشل جلب سجل الحضور'));
    }
  }

  @override
  Future<Either<Failure, MonthlyStatsResult>> getMonthlyStats({
    required int year,
    required int month,
  }) async {
    try {
      final response = await _remoteDataSource.getMonthlyStats(
        year: year,
        month: month,
      );

      return Right(MonthlyStatsResult(
        year: response.year,
        month: response.month,
        stats: response.stats,
        attendances: response.attendances,
      ));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    } catch (e) {
      return const Left(ServerFailure('فشل جلب الإحصائيات'));
    }
  }

  // === Legacy Methods (Backward Compatible) ===

  @override
  @Deprecated('Use checkInSecure with AttendanceSecurityPayload instead')
  Future<Either<Failure, CheckInResult>> checkIn({
    required double latitude,
    required double longitude,
    required bool isMockLocation,
    String? deviceInfo,
    List<double>? faceEmbedding,
    String? faceImage,
  }) async {
    try {
      // استخدام الطريقة القديمة للتوافق الخلفي
      // ignore: deprecated_member_use_from_same_package
      final response = await _remoteDataSource.checkInLegacy(
        latitude: latitude,
        longitude: longitude,
        isMockLocation: isMockLocation,
        deviceInfo: deviceInfo,
        faceEmbedding: faceEmbedding,
        faceImage: faceImage,
      );

      return Right(CheckInResult(
        attendance: response.attendance,
        lateMinutes: response.lateMinutes,
        isLate: response.isLate,
      ));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Left(ServerFailure('فشل تسجيل الحضور: ${e.toString()}'));
    }
  }

  @override
  @Deprecated('Use checkOutSecure with AttendanceSecurityPayload instead')
  Future<Either<Failure, CheckOutResult>> checkOut({
    required double latitude,
    required double longitude,
    required bool isMockLocation,
    String? deviceInfo,
    String? notes,
    List<double>? faceEmbedding,
    String? faceImage,
  }) async {
    try {
      // استخدام الطريقة القديمة للتوافق الخلفي
      // ignore: deprecated_member_use_from_same_package
      final response = await _remoteDataSource.checkOutLegacy(
        latitude: latitude,
        longitude: longitude,
        isMockLocation: isMockLocation,
        deviceInfo: deviceInfo,
        notes: notes,
        faceEmbedding: faceEmbedding,
        faceImage: faceImage,
      );

      return Right(CheckOutResult(
        attendance: response.attendance,
        earlyLeaveMinutes: response.earlyLeaveMinutes,
        isEarlyLeave: response.isEarlyLeave,
        workingMinutes: response.workingMinutes,
        overtimeMinutes: response.overtimeMinutes,
      ));
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message, statusCode: e.statusCode));
    } catch (e) {
      return Left(ServerFailure('فشل تسجيل الانصراف: ${e.toString()}'));
    }
  }
}
