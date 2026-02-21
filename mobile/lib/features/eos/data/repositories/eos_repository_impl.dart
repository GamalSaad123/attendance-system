import '../datasources/eos_remote_datasource.dart';
import '../../domain/entities/eos_breakdown_entity.dart';
import '../../domain/entities/termination_entity.dart';
import '../../domain/entities/eos_enums.dart';
import '../../domain/repositories/eos_repository.dart';

/// Implementation of EosRepository
class EosRepositoryImpl implements EosRepository {
  final EosRemoteDataSource _remoteDataSource;

  EosRepositoryImpl(this._remoteDataSource);

  @override
  Future<EosBreakdownEntity> calculateEos({
    required String userId,
    required EosReason reason,
    required DateTime lastWorkingDay,
    double? overrideBaseSalary,
    int? overrideRemainingLeaveDays,
  }) async {
    return await _remoteDataSource.calculateEos(
      userId: userId,
      reason: reason,
      lastWorkingDay: lastWorkingDay,
      overrideBaseSalary: overrideBaseSalary,
      overrideRemainingLeaveDays: overrideRemainingLeaveDays,
    );
  }

  @override
  Future<TerminationEntity> terminateEmployee({
    required String userId,
    required EosReason reason,
    required DateTime lastWorkingDay,
    double? overrideBaseSalary,
    int? overrideRemainingLeaveDays,
    String? notes,
  }) async {
    return await _remoteDataSource.terminateEmployee(
      userId: userId,
      reason: reason,
      lastWorkingDay: lastWorkingDay,
      overrideBaseSalary: overrideBaseSalary,
      overrideRemainingLeaveDays: overrideRemainingLeaveDays,
      notes: notes,
    );
  }

  @override
  Future<List<TerminationEntity>> getTerminations({String? status}) async {
    return await _remoteDataSource.getTerminations(status: status);
  }

  @override
  Future<TerminationEntity> getTerminationById(String id) async {
    return await _remoteDataSource.getTerminationById(id);
  }

  @override
  Future<TerminationEntity> approveTermination(String id) async {
    return await _remoteDataSource.approveTermination(id);
  }

  @override
  Future<TerminationEntity> cancelTermination(String id) async {
    return await _remoteDataSource.cancelTermination(id);
  }
}
