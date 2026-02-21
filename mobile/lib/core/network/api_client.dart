import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';

class ApiClient {
  final Dio _dio;

  ApiClient(this._dio);

  Dio get dio => _dio;

  // Auth endpoints
  Future<Response> login(Map<String, dynamic> data) async {
    return await _dio.post('/auth/login', data: data);
  }

  Future<Response> refreshToken(String refreshToken) async {
    return await _dio.post('/auth/refresh', data: {'refreshToken': refreshToken});
  }

  Future<Response> logout(String? refreshToken) async {
    return await _dio.post('/auth/logout', data: {'refreshToken': refreshToken});
  }

  Future<Response> forgotPassword(String email) async {
    return await _dio.post('/auth/forgot-password', data: {'email': email});
  }

  Future<Response> updateFcmToken(String fcmToken) async {
    return await _dio.post('/auth/fcm-token', data: {'fcmToken': fcmToken});
  }

  // User endpoints
  Future<Response> getProfile() async {
    return await _dio.get('/users/me');
  }

  Future<Response> updateProfile(Map<String, dynamic> data) async {
    return await _dio.patch('/users/me', data: data);
  }

  Future<Response> changePassword(Map<String, dynamic> data) async {
    return await _dio.post('/users/me/change-password', data: data);
  }

  Future<Response> getUsers() async {
    return await _dio.get('/users');
  }

  // Attendance endpoints
  Future<Response> checkIn(Map<String, dynamic> data) async {
    return await _dio.post('/attendance/check-in', data: data);
  }

  Future<Response> checkOut(Map<String, dynamic> data) async {
    return await _dio.post('/attendance/check-out', data: data);
  }

  Future<Response> getTodayAttendance() async {
    return await _dio.get('/attendance/today');
  }

  Future<Response> getAttendanceHistory(Map<String, dynamic> params) async {
    return await _dio.get('/attendance/history', queryParameters: params);
  }

  Future<Response> getMonthlyStats(int year, int month) async {
    return await _dio.get('/attendance/stats/monthly/$year/$month');
  }

  // Leaves endpoints
  Future<Response> createLeaveRequest(Map<String, dynamic> data) async {
    // Log the data being sent for debugging
    debugPrint('📤 Sending leave request to: ${_dio.options.baseUrl}/leaves');
    debugPrint('📤 Data: $data');
    try {
      final response = await _dio.post('/leaves', data: data);
      debugPrint('✅ Response: ${response.statusCode}');
      return response;
    } catch (e) {
      debugPrint('❌ Error in createLeaveRequest: $e');
      rethrow;
    }
  }

  // رفع مرفقات الإجازة
  Future<Response> uploadLeaveAttachments(List<String> filePaths) async {
    final formData = FormData();
    for (final path in filePaths) {
      formData.files.add(MapEntry(
        'files',
        await MultipartFile.fromFile(path, filename: path.split('/').last),
      ));
    }
    debugPrint('📤 Uploading ${filePaths.length} attachments');
    return await _dio.post('/leaves/upload-attachments', data: formData);
  }

  Future<Response> getMyLeaveRequests(Map<String, dynamic> params) async {
    return await _dio.get('/leaves/my', queryParameters: params);
  }

  Future<Response> cancelLeaveRequest(String id) async {
    return await _dio.delete('/leaves/$id');
  }

  // Manager/Admin endpoints for leave approvals
  Future<Response> getPendingLeaveRequests(Map<String, dynamic> params) async {
    debugPrint('📤 Fetching pending leaves from: ${_dio.options.baseUrl}/leaves/pending/all');
    debugPrint('📤 Params: $params');
    try {
      final response = await _dio.get('/leaves/pending/all', queryParameters: params);
      debugPrint('✅ Pending leaves response: ${response.statusCode}');
      debugPrint('✅ Response data: ${response.data}');
      return response;
    } catch (e) {
      debugPrint('❌ Error fetching pending leaves: $e');
      rethrow;
    }
  }

  Future<Response> approveLeaveRequest(String id, {String? notes}) async {
    return await _dio.patch('/leaves/$id/approve', data: notes != null ? {'notes': notes} : {});
  }

  Future<Response> rejectLeaveRequest(String id, {String? notes}) async {
    return await _dio.patch('/leaves/$id/reject', data: notes != null ? {'notes': notes} : {});
  }

  Future<Response> getLeaveRequestById(String id) async {
    return await _dio.get('/leaves/$id');
  }

  // Notifications endpoints
  Future<Response> getNotifications(Map<String, dynamic> params) async {
    return await _dio.get('/notifications', queryParameters: params);
  }

  Future<Response> getUnreadCount() async {
    return await _dio.get('/notifications/unread-count');
  }

  Future<Response> markAsRead(String id) async {
    return await _dio.patch('/notifications/$id/read');
  }

  Future<Response> markAllAsRead() async {
    return await _dio.patch('/notifications/read-all');
  }

  // Branches endpoints
  Future<Response> getBranches() async {
    return await _dio.get('/branches');
  }

  // Letters endpoints
  Future<Response> createLetterRequest(Map<String, dynamic> data) async {
    debugPrint('📤 Sending letter request to: ${_dio.options.baseUrl}/letters');
    debugPrint('📤 Data: $data');
    try {
      final response = await _dio.post('/letters', data: data);
      debugPrint('✅ Response: ${response.statusCode}');
      return response;
    } catch (e) {
      debugPrint('❌ Error in createLetterRequest: $e');
      rethrow;
    }
  }

