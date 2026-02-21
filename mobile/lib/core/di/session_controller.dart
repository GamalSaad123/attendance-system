import 'dart:async';

/// متحكم الجلسات - Session Controller
/// يستخدم لإعادة تشغيل التطبيق بالكامل عند تسجيل الخروج لضمان تنظيف كافة البيانات
class SessionController {
  static final StreamController<void> _restartController = StreamController<void>.broadcast();
  
  /// Stream للإصغاء لطلبات إعادة التشغيل
  static Stream<void> get restartStream => _restartController.stream;
  
  /// طلب إعادة تشغيل التطبيق (Nuclear Restart)
  static void restartApp() {
    _restartController.add(null);
  }
}
