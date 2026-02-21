import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'attendance_security_constants.dart';
import '../services/device_service.dart';
import '../services/security_service.dart';

/// نموذج بيانات الأمان الشاملة للحضور
/// يحتوي على جميع الـ 15 حقل المطلوبة من الـ Backend
class AttendanceSecurityPayload {
  // === الحقول الأساسية ===
  final double latitude;
  final double longitude;
  final bool isMockLocation;
  final String? deviceInfo;
  final double? accuracy; // دقة GPS بالمتر

  // === بيانات التحقق من الوجه ===
  final List<double>? faceEmbedding;
  final String? faceImage;
  final double? faceConfidence; // نسبة الثقة 0.0 - 1.0
  final bool faceVerifiedLocally; // تم التحقق محلياً

  // === بيانات الجهاز ===
  final String? deviceId;
  final String? deviceFingerprint;

  // === Play Integrity API ===
  final String? integrityToken;
  final bool integrityCheckFailed;
  final String? integrityError;

  // === بيانات إضافية للتحقق ===
  final SecurityCheckResult? securityCheck;

  AttendanceSecurityPayload({
    required this.latitude,
    required this.longitude,
    required this.isMockLocation,
    this.deviceInfo,
    this.accuracy,
    this.faceEmbedding,
    this.faceImage,
    this.faceConfidence,
    this.faceVerifiedLocally = false,
    this.deviceId,
    this.deviceFingerprint,
    this.integrityToken,
    this.integrityCheckFailed = false,
    this.integrityError,
    this.securityCheck,
  });

  /// تحويل إلى Map للإرسال للـ API
  Map<String, dynamic> toCheckInPayload() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'isMockLocation': isMockLocation,
      if (deviceInfo != null) 'deviceInfo': deviceInfo,
      if (accuracy != null) 'accuracy': accuracy,
      // Face verification
      if (faceEmbedding != null) 'faceEmbedding': faceEmbedding,
      if (faceImage != null) 'faceImage': faceImage,
      if (faceConfidence != null) 'faceConfidence': faceConfidence,
      'faceVerifiedLocally': faceVerifiedLocally,
      // Device identification
      if (deviceId != null) 'deviceId': deviceId,
      if (deviceFingerprint != null) 'deviceFingerprint': deviceFingerprint,
      // Play Integrity
      if (integrityToken != null) 'integrityToken': integrityToken,
      'integrityCheckFailed': integrityCheckFailed,
      if (integrityError != null) 'integrityError': integrityError,
    };
  }

  /// تحويل إلى Map للانصراف (مع إضافة الملاحظات)
  Map<String, dynamic> toCheckOutPayload({String? notes}) {
    final payload = toCheckInPayload();
    if (notes != null) payload['notes'] = notes;
    return payload;
  }

  @override
  String toString() {
    return 'AttendanceSecurityPayload('
        'lat: $latitude, lng: $longitude, '
        'mock: $isMockLocation, accuracy: ${accuracy?.toStringAsFixed(1)}m, '
        'device: $deviceId, integrity: ${integrityToken != null ? "✓" : "✗"}'
        ')';
  }
}

/// خدمة بناء بيانات الأمان للحضور
/// تجمع كل البيانات الأمنية المطلوبة قبل إرسالها للـ Backend
class AttendanceSecurityHelper {
  final DeviceService _deviceService;

  AttendanceSecurityHelper({DeviceService? deviceService})
      : _deviceService = deviceService ?? DeviceService();