  Future<Response> uploadLetterAttachments(List<String> filePaths) async {
    final formData = FormData();
    for (final path in filePaths) {
      formData.files.add(MapEntry(
        'files',
        await MultipartFile.fromFile(path, filename: path.split('/').last),
      ));
    }
    debugPrint('📤 Uploading ${filePaths.length} attachments');
    return await _dio.post('/letters/upload-attachments', data: formData);
  }

  Future<Response> getMyLetterRequests(Map<String, dynamic> params) async {
    return await _dio.get('/letters/my', queryParameters: params);
  }

  Future<Response> cancelLetterRequest(String id) async {
    return await _dio.delete('/letters/$id');
  }

  // Manager/Admin endpoints for letter approvals
  Future<Response> getPendingLetterRequests(Map<String, dynamic> params) async {
    debugPrint('📤 Fetching pending letters from: ${_dio.options.baseUrl}/letters/pending/all');
    debugPrint('📤 Params: $params');
    try {
      final response = await _dio.get('/letters/pending/all', queryParameters: params);
      debugPrint('✅ Pending letters response: ${response.statusCode}');
      return response;
    } catch (e) {
      debugPrint('❌ Error fetching pending letters: $e');
      rethrow;
    }
  }

  Future<Response> approveLetterRequest(String id, {String? notes}) async {
    return await _dio.patch('/letters/$id/approve', data: notes != null ? {'notes': notes} : {});
  }

  Future<Response> rejectLetterRequest(String id, {String? notes}) async {
    return await _dio.patch('/letters/$id/reject', data: notes != null ? {'notes': notes} : {});
  }

  Future<Response> getLetterRequestById(String id) async {
    return await _dio.get('/letters/$id');
  }

  // Permissions endpoints
  Future<Response> getMyPermissions() async {
    debugPrint('📤 Fetching my permissions from: ${_dio.options.baseUrl}/permissions/my');
    try {
      final response = await _dio.get('/permissions/my');
      debugPrint('✅ Permissions response: ${response.statusCode}');
      return response;
    } catch (e) {
      debugPrint('❌ Error fetching permissions: $e');
      rethrow;
    }
  }

  // Raises endpoints
  Future<Response> createRaiseRequest(Map<String, dynamic> data) async {
    debugPrint('📤 Sending raise request to: ${_dio.options.baseUrl}/raises');
    debugPrint('📤 Data: $data');
    try {
      final response = await _dio.post('/raises', data: data);
      debugPrint('✅ Response: ${response.statusCode}');
      return response;
    } catch (e) {
      debugPrint('❌ Error in createRaiseRequest: $e');
      rethrow;
    }
  }

  Future<Response> getMyRaiseRequests() async {
    return await _dio.get('/raises/my');
  }

  Future<Response> cancelRaiseRequest(String id) async {
    return await _dio.post('/raises/$id/cancel', data: {});
  }

  Future<Response> getRaiseStats() async {
    return await _dio.get('/raises/stats');
  }

  Future<Response> uploadRaiseAttachments(List<String> filePaths) async {
    final formData = FormData();
    for (final path in filePaths) {
      formData.files.add(MapEntry(
        'files',
        await MultipartFile.fromFile(path, filename: path.split('/').last),
      ));
    }
    debugPrint('📤 Uploading ${filePaths.length} raise attachments');
    return await _dio.post('/raises/upload-attachments', data: formData);
  }

  // ==================== Disciplinary endpoints ====================
  
  /// جلب قضايا الجزاءات حسب الدور
  Future<Response> getDisciplinaryCases(String role) async {
    return await _dio.get('/disciplinary/cases', queryParameters: {'role': role});
  }

  /// جلب تفاصيل قضية
  Future<Response> getDisciplinaryCaseById(String id) async {
    return await _dio.get('/disciplinary/cases/$id');
  }

  /// إنشاء قضية جديدة (للمدير)
  Future<Response> createDisciplinaryCase(Map<String, dynamic> data) async {
    return await _dio.post('/disciplinary/cases', data: data);
  }

  /// الرد على التحقيق غير الرسمي (للموظف)
  Future<Response> respondDisciplinaryInformal(String caseId, {required bool accept, String? notes}) async {
    return await _dio.post('/disciplinary/cases/$caseId/employee-informal-response', data: {
      'accept': accept,
      'response': notes,
    });
  }

  /// الرد على القرار (للموظف)
  Future<Response> respondDisciplinaryDecision(String caseId, {required bool accept, String? objectionNotes}) async {
    return await _dio.post('/disciplinary/cases/$caseId/employee-decision-response', data: {
      'accept': accept,
      'objectionNotes': objectionNotes,
    });
  }

  /// مراجعة HR
  Future<Response> hrReviewDisciplinary(String caseId, {required bool approve, String? notes}) async {
    return await _dio.post('/disciplinary/cases/$caseId/hr-review', data: {
      'approve': approve,
      'notes': notes,
    });
  }

  /// جدولة جلسة استماع
  Future<Response> scheduleDisciplinaryHearing(String caseId, Map<String, dynamic> data) async {
    return await _dio.post('/disciplinary/cases/$caseId/schedule-hearing', data: data);
  }

  /// إضافة محضر الجلسة
  Future<Response> addDisciplinaryMinutes(String caseId, String notes) async {
    return await _dio.post('/disciplinary/cases/$caseId/minutes', data: {'notes': notes});
  }

