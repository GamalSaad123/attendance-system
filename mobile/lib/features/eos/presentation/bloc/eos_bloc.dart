import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/eos_breakdown_entity.dart';
import '../../domain/entities/termination_entity.dart';
import '../../domain/entities/eos_enums.dart';
import '../../domain/repositories/eos_repository.dart';

// ==================== Events ====================

abstract class EosEvent extends Equatable {
  const EosEvent();

  @override
  List<Object?> get props => [];
}

/// Load terminations list
class LoadTerminations extends EosEvent {
  final String? status;
  const LoadTerminations({this.status});

  @override
  List<Object?> get props => [status];
}

/// Refresh terminations list
class RefreshTerminations extends EosEvent {
  final String? status;
  const RefreshTerminations({this.status});

  @override
  List<Object?> get props => [status];
}

/// Load termination details
class LoadTerminationDetails extends EosEvent {
  final String id;
  const LoadTerminationDetails(this.id);

  @override
  List<Object?> get props => [id];
}

/// Calculate EOS for employee
class CalculateEos extends EosEvent {
  final String userId;
  final EosReason reason;
  final DateTime lastWorkingDay;
  final double? overrideBaseSalary;
  final int? overrideRemainingLeaveDays;

  const CalculateEos({
    required this.userId,
    required this.reason,
    required this.lastWorkingDay,
    this.overrideBaseSalary,
    this.overrideRemainingLeaveDays,
  });

  @override
  List<Object?> get props => [userId, reason, lastWorkingDay, overrideBaseSalary, overrideRemainingLeaveDays];
}

/// Terminate employee
class TerminateEmployee extends EosEvent {
  final String userId;
  final EosReason reason;
  final DateTime lastWorkingDay;
  final double? overrideBaseSalary;
  final int? overrideRemainingLeaveDays;
  final String? notes;

  const TerminateEmployee({
    required this.userId,
    required this.reason,
    required this.lastWorkingDay,
    this.overrideBaseSalary,
    this.overrideRemainingLeaveDays,
    this.notes,
  });

  @override
  List<Object?> get props => [userId, reason, lastWorkingDay, overrideBaseSalary, overrideRemainingLeaveDays, notes];
}

/// Approve termination
class ApproveTermination extends EosEvent {
  final String id;
  const ApproveTermination(this.id);

  @override
  List<Object?> get props => [id];
}

/// Cancel termination
class CancelTermination extends EosEvent {
  final String id;
  const CancelTermination(this.id);

  @override
  List<Object?> get props => [id];
}

/// Clear calculation result
class ClearCalculation extends EosEvent {
  const ClearCalculation();
}

// ==================== States ====================

abstract class EosState extends Equatable {
  const EosState();

  @override
  List<Object?> get props => [];
}

class EosInitial extends EosState {
  const EosInitial();
}

class EosLoading extends EosState {
  const EosLoading();
}

/// Terminations list loaded
class TerminationsLoaded extends EosState {
  final List<TerminationEntity> terminations;

  const TerminationsLoaded(this.terminations);

  @override
  List<Object?> get props => [terminations];
}

/// Single termination details loaded
class TerminationDetailsLoaded extends EosState {
  final TerminationEntity termination;

  const TerminationDetailsLoaded(this.termination);

  @override
  List<Object?> get props => [termination];
}

/// EOS calculation result
class EosCalculated extends EosState {
  final EosBreakdownEntity breakdown;

  const EosCalculated(this.breakdown);

  @override
  List<Object?> get props => [breakdown];
}

/// Employee terminated successfully
class EmployeeTerminated extends EosState {
  final TerminationEntity termination;

  const EmployeeTerminated(this.termination);

  @override
  List<Object?> get props => [termination];
}

/// Termination action completed (approve/cancel)
class TerminationActionCompleted extends EosState {
  final TerminationEntity termination;
  final String message;

  const TerminationActionCompleted(this.termination, this.message);

  @override
  List<Object?> get props => [termination, message];
}