  /// بناء payload الأمان الكامل
  /// يجمع: الموقع + معلومات الجهاز + الفحص الأمني + الوجه
  Future<AttendanceSecurityPayload> buildSecurityPayload({
    required Position position,
    List<double>? faceEmbedding,
    String? faceImage,
    double? faceConfidence,
    bool faceVerifiedLocally = false,
  }) async {
    // 1. جلب معلومات الجهاز
    final deviceInfo = await _deviceService.getDeviceInfo();

    // 2. إجراء الفحص الأمني
    SecurityCheckResult? securityCheck;
    String? integrityError;
    bool integrityCheckFailed = false;

    try {
      securityCheck = await SecurityService.performSecurityCheck();
      if (!securityCheck.isSecure) {
        integrityCheckFailed = true;
        integrityError = securityCheck.blockReason ?? 'فحص الأمان فشل';
      }
    } catch (e) {
      debugPrint('⚠️ Security check failed: $e');
      integrityCheckFailed = true;
      integrityError = 'فشل الفحص الأمني: $e';
    }

    // 3. الحصول على Play Integrity Token (Android only)
    String? integrityToken;
    if (Platform.isAndroid) {
      try {
        integrityToken = await _getPlayIntegrityToken();
      } catch (e) {
        debugPrint('⚠️ Play Integrity failed: $e');
        integrityCheckFailed = true;
        integrityError = integrityError ?? 'فشل الحصول على Integrity Token';
      }
    }

    // 4. بناء وصف الجهاز
    final deviceInfoDescription = '${deviceInfo.deviceBrand} ${deviceInfo.deviceModel} - ${deviceInfo.osVersion}';

    // 5. إنشاء الـ Payload الكامل
    return AttendanceSecurityPayload(
      latitude: position.latitude,
      longitude: position.longitude,
      isMockLocation: position.isMocked,
      accuracy: position.accuracy,
      deviceInfo: deviceInfoDescription,
      // Face verification
      faceEmbedding: faceEmbedding,
      faceImage: faceImage,
      faceConfidence: faceConfidence,
      faceVerifiedLocally: faceVerifiedLocally,
      // Device identification
      deviceId: deviceInfo.deviceId,
      deviceFingerprint: deviceInfo.fingerprint,
      // Play Integrity
      integrityToken: integrityToken,
      integrityCheckFailed: integrityCheckFailed,
      integrityError: integrityError,
      // Security check result
      securityCheck: securityCheck,
    );
  }

  /// التحقق من صحة الموقع قبل الإرسال
  bool validatePosition(Position position) {
    // تحقق من دقة GPS (يجب أن تكون أقل من 100 متر - مطابق للـ Backend)
    if (position.accuracy > AttendanceSecurityConstants.MAX_GPS_ACCURACY) {
      debugPrint('⚠️ GPS accuracy too low: ${position.accuracy}m (max: ${AttendanceSecurityConstants.MAX_GPS_ACCURACY}m)');
      return false;
    }

    // تحقق من الموقع الوهمي
    if (position.isMocked) {
      debugPrint('⚠️ Mock location detected!');
      return false;
    }

    return true;
  }

  /// التحقق من أن الجهاز آمن للحضور
  Future<(bool isSecure, String? blockReason)> checkDeviceSecurity() async {
    try {
      final securityCheck = await SecurityService.performSecurityCheck();
      
      if (securityCheck.shouldBlockAttendance) {
        return (false, securityCheck.blockReason);
      }
      
      return (true, null);
    } catch (e) {
      debugPrint('⚠️ Security check error: $e');
      // نسمح بالمتابعة في حالة فشل الفحص (لتجنب حظر المستخدمين الشرعيين)
      return (true, null);
    }
  }

  /// الحصول على Play Integrity Token (Android)
  /// TODO: تنفيذ Play Integrity API الفعلي
  Future<String?> _getPlayIntegrityToken() async {
    // هنا يجب تنفيذ Play Integrity API الفعلي
    // حالياً نرجع null لأن التنفيذ يتطلب إعداد Google Play Console
    // 
    // للتنفيذ الفعلي:
    // 1. إضافة مكتبة play_integrity للـ pubspec.yaml
    // 2. إعداد Google Cloud Project
    // 3. استخدام StandardIntegrityManager
    //
    // مثال:
    // final integrityManager = await IntegrityManager.create();
    // final tokenProvider = await integrityManager.requestToken();
    // return tokenProvider.token;
    
    return null; // TODO: Implement Play Integrity
  }
}

/// Extension للحصول على معلومات الموقع بشكل آمن
extension PositionSecurityExtension on Position {
  /// هل الموقع صالح للحضور؟
  bool get isValidForAttendance {
    return accuracy <= AttendanceSecurityConstants.MAX_GPS_ACCURACY && !isMocked;
  }

  /// سبب رفض الموقع
  String? get rejectionReason {
    if (isMocked) return AttendanceSecurityConstants.ERROR_MOCK_LOCATION;
    if (accuracy > AttendanceSecurityConstants.MAX_GPS_ACCURACY) {
      return 'دقة GPS ضعيفة (${accuracy.toStringAsFixed(0)}م) - الحد الأقصى: ${AttendanceSecurityConstants.MAX_GPS_ACCURACY.toInt()}م';
    }
    return null;
  }
}