  /// إصدار قرار
  Future<Response> issueDisciplinaryDecision(String caseId, Map<String, dynamic> data) async {
    return await _dio.post('/disciplinary/cases/$caseId/decision', data: data);
  }

  /// الاعتماد النهائي
  Future<Response> finalizeDisciplinaryCase(String caseId) async {
    return await _dio.post('/disciplinary/cases/$caseId/finalize', data: {});
  }

  /// رفع مرفقات قضية جزائية
  Future<Response> uploadDisciplinaryAttachments(String caseId, List<String> filePaths) async {
    final formData = FormData();
    for (final path in filePaths) {
      formData.files.add(MapEntry(
        'files',
        await MultipartFile.fromFile(path, filename: path.split('/').last),
      ));
    }
    debugPrint('📤 Uploading ${filePaths.length} disciplinary attachments for case $caseId');
    return await _dio.post('/disciplinary/cases/$caseId/upload-files', data: formData);
  }

  // ==================== Location Tracking endpoints ====================
  
  /// تحديث موقع الموظف (للتتبع بعد تسجيل الحضور)
  Future<Response> updateLocation(Map<String, dynamic> data) async {
    return await _dio.post('/location-tracking/update', data: data);
  }

  // ==================== Social Feed endpoints ====================

  /// جلب المنشورات (Feed)
  Future<Response> getSocialFeed(Map<String, dynamic> params) async {
    debugPrint('📤 Fetching social feed from: ${_dio.options.baseUrl}/social-feed');
    return await _dio.get('/social-feed', queryParameters: params);
  }

  /// جلب منشور واحد
  Future<Response> getSocialPost(String postId) async {
    return await _dio.get('/social-feed/$postId');
  }

  /// إنشاء منشور جديد
  Future<Response> createSocialPost(Map<String, dynamic> data) async {
    debugPrint('📤 Creating social post');
    return await _dio.post('/social-feed', data: data);
  }

  /// إضافة تفاعل (Reaction)
  Future<Response> addReaction(String postId, String reactionType) async {
    return await _dio.post('/social-feed/$postId/react', data: {'emoji': reactionType});
  }

  /// إزالة تفاعل
  Future<Response> removeReaction(String postId) async {
    return await _dio.delete('/social-feed/$postId/react');
  }

  /// جلب التعليقات
  Future<Response> getComments(String postId, Map<String, dynamic> params) async {
    return await _dio.get('/social-feed/$postId/comments', queryParameters: params);
  }

  /// إضافة تعليق
  Future<Response> addComment(String postId, Map<String, dynamic> data) async {
    return await _dio.post('/social-feed/$postId/comments', data: data);
  }

  /// حذف تعليق
  Future<Response> deleteComment(String postId, String commentId) async {
    return await _dio.delete('/social-feed/$postId/comments/$commentId');
  }

  /// الإقرار بالمنشور
  Future<Response> acknowledgePost(String postId) async {
    return await _dio.post('/social-feed/$postId/acknowledge');
  }

  // ==================== Payslips endpoints ====================

  /// جلب كشوفات راتب الموظف
  Future<Response> getMyPayslips() async {
    debugPrint('📤 Fetching my payslips from: ${_dio.options.baseUrl}/payslips/my');
    try {
      final response = await _dio.get('/payslips/my');
      debugPrint('✅ Payslips response: ${response.statusCode}');
      return response;
    } catch (e) {
      debugPrint('❌ Error fetching payslips: $e');
      rethrow;
    }
  }

  /// جلب تفاصيل كشف راتب واحد
  Future<Response> getPayslipById(String id) async {
    return await _dio.get('/payslips/$id');
  }

  // ==================== Bank Accounts (unique helpers) ====================

  /// إضافة حساب بنكي
  Future<Response> addBankAccount(Map<String, dynamic> data) async {
    return await _dio.post('/bank-accounts', data: data);
  }

  /// تعيين حساب كرئيسي
  Future<Response> setPrimaryBankAccount(String id) async {
    return await _dio.patch('/bank-accounts/$id/primary');
  }

  /// حذف حساب بنكي
  Future<Response> removeBankAccount(String id) async {
    return await _dio.delete('/bank-accounts/$id');
  }

  // ==================== Employee Debts (unique helpers) ====================

  /// تفاصيل دين معين
  Future<Response> getDebtDetails(String id) async {
    return await _dio.get('/employee-debts/$id');
  }

  /// حركات دين معين
  Future<Response> getDebtLedger(String id) async {
    return await _dio.get('/employee-debts/$id/ledger');
  }

  // ==================== Tasks Enhanced endpoints ====================

  /// جلب المهام المسندة لي
  Future<Response> getMyTasks() async {
    debugPrint('📤 Fetching my tasks from: ${_dio.options.baseUrl}/tasks/my-tasks');
    return await _dio.get('/tasks/my-tasks');
  }

  /// جلب تفاصيل مهمة واحدة
  Future<Response> getTaskById(String id) async {
    debugPrint('📤 Fetching task details: ${_dio.options.baseUrl}/tasks/$id');
    return await _dio.get('/tasks/$id');
  }

  /// تحديث مهمة (حالة، نسبة إنجاز، إلخ)
  Future<Response> updateTask(String id, Map<String, dynamic> data) async {
    return await _dio.patch('/tasks/$id', data: data);
  }

  /// تحديث نسبة إنجاز المهمة
  Future<Response> updateTaskProgress(String id, Map<String, dynamic> data) async {
    return await _dio.patch('/tasks/$id', data: data);
  }


