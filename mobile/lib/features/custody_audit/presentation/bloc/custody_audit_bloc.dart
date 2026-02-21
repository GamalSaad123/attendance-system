import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/custody_audit_remote_datasource.dart';

abstract class CustodyAuditEvent extends Equatable { @override List<Object?> get props => []; }
class LoadMyCustodies extends CustodyAuditEvent {}

abstract class CustodyAuditState extends Equatable { @override List<Object?> get props => []; }
class CustodyAuditInitial extends CustodyAuditState {}
class CustodyAuditLoading extends CustodyAuditState {}
class CustodyAuditLoaded extends CustodyAuditState {
  final List<dynamic> custodies;
  CustodyAuditLoaded(this.custodies);
  @override List<Object?> get props => [custodies];
}
class CustodyAuditError extends CustodyAuditState {
  final String message;
  CustodyAuditError(this.message);
  @override List<Object?> get props => [message];
}

class CustodyAuditBloc extends Bloc<CustodyAuditEvent, CustodyAuditState> {
  final CustodyAuditRemoteDataSource _ds;
  CustodyAuditBloc(this._ds) : super(CustodyAuditInitial()) {
    on<LoadMyCustodies>((event, emit) async {
      emit(CustodyAuditLoading());
      try {
        final result = await _ds.getMyCustodies();
        final list = result is List ? result : (result is Map ? (result['data'] ?? []) : []);
        emit(CustodyAuditLoaded(List<dynamic>.from(list)));
      } catch (e) { emit(CustodyAuditError(e.toString())); }
    });
  }
}
