import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/reports_remote_datasource.dart';

abstract class ReportsEvent extends Equatable { @override List<Object?> get props => []; }
class LoadAvailableReports extends ReportsEvent {}
class LoadDashboardSummary extends ReportsEvent {}

abstract class ReportsState extends Equatable { @override List<Object?> get props => []; }
class ReportsInitial extends ReportsState {}
class ReportsLoading extends ReportsState {}
class ReportsListLoaded extends ReportsState {
  final List<dynamic> reports;
  ReportsListLoaded(this.reports);
  @override List<Object?> get props => [reports];
}
class DashboardSummaryLoaded extends ReportsState {
  final Map<String, dynamic> summary;
  DashboardSummaryLoaded(this.summary);
  @override List<Object?> get props => [summary];
}
class ReportsError extends ReportsState {
  final String message;
  ReportsError(this.message);
  @override List<Object?> get props => [message];
}

class ReportsBloc extends Bloc<ReportsEvent, ReportsState> {
  final ReportsRemoteDataSource _ds;
  ReportsBloc(this._ds) : super(ReportsInitial()) {
    on<LoadAvailableReports>((event, emit) async {
      emit(ReportsLoading());
      try {
        final result = await _ds.getAvailableReports();
        final list = result is List ? result : (result is Map ? (result['data'] ?? []) : []);
        emit(ReportsListLoaded(List<dynamic>.from(list)));
      } catch (e) { emit(ReportsError(e.toString())); }
    });
    on<LoadDashboardSummary>((event, emit) async {
      emit(ReportsLoading());
      try {
        final result = await _ds.getMyDashboardSummary();
        emit(DashboardSummaryLoaded(Map<String, dynamic>.from(result)));
      } catch (e) { emit(ReportsError(e.toString())); }
    });
  }
}