  /// إضافة تعليق على مهمة
  Future<Response> addTaskComment(String id, String content) async {
    return await _dio.post('/tasks/$id/comments', data: {'content': content});
  }

  /// حذف تعليق
  Future<Response> deleteTaskComment(String commentId) async {
    return await _dio.delete('/tasks/comments/$commentId');
  }

  /// تسجيل وقت عمل على مهمة
  Future<Response> addTaskTimeLog(String id, Map<String, dynamic> data) async {
    return await _dio.post('/tasks/$id/time-logs', data: data);
  }

  /// متابعة مهمة
  Future<Response> watchTask(String id) async {
    return await _dio.post('/tasks/$id/watch');
  }

  /// إلغاء متابعة مهمة
  Future<Response> unwatchTask(String id) async {
    return await _dio.delete('/tasks/$id/watch');
  }

  /// طلب مراجعة المهمة
  Future<Response> requestTaskReview(String id) async {
    return await _dio.post('/tasks/$id/workflow/request-review');
  }

  /// إكمال المهمة (تغيير الحالة لـ DONE)
  Future<Response> completeTask(String id) async {
    return await _dio.patch('/tasks/$id', data: {'status': 'DONE'});
  }

  /// إضافة قائمة تحقق للمهمة
  Future<Response> addTaskChecklist(String id, Map<String, dynamic> data) async {
    return await _dio.post('/tasks/$id/checklists', data: data);
  }

  /// تبديل حالة عنصر قائمة التحقق
  Future<Response> toggleChecklistItem(String itemId, bool isCompleted) async {
    return await _dio.patch('/tasks/checklist-items/$itemId/toggle', data: {'isCompleted': isCompleted});
  }

  // ==================== Bank Accounts endpoints ====================

  /// جلب حساباتي البنكية
  Future<Response> getMyBankAccounts() async {
    debugPrint('📤 Fetching my bank accounts from: ${_dio.options.baseUrl}/bank-accounts/my');
    return await _dio.get('/bank-accounts/my');
  }

  // ==================== Employee Debts endpoints ====================

  /// جلب ديوني
  Future<Response> getMyDebts({String? status}) async {
    debugPrint('📤 Fetching my debts from: ${_dio.options.baseUrl}/employee-debts/my');
    final params = <String, dynamic>{};
    if (status != null) params['status'] = status;
    return await _dio.get('/employee-debts/my', queryParameters: params);
  }

  /// جلب إجمالي ديوني النشطة
  Future<Response> getMyTotalDebts() async {
    debugPrint('📤 Fetching my total debts from: ${_dio.options.baseUrl}/employee-debts/my/total');
    return await _dio.get('/employee-debts/my/total');
  }

  // ==================== Contracts endpoints ====================

  /// جلب عقودي
  Future<Response> getMyContracts() async {
    debugPrint('📤 Fetching my contracts from: ${_dio.options.baseUrl}/contracts/my');
    return await _dio.get('/contracts/my');
  }

  /// جلب العقود بانتظار توقيعي
  Future<Response> getPendingContractsForMe() async {
    debugPrint('📤 Fetching pending contracts from: ${_dio.options.baseUrl}/contracts/pending-employee');
    return await _dio.get('/contracts/pending-employee');
  }

  /// جلب عقد معين
  Future<Response> getContractById(String id) async {
    return await _dio.get('/contracts/$id');
  }

  /// توقيع العقد (للموظف)
  Future<Response> signContract(String id, Map<String, dynamic> signatureData) async {
    debugPrint('📤 Signing contract $id');
    // Backend expects: { signatureNotes?: string }
    return await _dio.post('/contracts/$id/employee-sign', data: {
      'signatureNotes': signatureData['signatureNotes'] ?? 
          'Signed via mobile app at ${signatureData['signedAt']} | Device: ${signatureData['devicePlatform']} | SigID: ${signatureData['signatureId']}',
    });
  }

  /// رفض العقد (للموظف)
  Future<Response> rejectContract(String id, Map<String, dynamic> data) async {
    debugPrint('📤 Rejecting contract $id');
    // Backend expects: { rejectionReason: string }
    return await _dio.post('/contracts/$id/employee-reject', data: {
      'rejectionReason': data['reason'] ?? data['rejectionReason'],
    });
  }

  // ==================== Advances endpoints ====================

  /// جلب سلفاتي
  Future<Response> getMyAdvances() async {
    debugPrint('📤 Fetching my advances from: ${_dio.options.baseUrl}/advances/my');
    return await _dio.get('/advances/my');
  }

  /// تقديم طلب سلفة جديد
  Future<Response> createAdvanceRequest(Map<String, dynamic> data) async {
    debugPrint('📤 Creating advance request');
    return await _dio.post('/advances', data: data);
  }

  /// رفع مرفقات السلفة
  Future<Response> uploadAdvanceAttachments(List<String> filePaths) async {
    final formData = FormData();
    for (final path in filePaths) {
      formData.files.add(MapEntry(
        'files',
        await MultipartFile.fromFile(path, filename: path.split('/').last),
      ));
    }
    debugPrint('📤 Uploading ${filePaths.length} advance attachments');
    return await _dio.post('/advances/upload-attachments', data: formData);
  }

  // ==================== Goals endpoints ====================

  /// جلب أهدافي
  Future<Response> getMyGoals() async {
    debugPrint('📤 Fetching my goals from: ${_dio.options.baseUrl}/goals/my');
    return await _dio.get('/goals/my');
  }

