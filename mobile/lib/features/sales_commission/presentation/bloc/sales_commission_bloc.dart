import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/sales_commission_remote_datasource.dart';

abstract class SalesCommissionEvent extends Equatable { @override List<Object?> get props => []; }
class LoadMyCommissions extends SalesCommissionEvent {}
class LoadCommissionSummary extends SalesCommissionEvent {}

abstract class SalesCommissionState extends Equatable { @override List<Object?> get props => []; }
class SalesCommissionInitial extends SalesCommissionState {}
class SalesCommissionLoading extends SalesCommissionState {}
class CommissionsLoaded extends SalesCommissionState {
  final List<dynamic> commissions;
  CommissionsLoaded(this.commissions);
  @override List<Object?> get props => [commissions];
}
class CommissionSummaryLoaded extends SalesCommissionState {
  final Map<String, dynamic> summary;
  CommissionSummaryLoaded(this.summary);
  @override List<Object?> get props => [summary];
}
class SalesCommissionError extends SalesCommissionState {
  final String message;
  SalesCommissionError(this.message);
  @override List<Object?> get props => [message];
}

class SalesCommissionBloc extends Bloc<SalesCommissionEvent, SalesCommissionState> {
  final SalesCommissionRemoteDataSource _ds;
  SalesCommissionBloc(this._ds) : super(SalesCommissionInitial()) {
    on<LoadMyCommissions>((event, emit) async {
      emit(SalesCommissionLoading());
      try {
        final result = await _ds.getMyCommissions(null);
        final list = result is List ? result : (result is Map ? (result['data'] ?? []) : []);
        emit(CommissionsLoaded(List<dynamic>.from(list)));
      } catch (e) { emit(SalesCommissionError(e.toString())); }
    });
    on<LoadCommissionSummary>((event, emit) async {
      emit(SalesCommissionLoading());
      try {
        final result = await _ds.getMyCommissionSummary();
        emit(CommissionSummaryLoaded(Map<String, dynamic>.from(result)));
      } catch (e) { emit(SalesCommissionError(e.toString())); }
    });
  }
}
