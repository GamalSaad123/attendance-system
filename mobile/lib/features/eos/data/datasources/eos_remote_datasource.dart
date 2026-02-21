import '../../../../core/network/api_client.dart';
import '../../domain/entities/eos_breakdown_entity.dart';
import '../../domain/entities/termination_entity.dart';
import '../../domain/entities/eos_enums.dart';

/// Remote data source for EOS API calls
/// 
/// Follows the same pattern as DebtsRemoteDataSource and ContractsRemoteDataSource
class EosRemoteDataSource {
  final ApiClient _apiClient;

  EosRemoteDataSource(this._apiClient);

  /// Calculate EOS for an employee (preview)
  /// Backend returns: EosBreakdown object directly
  Future<EosBreakdownEntity> calculateEos({
    required String userId,
    required EosReason reason,
    required DateTime lastWorkingDay,
    double? overrideBaseSalary,
    int? overrideRemainingLeaveDays,
  }) async {
    try {
      final data = <String, dynamic>{
        'reason': reason.value,
        'lastWorkingDay': lastWorkingDay.toIso8601String().split('T')[0],
      };
      if (overrideBaseSalary != null) {
        data['overrideBaseSalary'] = overrideBaseSalary;
      }
      if (overrideRemainingLeaveDays != null) {
        data['overrideRemainingLeaveDays'] = overrideRemainingLeaveDays;
      }

      final response = await _apiClient.calculateEos(userId, data);
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = response.data;
        // Backend returns EosBreakdown directly
        final Map<String, dynamic> breakdownData = responseData is Map<String, dynamic>
            ? responseData
            : (responseData is Map && responseData['data'] != null 
                ? responseData['data'] as Map<String, dynamic> 
                : <String, dynamic>{});
        
        return EosBreakdownEntity.fromJson(breakdownData);
      } else {
        throw Exception('فشل في حساب المكافأة: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('خطأ في حساب نهاية الخدمة: $e');
    }
  }

  /// Terminate employee and create settlement record
  /// Backend returns: { termination: EmployeeTermination, calculation: EosBreakdown, message: string }
  Future<TerminationEntity> terminateEmployee({
    required String userId,
    required EosReason reason,
    required DateTime lastWorkingDay,
    double? overrideBaseSalary,
    int? overrideRemainingLeaveDays,
    String? notes,
  }) async {
    try {
      final data = <String, dynamic>{
        'reason': reason.value,
        'lastWorkingDay': lastWorkingDay.toIso8601String().split('T')[0],
      };
      if (overrideBaseSalary != null) {
        data['overrideBaseSalary'] = overrideBaseSalary;
      }
      if (overrideRemainingLeaveDays != null) {
        data['overrideRemainingLeaveDays'] = overrideRemainingLeaveDays;
      }
      if (notes != null && notes.isNotEmpty) {
        data['notes'] = notes;
      }

      final response = await _apiClient.terminateEmployee(userId, data);
      
      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseData = response.data;
        
        // Backend returns { termination: {...}, calculation: {...}, message: "..." }
        // We need to extract the 'termination' object
        if (responseData is Map<String, dynamic>) {
          if (responseData.containsKey('termination')) {
            return TerminationEntity.fromJson(responseData['termination'] as Map<String, dynamic>);
          }
          // Fallback: maybe wrapped in 'data'
          if (responseData.containsKey('data') && responseData['data'] is Map) {
            final dataObj = responseData['data'] as Map<String, dynamic>;
            if (dataObj.containsKey('termination')) {
              return TerminationEntity.fromJson(dataObj['termination'] as Map<String, dynamic>);
            }
            return TerminationEntity.fromJson(dataObj);
          }
          // Direct object
          return TerminationEntity.fromJson(responseData);
        }
        
        throw Exception('تنسيق البيانات غير متوقع');
      } else {
        throw Exception('فشل في إنهاء الخدمات: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('خطأ في إنهاء الخدمات: $e');
    }
  }

  /// Get list of termination requests
  /// Backend returns: List<EmployeeTermination> directly
  Future<List<TerminationEntity>> getTerminations({String? status}) async {
    try {
      final response = await _apiClient.getTerminations(status: status);
      
      if (response.statusCode == 200) {
        final data = response.data;
        // Handle both direct list and wrapped { data: [...] }
        final List<dynamic> terminations = data is List 
            ? data 
            : (data is Map && data['data'] != null ? data['data'] as List : []);
        
        return terminations
            .map((json) => TerminationEntity.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw Exception('فشل في تحميل الطلبات: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('خطأ في جلب طلبات الإنهاء: $e');
    }
  }

  /// Get termination details by ID
  /// Backend returns: EmployeeTermination object directly
  Future<TerminationEntity> getTerminationById(String id) async {
    try {
      final response = await _apiClient.getTerminationById(id);
      
      if (response.statusCode == 200) {
        final data = response.data;
        // Handle both direct object and wrapped { data: {...} }
        final Map<String, dynamic> termination = data is Map<String, dynamic>
            ? data
            : (data is Map && data['data'] != null 
                ? data['data'] as Map<String, dynamic> 
                : <String, dynamic>{});
        
        if (termination.isEmpty) {
          throw Exception('تنسيق البيانات غير متوقع أو طلب غير موجود');
        }
        
        return TerminationEntity.fromJson(termination);
      } else {
        throw Exception('فشل في تحميل التفاصيل: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('خطأ في جلب تفاصيل الطلب: $e');
    }
  }

  /// Approve a termination request
  /// Backend returns: { termination: EmployeeTermination, message: string }
  Future<TerminationEntity> approveTermination(String id) async {
    try {
      final response = await _apiClient.approveTermination(id);
      
      if (response.statusCode == 200) {
        final responseData = response.data;
        
        // Backend returns { termination: {...}, message: "..." }
        if (responseData is Map<String, dynamic>) {
          if (responseData.containsKey('termination')) {
            return TerminationEntity.fromJson(responseData['termination'] as Map<String, dynamic>);
          }
          // Fallback: maybe wrapped in 'data'
          if (responseData.containsKey('data') && responseData['data'] is Map) {
            final dataObj = responseData['data'] as Map<String, dynamic>;
            if (dataObj.containsKey('termination')) {
              return TerminationEntity.fromJson(dataObj['termination'] as Map<String, dynamic>);
            }
            return TerminationEntity.fromJson(dataObj);
          }
          // Direct object
          return TerminationEntity.fromJson(responseData);
        }
        
        throw Exception('تنسيق البيانات غير متوقع');
      } else {
        throw Exception('فشل في الموافقة: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('خطأ في الموافقة على الطلب: $e');
    }
  }

  /// Cancel a termination request
  /// Backend returns: EmployeeTermination object directly (from prisma.update)
  Future<TerminationEntity> cancelTermination(String id) async {
    try {
      final response = await _apiClient.cancelTermination(id);
      
      if (response.statusCode == 200) {
        final data = response.data;
        // Handle both direct object and wrapped { data: {...} }
        final Map<String, dynamic> termination = data is Map<String, dynamic>
            ? data
            : (data is Map && data['data'] != null 
                ? data['data'] as Map<String, dynamic> 
                : <String, dynamic>{});
        
        if (termination.isEmpty) {
          throw Exception('تنسيق البيانات غير متوقع أو فشل الإلغاء');
        }
        
        return TerminationEntity.fromJson(termination);
      } else {
        throw Exception('فشل في الإلغاء: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('خطأ في إلغاء الطلب: $e');
    }
  }
}