  /// تحديث تقدم الهدف
  Future<Response> updateGoalProgress(String goalId, int progress) async {
    debugPrint('📤 Updating goal $goalId progress to $progress%');
    return await _dio.patch('/goals/$goalId', data: {'progress': progress});
  }

  // ==================== Recognition endpoints ====================

  /// جلب التقديرات المرسلة/المستلمة
  Future<Response> getMyRecognitions() async {
    debugPrint('📤 Fetching my recognitions');
    return await _dio.get('/recognition/my');
  }

  /// إرسال تقدير لموظف
  Future<Response> createRecognition(Map<String, dynamic> data) async {
    debugPrint('📤 Creating recognition');
    return await _dio.post('/recognition', data: data);
  }

  /// البحث عن مستخدمين
  Future<Response> searchUsers(String query) async {
    return await _dio.get('/users/search', queryParameters: {'q': query});
  }

  // ==================== Performance endpoints ====================

  /// جلب مراجعات أدائي
  Future<Response> getMyPerformanceReviews() async {
    debugPrint('📤 Fetching my performance reviews');
    return await _dio.get('/performance-reviews/my');
  }

  // ==================== Profile endpoints ====================

  /// جلب بيانات الملف الشخصي الحالي
  Future<Response> getMyProfile() async {
    debugPrint('📤 Fetching my profile');
    return await _dio.get('/users/me');
  }

  /// تحديث بيانات الملف الشخصي
  Future<Response> updateMyProfile(Map<String, dynamic> data) async {
    debugPrint('📤 Updating my profile');
    return await _dio.patch('/users/me', data: data);
  }

  /// رفع صورة البروفايل
  Future<Response> uploadAvatar(String imagePath) async {
    final formData = FormData.fromMap({
      'avatar': await MultipartFile.fromFile(imagePath, filename: imagePath.split('/').last),
    });
    debugPrint('📤 Uploading avatar');
    return await _dio.post('/auth/profile/avatar', data: formData);
  }

  /// حذف صورة البروفايل
  Future<Response> removeAvatar() async {
    debugPrint('📤 Removing avatar');
    return await updateMyProfile({'avatar': null});
  }

  /// تغيير كلمة المرور
  Future<Response> changeMyPassword(String currentPassword, String newPassword) async {
    debugPrint('📤 Changing password');
    return await _dio.post('/users/me/change-password', data: {
      'oldPassword': currentPassword,
      'newPassword': newPassword,
    });
  }

  // ==================== Employee Profile Documents ====================

  /// جلب مستندات الموظف
  Future<Response> getEmployeeDocuments(String userId) async {
    debugPrint('📤 Fetching documents for user $userId');
    return await _dio.get('/employee-profile/$userId/documents');
  }

