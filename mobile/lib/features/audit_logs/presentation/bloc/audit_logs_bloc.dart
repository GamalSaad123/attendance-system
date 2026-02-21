import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/audit_logs_remote_datasource.dart';

abstract class AuditLogsEvent extends Equatable { @override List<Object?> get props => []; }
class LoadMyAuditLogs extends AuditLogsEvent {}

abstract class AuditLogsState extends Equatable { @override List<Object?> get props => []; }
class AuditLogsInitial extends AuditLogsState {}
class AuditLogsLoading extends AuditLogsState {}
class AuditLogsLoaded extends AuditLogsState {
  final List<dynamic> logs;
  AuditLogsLoaded(this.logs);
  @override List<Object?> get props => [logs];
}
class AuditLogsError extends AuditLogsState {
  final String message;
  AuditLogsError(this.message);
  @override List<Object?> get props => [message];
}

class AuditLogsBloc extends Bloc<AuditLogsEvent, AuditLogsState> {
  final AuditLogsRemoteDataSource _ds;
  AuditLogsBloc(this._ds) : super(AuditLogsInitial()) {
    on<LoadMyAuditLogs>((event, emit) async {
      emit(AuditLogsLoading());
      try {
        final result = await _ds.getMyAuditLogs(null);
        final list = result is List ? result : (result is Map ? (result['data'] ?? []) : []);
        emit(AuditLogsLoaded(List<dynamic>.from(list)));
      } catch (e) { emit(AuditLogsError(e.toString())); }
    });
  }
}
