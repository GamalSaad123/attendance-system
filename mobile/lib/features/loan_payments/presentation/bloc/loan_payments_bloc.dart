import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/loan_payments_remote_datasource.dart';

// Events
abstract class LoanPaymentsEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadActiveLoans extends LoanPaymentsEvent {}

class LoadLoanSummary extends LoanPaymentsEvent {
  final String advanceId;
  LoadLoanSummary(this.advanceId);
  @override
  List<Object?> get props => [advanceId];
}

// States
abstract class LoanPaymentsState extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoanPaymentsInitial extends LoanPaymentsState {}
class LoanPaymentsLoading extends LoanPaymentsState {}

class ActiveLoansLoaded extends LoanPaymentsState {
  final List<dynamic> loans;
  ActiveLoansLoaded(this.loans);
  @override
  List<Object?> get props => [loans];
}

class LoanSummaryLoaded extends LoanPaymentsState {
  final Map<String, dynamic> summary;
  LoanSummaryLoaded(this.summary);
  @override
  List<Object?> get props => [summary];
}

class LoanPaymentsError extends LoanPaymentsState {
  final String message;
  LoanPaymentsError(this.message);
  @override
  List<Object?> get props => [message];
}

// BLoC
class LoanPaymentsBloc extends Bloc<LoanPaymentsEvent, LoanPaymentsState> {
  final LoanPaymentsRemoteDataSource _dataSource;

  LoanPaymentsBloc(this._dataSource) : super(LoanPaymentsInitial()) {
    on<LoadActiveLoans>(_onLoadActiveLoans);
    on<LoadLoanSummary>(_onLoadLoanSummary);
  }

  Future<void> _onLoadActiveLoans(LoadActiveLoans event, Emitter<LoanPaymentsState> emit) async {
    emit(LoanPaymentsLoading());
    try {
      final result = await _dataSource.getActiveLoans();
      final list = result is List ? result : (result is Map ? (result['data'] ?? []) : []);
      emit(ActiveLoansLoaded(List<dynamic>.from(list)));
    } catch (e) {
      emit(LoanPaymentsError(e.toString()));
    }
  }

  Future<void> _onLoadLoanSummary(LoadLoanSummary event, Emitter<LoanPaymentsState> emit) async {
    emit(LoanPaymentsLoading());
    try {
      final result = await _dataSource.getLoanSummary(event.advanceId);
      emit(LoanSummaryLoaded(Map<String, dynamic>.from(result)));
    } catch (e) {
      emit(LoanPaymentsError(e.toString()));
    }
  }
}