  /// رفع مستند جديد
  Future<Response> uploadEmployeeDocument(
    String userId, {
    required String filePath,
    required String documentType,
    String? title,
    DateTime? expiryDate,
  }) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(filePath, filename: filePath.split('/').last),
      'type': documentType,
      if (title != null) 'title': title,
      if (expiryDate != null) 'expiryDate': expiryDate.toIso8601String(),
    });
    debugPrint('📤 Uploading document for user $userId');
    return await _dio.post('/employee-profile/$userId/documents', data: formData);
  }

  /// حذف مستند
  Future<Response> deleteEmployeeDocument(String userId, String documentId) async {
    debugPrint('📤 Deleting document $documentId for user $userId');
    return await _dio.delete('/employee-profile/$userId/documents/$documentId');
  }

  // ==================== Emergency Contacts ====================

  /// جلب جهات اتصال الطوارئ
  Future<Response> getEmergencyContacts(String userId) async {
    debugPrint('📤 Fetching emergency contacts for user $userId');
    return await _dio.get('/employee-profile/$userId/emergency-contacts');
  }

  /// إضافة جهة اتصال طوارئ
  Future<Response> addEmergencyContact(String userId, Map<String, dynamic> data) async {
    debugPrint('📤 Adding emergency contact for user $userId');
    return await _dio.post('/employee-profile/$userId/emergency-contacts', data: data);
  }

  /// تحديث جهة اتصال طوارئ
  Future<Response> updateEmergencyContact(String userId, String contactId, Map<String, dynamic> data) async {
    debugPrint('📤 Updating emergency contact $contactId for user $userId');
    return await _dio.patch('/employee-profile/$userId/emergency-contacts/$contactId', data: data);
  }

  /// حذف جهة اتصال طوارئ
  Future<Response> deleteEmergencyContact(String userId, String contactId) async {
    debugPrint('📤 Deleting emergency contact $contactId for user $userId');
    return await _dio.delete('/employee-profile/$userId/emergency-contacts/$contactId');
  }

  // ==================== Employee Skills ====================

  /// جلب مهارات الموظف
  Future<Response> getEmployeeSkills(String userId) async {
    debugPrint('📤 Fetching skills for user $userId');
    return await _dio.get('/employee-profile/$userId/skills');
  }

  // ==================== Attendance Reports ====================

  /// جلب التقرير الشهري للحضور
  Future<Response> getMonthlyAttendanceReport(int year, int month) async {
    debugPrint('📤 Fetching monthly attendance report for $year-$month');
    return await _dio.get('/attendance/monthly', queryParameters: {
      'year': year,
      'month': month,
    });
  }

  // ==================== My Requests Page Endpoints ====================

  /// جلب طلبات الإجازات (للصفحة الموحدة)
  Future<Response> getMyLeavesRequests() async {
    debugPrint('📤 Fetching my leaves requests');
    return await _dio.get('/leaves/my');
  }

  /// جلب طلبات الخطابات (للصفحة الموحدة)
  Future<Response> getMyLettersRequests() async {
    debugPrint('📤 Fetching my letters requests');
    return await _dio.get('/letters/my');
  }

  /// جلب طلبات السلف (للصفحة الموحدة)
  Future<Response> getMyAdvancesRequests() async {
    debugPrint('📤 Fetching my advances requests');
    return await _dio.get('/advances/my');
  }

  /// جلب طلبات الزيادات (للصفحة الموحدة)
  Future<Response> getMyRaisesRequests() async {
    debugPrint('📤 Fetching my raises requests');
    return await _dio.get('/raises/my');
  }

  // ==================== EOS - End of Service ====================

  /// حساب مكافأة نهاية الخدمة (معاينة)
  Future<Response> calculateEos(String userId, Map<String, dynamic> data) async {
    debugPrint('📤 Calculating EOS for user $userId');
    return await _dio.post('/eos/calculate/$userId', data: data);
  }

  /// تأكيد إنهاء خدمات موظف
  Future<Response> terminateEmployee(String userId, Map<String, dynamic> data) async {
    debugPrint('📤 Terminating employee $userId');
    return await _dio.post('/eos/terminate/$userId', data: data);
  }

  /// جلب قائمة طلبات الإنهاء
  Future<Response> getTerminations({String? status}) async {
    debugPrint('📤 Fetching terminations list${status != null ? ' with status: $status' : ''}');
    final queryParams = <String, dynamic>{};
    if (status != null) queryParams['status'] = status;
    return await _dio.get('/eos/terminations', queryParameters: queryParams.isNotEmpty ? queryParams : null);
  }

  /// جلب تفاصيل طلب إنهاء
  Future<Response> getTerminationById(String id) async {
    debugPrint('📤 Fetching termination details for $id');
    return await _dio.get('/eos/terminations/$id');
  }

  /// الموافقة على طلب إنهاء
  Future<Response> approveTermination(String id) async {
    debugPrint('📤 Approving termination $id');
    return await _dio.patch('/eos/terminations/$id/approve');
  }

  /// إلغاء طلب إنهاء
  Future<Response> cancelTermination(String id) async {
    debugPrint('📤 Cancelling termination $id');
    return await _dio.patch('/eos/terminations/$id/cancel');
  }

  // ============= Attendance Excuses =============

  /// إنشاء عذر حضور
  Future<Response> createAttendanceExcuse(Map<String, dynamic> data) async {
    debugPrint('📤 Creating attendance excuse');
    return await _dio.post('/attendance-excuses', data: data);
  }

  /// جلب أعذاري
  Future<Response> getMyExcuses(Map<String, dynamic>? params) async {
    debugPrint('📤 Fetching my excuses');
    return await _dio.get('/attendance-excuses/my', queryParameters: params);
  }

  /// جلب عذر بالمعرف
  Future<Response> getExcuseById(String id) async {
    debugPrint('📤 Fetching excuse $id');
    return await _dio.get('/attendance-excuses/$id');
  }

  /// إلغاء عذر
  Future<Response> cancelExcuse(String id) async {
    debugPrint('📤 Cancelling excuse $id');
    return await _dio.delete('/attendance-excuses/$id');
  }

  /// جلب الأعذار المعلقة (مدير)
  Future<Response> getPendingExcuses(Map<String, dynamic>? params) async {
    debugPrint('📤 Fetching pending excuses');
    return await _dio.get('/attendance-excuses/pending', queryParameters: params);
  }

  /// إحصائيات الأعذار
  Future<Response> getExcuseStats() async {
    debugPrint('📤 Fetching excuse stats');
    return await _dio.get('/attendance-excuses/stats');
  }

  /// قرار المدير على العذر
  Future<Response> managerExcuseDecision(String id, String decision, {String? notes}) async {
    debugPrint('📤 Manager decision on excuse $id: $decision');
    return await _dio.patch('/attendance-excuses/$id/manager-decision', data: {'decision': decision, 'notes': notes});
  }

  /// قرار HR على العذر
  Future<Response> hrExcuseDecision(String id, String decision, {String? notes}) async {
    debugPrint('📤 HR decision on excuse $id: $decision');
    return await _dio.patch('/attendance-excuses/$id/hr-decision', data: {'decision': decision, 'notes': notes});
  }

  // ============= Holidays =============

  /// جلب جميع الإجازات الرسمية
  Future<Response> getHolidays({int? year}) async {
    debugPrint('📤 Fetching holidays${year != null ? ' for year $year' : ''}');
    return await _dio.get('/settings/holidays/all', queryParameters: year != null ? {'year': year} : null);
  }

  /// جلب إجازات موظف في فترة معينة
  Future<Response> getEmployeeHolidays(String employeeId, String startDate, String endDate) async {
    debugPrint('📤 Fetching holidays for employee $employeeId');
    return await _dio.get('/settings/holidays/employee/$employeeId', queryParameters: {'startDate': startDate, 'endDate': endDate});
  }

  /// فحص إذا كان يوم إجازة
  Future<Response> checkHoliday(String date, String employeeId) async {
    debugPrint('📤 Checking holiday for $date');
    return await _dio.get('/settings/holidays/check', queryParameters: {'date': date, 'employeeId': employeeId});
  }

  // ============= Loan Payments =============

  /// جلب أقساط سلفة بالمعرف
  Future<Response> getLoanPayments(String advanceId) async {
    debugPrint('📤 Fetching loan payments for advance $advanceId');
    return await _dio.get('/loan-payments/advance/$advanceId');
  }

  /// جلب ملخص أقساط سلفة
  Future<Response> getLoanSummary(String advanceId) async {
    debugPrint('📤 Fetching loan summary for advance $advanceId');
    return await _dio.get('/loan-payments/summary/$advanceId');
  }

  /// جلب السلف النشطة
  Future<Response> getActiveLoans() async {
    debugPrint('📤 Fetching active loans');
    return await _dio.get('/loan-payments/active');
  }

  // ============= Retro Pay =============

  /// جلب تعديلاتي بأثر رجعي
  Future<Response> getMyRetroPay() async {
    debugPrint('📤 Fetching my retro pay');
    return await _dio.get('/retro-pay/my');
  }

  // ============= Expense Claims =============

  /// إنشاء مطالبة مصروفات
  Future<Response> createExpenseClaim(Map<String, dynamic> data) async {
    debugPrint('📤 Creating expense claim');
    return await _dio.post('/expense-claims', data: data);
  }

  /// جلب مطالباتي
  Future<Response> getMyExpenseClaims(Map<String, dynamic>? params) async {
    debugPrint('📤 Fetching my expense claims');
    return await _dio.get('/expense-claims/my', queryParameters: params);
  }

  /// جلب مطالبة بالمعرف
  Future<Response> getExpenseClaimById(String id) async {
    debugPrint('📤 Fetching expense claim $id');
    return await _dio.get('/expense-claims/$id');
  }

  /// إلغاء مطالبة
  Future<Response> cancelExpenseClaim(String id) async {
    debugPrint('📤 Cancelling expense claim $id');
    return await _dio.delete('/expense-claims/$id');
  }

  /// جلب المطالبات المعلقة (مدير)
  Future<Response> getPendingExpenseClaims(Map<String, dynamic>? params) async {
    debugPrint('📤 Fetching pending expense claims');
    return await _dio.get('/expense-claims/pending', queryParameters: params);
  }

  /// الموافقة على مطالبة
  Future<Response> approveExpenseClaim(String id, {String? notes}) async {
    debugPrint('📤 Approving expense claim $id');
    return await _dio.patch('/expense-claims/$id/approve', data: {'notes': notes});
  }

  /// رفض مطالبة
  Future<Response> rejectExpenseClaim(String id, {String? notes}) async {
    debugPrint('📤 Rejecting expense claim $id');
    return await _dio.patch('/expense-claims/$id/reject', data: {'notes': notes});
  }

  // ============= Timesheets =============

  /// جلب جداول دوامي
  Future<Response> getMyTimesheets(Map<String, dynamic>? params) async {
    debugPrint('📤 Fetching my timesheets');
    return await _dio.get('/timesheets/my', queryParameters: params);
  }

  /// جلب جدول دوام بالمعرف
  Future<Response> getTimesheetById(String id) async {
    debugPrint('📤 Fetching timesheet $id');
    return await _dio.get('/timesheets/$id');
  }

  /// إنشاء جدول دوام
  Future<Response> createTimesheet(Map<String, dynamic> data) async {
    debugPrint('📤 Creating timesheet');
    return await _dio.post('/timesheets', data: data);
  }

  /// تقديم جدول دوام للاعتماد
  Future<Response> submitTimesheet(String id, {String? notes}) async {
    debugPrint('📤 Submitting timesheet $id');
    return await _dio.post('/timesheets/$id/submit', data: {'notes': notes});
  }

  /// حذف جدول دوام
  Future<Response> deleteTimesheet(String id) async {
    debugPrint('📤 Deleting timesheet $id');
    return await _dio.delete('/timesheets/$id');
  }

  /// إضافة إدخال لجدول دوام
  Future<Response> addTimesheetEntry(String timesheetId, Map<String, dynamic> entry) async {
    debugPrint('📤 Adding entry to timesheet $timesheetId');
    return await _dio.post('/timesheets/$timesheetId/entries', data: entry);
  }

  /// إحصائيات جداول دوامي
  Future<Response> getMyTimesheetStats({String? startDate, String? endDate}) async {
    debugPrint('📤 Fetching my timesheet stats');
    return await _dio.get('/timesheets/my-stats', queryParameters: {'startDate': startDate, 'endDate': endDate});
  }

  // ============= KPI =============

  /// جلب مؤشراتي
  Future<Response> getMyKPIAssignments({String? cycleId}) async {
    debugPrint('📤 Fetching my KPI assignments');
    final params = <String, dynamic>{};
    if (cycleId != null) params['cycleId'] = cycleId;
    return await _dio.get('/kpi/assignments', queryParameters: params.isNotEmpty ? params : null);
  }

  /// جلب ملخص مؤشراتي
  Future<Response> getMyKPISummary({String? cycleId}) async {
    debugPrint('📤 Fetching my KPI summary');
    final query = cycleId != null ? '?cycleId=$cycleId' : '';
    return await _dio.get('/kpi/summary/my$query');
  }

  /// جلب تفاصيل مؤشر
  Future<Response> getKPIAssignmentById(String id) async {
    debugPrint('📤 Fetching KPI assignment $id');
    return await _dio.get('/kpi/assignments/$id');
  }

  // ============= AI Chat =============

  /// إرسال رسالة للذكاء الاصطناعي
  Future<Response> sendAIChatMessage(Map<String, dynamic> data) async {
    debugPrint('📤 Sending AI chat message');
    return await _dio.post('/ai/chat', data: data);
  }

  /// جلب سجل المحادثات
  Future<Response> getAIChatHistory() async {
    debugPrint('📤 Fetching AI chat history');
    return await _dio.get('/ai/chat/history');
  }

  // ============= Location Tracking =============

  /// جلب موقعي الحالي
  Future<Response> getMyLocation() async {
    debugPrint('📤 Fetching my location');
    return await _dio.get('/location-tracking/my');
  }

  /// إرسال تحديث موقع
  Future<Response> updateMyLocation(Map<String, dynamic> data) async {
    debugPrint('📤 Updating my location');
    return await _dio.post('/location-tracking/update', data: data);
  }

  /// جلب سجل مواقعي
  Future<Response> getMyLocationHistory(Map<String, dynamic>? params) async {
    debugPrint('📤 Fetching my location history');
    return await _dio.get('/location-tracking/my/history', queryParameters: params);
  }

  /// جلب أحداث خروجي
  Future<Response> getMyExitEvents({String? date}) async {
    debugPrint('📤 Fetching my exit events');
    return await _dio.get('/location-tracking/my/exit-events', queryParameters: date != null ? {'date': date} : null);
  }

  // ============= Sales Commission =============

  /// جلب عمولاتي
  Future<Response> getMyCommissions(Map<String, dynamic>? params) async {
    debugPrint('📤 Fetching my commissions');
    return await _dio.get('/payroll-calculation/commission/my', queryParameters: params);
  }

  /// جلب ملخص عمولاتي
  Future<Response> getMyCommissionSummary({String? period}) async {
    debugPrint('📤 Fetching my commission summary');
    return await _dio.get('/payroll-calculation/commission/my/summary', queryParameters: period != null ? {'period': period} : null);
  }

  // ============= Workflows =============

  /// جلب مهامي في سير العمل
  Future<Response> getMyWorkflowTasks(Map<String, dynamic>? params) async {
    debugPrint('📤 Fetching my workflow tasks');
    return await _dio.get('/workflows/my-tasks', queryParameters: params);
  }

  /// جلب تفاصيل مهمة سير عمل
  Future<Response> getWorkflowTaskById(String id) async {
    debugPrint('📤 Fetching workflow task $id');
    return await _dio.get('/workflows/instances/$id');
  }

  /// إكمال خطوة في سير العمل
  Future<Response> completeWorkflowStep(String instanceId, String stepId, Map<String, dynamic> data) async {
    debugPrint('📤 Completing workflow step $stepId');
    return await _dio.post('/workflows/instances/$instanceId/steps/$stepId/complete', data: data);
  }

  // ============= Audit Logs =============

  /// جلب سجلات التدقيق الخاصة بي
  Future<Response> getMyAuditLogs(Map<String, dynamic>? params) async {
    debugPrint('📤 Fetching my audit logs');
    return await _dio.get('/audit-logs/my', queryParameters: params);
  }

  /// جلب تفاصيل سجل تدقيق
  Future<Response> getAuditLogById(String id) async {
    debugPrint('📤 Fetching audit log $id');
    return await _dio.get('/audit-logs/$id');
  }

  // ============= Custody Audit =============

  /// جلب عهدي
  Future<Response> getMyCustodies() async {
    debugPrint('📤 Fetching my custodies');
    return await _dio.get('/custody/my');
  }

  /// جلب سجل عهدة
  Future<Response> getCustodyAuditLog(String assignmentId) async {
    debugPrint('📤 Fetching custody audit log $assignmentId');
    return await _dio.get('/custody/assignments/$assignmentId/audit');
  }

  // ============= Reports =============

  /// جلب التقارير المتاحة
  Future<Response> getAvailableReports() async {
    debugPrint('📤 Fetching available reports');
    return await _dio.get('/reports/available');
  }

  /// جلب تقرير
  Future<Response> getReport(String reportId, Map<String, dynamic>? params) async {
    debugPrint('📤 Fetching report $reportId');
    return await _dio.get('/reports/$reportId', queryParameters: params);
  }

  /// جلب ملخصي
  Future<Response> getMyDashboardSummary() async {
    debugPrint('📤 Fetching my dashboard summary');
    return await _dio.get('/reports/my-summary');
  }

  // ============= AI Predictive =============

  /// جلب التنبؤات
  Future<Response> getMyPredictions() async {
    debugPrint('📤 Fetching my predictions');
    return await _dio.get('/ai/predictions/my');
  }

  /// جلب تحليل الأداء
  Future<Response> getPerformanceAnalysis() async {
    debugPrint('📤 Fetching performance analysis');
    return await _dio.get('/ai/analysis/performance');
  }

  // ============= Smart Policies =============

  /// جلب السياسات النشطة
  Future<Response> getActivePolicies() async {
    debugPrint('📤 Fetching active policies');
    return await _dio.get('/policies/active');
  }

  /// جلب تفاصيل سياسة
  Future<Response> getPolicyById(String id) async {
    debugPrint('📤 Fetching policy $id');
    return await _dio.get('/policies/$id');
  }

  /// جلب سياساتي المطبقة
  Future<Response> getMyApplicablePolicies() async {
    debugPrint('📤 Fetching my applicable policies');
    return await _dio.get('/policies/my');
  }
}

