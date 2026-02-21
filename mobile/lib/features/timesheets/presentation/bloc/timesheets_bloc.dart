import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/timesheets_remote_datasource.dart';

abstract class TimesheetsEvent extends Equatable { @override List<Object?> get props => []; }
class LoadMyTimesheets extends TimesheetsEvent {}
class LoadTimesheetStats extends TimesheetsEvent {}
class CreateTimesheet extends TimesheetsEvent {
  final Map<String, dynamic> data;
  CreateTimesheet(this.data);
  @override List<Object?> get props => [data];
}
class SubmitTimesheet extends TimesheetsEvent {
  final String id;
  SubmitTimesheet(this.id);
  @override List<Object?> get props => [id];
}

abstract class TimesheetsState extends Equatable { @override List<Object?> get props => []; }
class TimesheetsInitial extends TimesheetsState {}
class TimesheetsLoading extends TimesheetsState {}
class TimesheetsLoaded extends TimesheetsState {
  final List<dynamic> timesheets;
  TimesheetsLoaded(this.timesheets);
  @override List<Object?> get props => [timesheets];
}
class TimesheetStatsLoaded extends TimesheetsState {
  final Map<String, dynamic> stats;
  TimesheetStatsLoaded(this.stats);
  @override List<Object?> get props => [stats];
}
class TimesheetCreated extends TimesheetsState {}
class TimesheetSubmitted extends TimesheetsState {}
class TimesheetsError extends TimesheetsState {
  final String message;
  TimesheetsError(this.message);
  @override List<Object?> get props => [message];
}

class TimesheetsBloc extends Bloc<TimesheetsEvent, TimesheetsState> {
  final TimesheetsRemoteDataSource _ds;
  TimesheetsBloc(this._ds) : super(TimesheetsInitial()) {
    on<LoadMyTimesheets>((event, emit) async {
      emit(TimesheetsLoading());
      try {
        final result = await _ds.getMyTimesheets(null);
        final list = result is Map ? (result['data'] ?? []) : (result is List ? result : []);
        emit(TimesheetsLoaded(List<dynamic>.from(list)));
      } catch (e) { emit(TimesheetsError(e.toString())); }
    });
    on<LoadTimesheetStats>((event, emit) async {
      try {
        final result = await _ds.getMyStats();
        emit(TimesheetStatsLoaded(Map<String, dynamic>.from(result)));
      } catch (e) { emit(TimesheetsError(e.toString())); }
    });
    on<CreateTimesheet>((event, emit) async {
      emit(TimesheetsLoading());
      try { await _ds.createTimesheet(event.data); emit(TimesheetCreated()); }
      catch (e) { emit(TimesheetsError(e.toString())); }
    });
    on<SubmitTimesheet>((event, emit) async {
      emit(TimesheetsLoading());
      try { await _ds.submitTimesheet(event.id); emit(TimesheetSubmitted()); }
      catch (e) { emit(TimesheetsError(e.toString())); }
    });
  }
}