class EosError extends EosState {
  final String message;

  const EosError(this.message);

  @override
  List<Object?> get props => [message];
}

// ==================== Bloc ====================

class EosBloc extends Bloc<EosEvent, EosState> {
  final EosRepository _repository;

  EosBloc(this._repository) : super(const EosInitial()) {
    on<LoadTerminations>(_onLoadTerminations);
    on<RefreshTerminations>(_onRefreshTerminations);
    on<LoadTerminationDetails>(_onLoadTerminationDetails);
    on<CalculateEos>(_onCalculateEos);
    on<TerminateEmployee>(_onTerminateEmployee);
    on<ApproveTermination>(_onApproveTermination);
    on<CancelTermination>(_onCancelTermination);
    on<ClearCalculation>(_onClearCalculation);
  }

  Future<void> _onLoadTerminations(
    LoadTerminations event,
    Emitter<EosState> emit,
  ) async {
    emit(const EosLoading());
    try {
      final terminations = await _repository.getTerminations(status: event.status);
      emit(TerminationsLoaded(terminations));
    } catch (e) {
      emit(EosError('فشل في تحميل طلبات الإنهاء: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }

  Future<void> _onRefreshTerminations(
    RefreshTerminations event,
    Emitter<EosState> emit,
  ) async {
    try {
      final terminations = await _repository.getTerminations(status: event.status);
      emit(TerminationsLoaded(terminations));
    } catch (e) {
      emit(EosError('فشل في تحميل طلبات الإنهاء: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }

  Future<void> _onLoadTerminationDetails(
    LoadTerminationDetails event,
    Emitter<EosState> emit,
  ) async {
    emit(const EosLoading());
    try {
      final termination = await _repository.getTerminationById(event.id);
      emit(TerminationDetailsLoaded(termination));
    } catch (e) {
      emit(EosError('فشل في تحميل تفاصيل الطلب: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }

  Future<void> _onCalculateEos(
    CalculateEos event,
    Emitter<EosState> emit,
  ) async {
    emit(const EosLoading());
    try {
      final breakdown = await _repository.calculateEos(
        userId: event.userId,
        reason: event.reason,
        lastWorkingDay: event.lastWorkingDay,
        overrideBaseSalary: event.overrideBaseSalary,
        overrideRemainingLeaveDays: event.overrideRemainingLeaveDays,
      );
      emit(EosCalculated(breakdown));
    } catch (e) {
      emit(EosError('فشل في حساب المكافأة: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }

  Future<void> _onTerminateEmployee(
    TerminateEmployee event,
    Emitter<EosState> emit,
  ) async {
    emit(const EosLoading());
    try {
      final termination = await _repository.terminateEmployee(
        userId: event.userId,
        reason: event.reason,
        lastWorkingDay: event.lastWorkingDay,
        overrideBaseSalary: event.overrideBaseSalary,
        overrideRemainingLeaveDays: event.overrideRemainingLeaveDays,
        notes: event.notes,
      );
      emit(EmployeeTerminated(termination));
    } catch (e) {
      emit(EosError('فشل في إنهاء الخدمات: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }

  Future<void> _onApproveTermination(
    ApproveTermination event,
    Emitter<EosState> emit,
  ) async {
    emit(const EosLoading());
    try {
      final termination = await _repository.approveTermination(event.id);
      emit(TerminationActionCompleted(termination, 'تمت الموافقة بنجاح'));
    } catch (e) {
      emit(EosError('فشل في الموافقة: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }

  Future<void> _onCancelTermination(
    CancelTermination event,
    Emitter<EosState> emit,
  ) async {
    emit(const EosLoading());
    try {
      final termination = await _repository.cancelTermination(event.id);
      emit(TerminationActionCompleted(termination, 'تم إلغاء الطلب'));
    } catch (e) {
      emit(EosError('فشل في الإلغاء: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }

  void _onClearCalculation(
    ClearCalculation event,
    Emitter<EosState> emit,
  ) {
    emit(const EosInitial());
  }
}
