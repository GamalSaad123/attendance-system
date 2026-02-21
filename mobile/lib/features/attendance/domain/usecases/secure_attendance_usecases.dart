import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/security/attendance_security_constants.dart';
import '../../../../core/security/attendance_security_helper.dart';
import '../repositories/attendance_repository.dart';

/// حالة استخدام تسجيل الحضور الآمن
/// يستخدم AttendanceSecurityPayload للإرسال مع جميع الـ 15 حقل
class CheckInSecureUseCase {
  final AttendanceRepository repository;

  CheckInSecureUseCase(this.repository);

  /// تسجيل الحضور مع الأمان الكامل
  Future<Either<Failure, CheckInResult>> call({
    required AttendanceSecurityPayload securityPayload,
  }) async {
    // التحقق من صلاحية الإحداثيات
    if (securityPayload.latitude < -90 || securityPayload.latitude > 90) {
      return const Left(ValidationFailure('خط العرض غير صالح'));
    }

    if (securityPayload.longitude < -180 || securityPayload.longitude > 180) {
      return const Left(ValidationFailure('خط الطول غير صالح'));
    }

    // التحقق من الموقع الوهمي
    if (securityPayload.isMockLocation) {
      return const Left(MockLocationFailure('تم رصد استخدام موقع وهمي. لا يمكن تسجيل الحضور.'));
    }

    // التحقق من دقة GPS (يجب أن تكون أقل من 100 متر - مطابق للـ Backend)
    if (securityPayload.accuracy != null && securityPayload.accuracy! > AttendanceSecurityConstants.MAX_GPS_ACCURACY) {
      return Left(ValidationFailure(
        AttendanceSecurityConstants.ERROR_GPS_ACCURACY,
      ));
    }

    // التحقق من نتيجة الفحص الأمني
    if (securityPayload.securityCheck?.shouldBlockAttendance == true) {
      return Left(SecurityFailure(
        securityPayload.securityCheck?.blockReason ?? 'فشل الفحص الأمني',
      ));
    }

    return await repository.checkInSecure(
      securityPayload: securityPayload,
    );
  }
}

/// حالة استخدام تسجيل الانصراف الآمن
class CheckOutSecureUseCase {
  final AttendanceRepository repository;

  CheckOutSecureUseCase(this.repository);

  /// تسجيل الانصراف مع الأمان الكامل
  Future<Either<Failure, CheckOutResult>> call({
    required AttendanceSecurityPayload securityPayload,
    String? notes,
  }) async {
    // نفس التحققات كما في CheckIn
    if (securityPayload.latitude < -90 || securityPayload.latitude > 90) {
      return const Left(ValidationFailure('خط العرض غير صالح'));
    }

    if (securityPayload.longitude < -180 || securityPayload.longitude > 180) {
      return const Left(ValidationFailure('خط الطول غير صالح'));
    }

    if (securityPayload.isMockLocation) {
      return const Left(MockLocationFailure('تم رصد استخدام موقع وهمي. لا يمكن تسجيل الانصراف.'));
    }

    if (securityPayload.accuracy != null && securityPayload.accuracy! > AttendanceSecurityConstants.MAX_GPS_ACCURACY) {
      return Left(ValidationFailure(
        AttendanceSecurityConstants.ERROR_GPS_ACCURACY,
      ));
    }

    if (securityPayload.securityCheck?.shouldBlockAttendance == true) {
      return Left(SecurityFailure(
        securityPayload.securityCheck?.blockReason ?? 'فشل الفحص الأمني',
      ));
    }

    return await repository.checkOutSecure(
      securityPayload: securityPayload,
      notes: notes,
    );
  }
}

/// فشل أمني - للحظر بسبب مشاكل أمنية
class SecurityFailure extends Failure {
  const SecurityFailure(super.message);
}
