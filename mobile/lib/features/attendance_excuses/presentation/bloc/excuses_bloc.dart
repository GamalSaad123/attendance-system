import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/excuses_remote_datasource.dart';

// Events
abstract class ExcusesEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadMyExcuses extends ExcusesEvent {}
class LoadPendingExcuses extends ExcusesEvent {}
class LoadExcuseStats extends ExcusesEvent {}

class CreateExcuse extends ExcusesEvent {
  final Map<String, dynamic> data;
  CreateExcuse(this.data);
  @override
  List<Object?> get props => [data];
}

class CancelExcuse extends ExcusesEvent {
  final String id;
  CancelExcuse(this.id);
  @override
  List<Object?> get props => [id];
}

class ApproveExcuse extends ExcusesEvent {
  final String id;
  final bool isManager;
  final String? notes;
  ApproveExcuse(this.id, {this.isManager = true, this.notes});
  @override
  List<Object?> get props => [id, isManager, notes];
}

class RejectExcuse extends ExcusesEvent {
  final String id;
  final bool isManager;
  final String? notes;
  RejectExcuse(this.id, {this.isManager = true, this.notes});
  @override
  List<Object?> get props => [id, isManager, notes];
}

// States
abstract class ExcusesState extends Equatable {
  @override
  List<Object?> get props => [];
}

class ExcusesInitial extends ExcusesState {}
class ExcusesLoading extends ExcusesState {}

class ExcusesLoaded extends ExcusesState {
  final List<dynamic> excuses;
  final Map<String, dynamic>? pagination;
  ExcusesLoaded(this.excuses, {this.pagination});
  @override
  List<Object?> get props => [excuses, pagination];
}

class PendingExcusesLoaded extends ExcusesState {
  final List<dynamic> excuses;
  PendingExcusesLoaded(this.excuses);
  @override
  List<Object?> get props => [excuses];
}

class ExcuseStatsLoaded extends ExcusesState {
  final Map<String, dynamic> stats;
  ExcuseStatsLoaded(this.stats);
  @override
  List<Object?> get props => [stats];
}

class ExcuseCreated extends ExcusesState {}
class ExcuseCancelled extends ExcusesState {}
class ExcuseDecisionMade extends ExcusesState {}
class ExcusesError extends ExcusesState {
  final String message;
  ExcusesError(this.message);
  @override
  List<Object?> get props => [message];
}

// BLoC
class ExcusesBloc extends Bloc<ExcusesEvent, ExcusesState> {
  final ExcusesRemoteDataSource _dataSource;

  ExcusesBloc(this._dataSource) : super(ExcusesInitial()) {
    on<LoadMyExcuses>(_onLoadMyExcuses);
    on<LoadPendingExcuses>(_onLoadPendingExcuses);
    on<LoadExcuseStats>(_onLoadExcuseStats);
    on<CreateExcuse>(_onCreateExcuse);
    on<CancelExcuse>(_onCancelExcuse);
    on<ApproveExcuse>(_onApproveExcuse);
    on<RejectExcuse>(_onRejectExcuse);
  }

  Future<void> _onLoadMyExcuses(LoadMyExcuses event, Emitter<ExcusesState> emit) async {
    emit(ExcusesLoading());
    try {
      final result = await _dataSource.getMyExcuses(null);
      final list = result is Map ? (result['data'] ?? []) : (result is List ? result : []);
      final pagination = result is Map ? result['pagination'] : null;
      emit(ExcusesLoaded(List<dynamic>.from(list), pagination: pagination));
    } catch (e) {
      emit(ExcusesError(e.toString()));
    }
  }

  Future<void> _onLoadPendingExcuses(LoadPendingExcuses event, Emitter<ExcusesState> emit) async {
    emit(ExcusesLoading());
    try {
      final result = await _dataSource.getPendingExcuses(null);
      final list = result is Map ? (result['data'] ?? []) : (result is List ? result : []);
      emit(PendingExcusesLoaded(List<dynamic>.from(list)));
    } catch (e) {
      emit(ExcusesError(e.toString()));
    }
  }

  Future<void> _onLoadExcuseStats(LoadExcuseStats event, Emitter<ExcusesState> emit) async {
    try {
      final result = await _dataSource.getExcuseStats();
      emit(ExcuseStatsLoaded(Map<String, dynamic>.from(result)));
    } catch (e) {
      emit(ExcusesError(e.toString()));
    }
  }

  Future<void> _onCreateExcuse(CreateExcuse event, Emitter<ExcusesState> emit) async {
    emit(ExcusesLoading());
    try {
      await _dataSource.createExcuse(event.data);
      emit(ExcuseCreated());
    } catch (e) {
      emit(ExcusesError(e.toString()));
    }
  }

  Future<void> _onCancelExcuse(CancelExcuse event, Emitter<ExcusesState> emit) async {
    emit(ExcusesLoading());
    try {
      await _dataSource.cancelExcuse(event.id);
      emit(ExcuseCancelled());
    } catch (e) {
      emit(ExcusesError(e.toString()));
    }
  }

  Future<void> _onApproveExcuse(ApproveExcuse event, Emitter<ExcusesState> emit) async {
    emit(ExcusesLoading());
    try {
      if (event.isManager) {
        await _dataSource.managerDecision(event.id, 'APPROVED', notes: event.notes);
      } else {
        await _dataSource.hrDecision(event.id, 'APPROVED', notes: event.notes);
      }
      emit(ExcuseDecisionMade());
    } catch (e) {
      emit(ExcusesError(e.toString()));
    }
  }

  Future<void> _onRejectExcuse(RejectExcuse event, Emitter<ExcusesState> emit) async {
    emit(ExcusesLoading());
    try {
      if (event.isManager) {
        await _dataSource.managerDecision(event.id, 'REJECTED', notes: event.notes);
      } else {
        await _dataSource.hrDecision(event.id, 'REJECTED', notes: event.notes);
      }
      emit(ExcuseDecisionMade());
    } catch (e) {
      emit(ExcusesError(e.toString()));
    }
  }
}
