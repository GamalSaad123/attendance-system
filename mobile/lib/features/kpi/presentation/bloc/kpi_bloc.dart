import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/kpi_remote_datasource.dart';

abstract class KpiEvent extends Equatable { @override List<Object?> get props => []; }
class LoadMyKPIs extends KpiEvent {}
class LoadKPISummary extends KpiEvent {}

abstract class KpiState extends Equatable { @override List<Object?> get props => []; }
class KpiInitial extends KpiState {}
class KpiLoading extends KpiState {}
class KpiAssignmentsLoaded extends KpiState {
  final List<dynamic> assignments;
  KpiAssignmentsLoaded(this.assignments);
  @override List<Object?> get props => [assignments];
}
class KpiSummaryLoaded extends KpiState {
  final Map<String, dynamic> summary;
  KpiSummaryLoaded(this.summary);
  @override List<Object?> get props => [summary];
}
class KpiError extends KpiState {
  final String message;
  KpiError(this.message);
  @override List<Object?> get props => [message];
}

class KpiBloc extends Bloc<KpiEvent, KpiState> {
  final KpiRemoteDataSource _ds;
  KpiBloc(this._ds) : super(KpiInitial()) {
    on<LoadMyKPIs>((event, emit) async {
      emit(KpiLoading());
      try {
        final result = await _ds.getMyAssignments();
        final list = result is List ? result : (result is Map ? (result['data'] ?? []) : []);
        emit(KpiAssignmentsLoaded(List<dynamic>.from(list)));
      } catch (e) { emit(KpiError(e.toString())); }
    });
    on<LoadKPISummary>((event, emit) async {
      emit(KpiLoading());
      try {
        final result = await _ds.getMySummary();
        emit(KpiSummaryLoaded(Map<String, dynamic>.from(result)));
      } catch (e) { emit(KpiError(e.toString())); }
    });
  }
}
