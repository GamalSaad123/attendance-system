/// ثوابت الأمان للحضور - مطابقة 100% للـ Backend
/// هذه القيم مأخوذة من:
/// - attendance.service.ts (FACE_THRESHOLD)
/// - check-in.dto.ts (accuracy validation)
/// - integrity.service.ts (risk levels)
class AttendanceSecurityConstants {
  /// لا يجب تغيير هذه القيم إلا بالتنسيق مع الـ Backend!
  
  // ============ GPS ============
  
  /// الحد الأقصى لدقة GPS بالمتر
  /// من check-in.dto.ts:
  /// @Max(100, { message: 'دقة GPS ضعيفة جداً (يجب أن تكون أقل من 100 متر)' })
  static const double MAX_GPS_ACCURACY = 100.0;
  
  /// الحد الأدنى لدقة GPS المقبولة (للتحذير فقط)
  static const double WARN_GPS_ACCURACY = 50.0;
  
  // ============ Face Verification ============
  
  /// حد التطابق للوجه (Cosine Similarity Threshold)
  /// من attendance.service.ts line 26:
  /// private readonly FACE_THRESHOLD = 0.6; // Issue #16: Increased from 0.5 to 0.6
  static const double FACE_THRESHOLD = 0.6;
  
  /// الحد الأدنى لثقة التحقق من الوجه للتحذير
  static const double FACE_CONFIDENCE_WARN = 0.7;
  
  // ============ Time Limits ============
  
  /// الحد الأقصى لفترة الحضور المبكر بالدقائق
  /// من attendance.service.ts line 197:
  /// const MAX_EARLY_CHECKIN_LIMIT = 120; // 2 hours maximum
  static const int MAX_EARLY_CHECKIN_MINUTES = 120;
  
  // ============ Play Integrity ============
  
  /// مستويات الخطورة من integrity.service.ts
  /// 'LOW' | 'MEDIUM' | 'HIGH' | 'CRITICAL'
  static const String RISK_LOW = 'LOW';
  static const String RISK_MEDIUM = 'MEDIUM';
  static const String RISK_HIGH = 'HIGH';
  static const String RISK_CRITICAL = 'CRITICAL';
  
  /// يتم حظر الحضور فقط في حالة CRITICAL
  /// من integrity.service.ts line 85:
  /// return verdict.riskLevel === 'CRITICAL';
  static bool shouldBlockAttendance(String riskLevel) {
    return riskLevel == RISK_CRITICAL;
  }
  
  /// يتم تنبيه HR في حالة HIGH أو CRITICAL
  /// من integrity.service.ts line 92:
  /// return verdict.riskLevel === 'HIGH' || verdict.riskLevel === 'CRITICAL';
  static bool shouldAlertHR(String riskLevel) {
    return riskLevel == RISK_HIGH || riskLevel == RISK_CRITICAL;
  }
  
  // ============ Validation Messages (Arabic) ============
  
  static const String ERROR_GPS_ACCURACY = 'دقة GPS ضعيفة جداً (يجب أن تكون أقل من 100 متر)';
  static const String ERROR_MOCK_LOCATION = 'تم رصد استخدام موقع وهمي. لا يمكن تسجيل الحضور.';
  static const String ERROR_FACE_MISMATCH = 'الوجه غير مطابق';
  static const String ERROR_INTEGRITY_FAILED = 'جهازك لا يلبي معايير الأمان المطلوبة';
  static const String ERROR_OUT_OF_GEOFENCE = 'لا يمكنك تسجيل الحضور من خارج موقع الشركة';
}
