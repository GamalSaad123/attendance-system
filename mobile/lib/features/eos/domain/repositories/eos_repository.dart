import '../entities/eos_breakdown_entity.dart';
import '../entities/termination_entity.dart';
import '../entities/eos_enums.dart';

/// Abstract repository for EOS operations
abstract class EosRepository {
  /// Calculate EOS for an employee (preview)
  Future<EosBreakdownEntity> calculateEos({
    required String userId,
    required EosReason reason,
    required DateTime lastWorkingDay,
    double? overrideBaseSalary,
    int? overrideRemainingLeaveDays,
  });

  /// Terminate employee and create settlement record
  Future<TerminationEntity> terminateEmployee({
    required String userId,
    required EosReason reason,
    required DateTime lastWorkingDay,
    double? overrideBaseSalary,
    int? overrideRemainingLeaveDays,
    String? notes,
  });

  /// Get list of termination requests
  Future<List<TerminationEntity>> getTerminations({String? status});

  /// Get termination details by ID
  Future<TerminationEntity> getTerminationById(String id);

  /// Approve a termination request
  Future<TerminationEntity> approveTermination(String id);

  /// Cancel a termination request
  Future<TerminationEntity> cancelTermination(String id);
}
