import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/expense_claims_remote_datasource.dart';

abstract class ExpenseClaimsEvent extends Equatable {
  @override
  List<Object?> get props => [];
}
class LoadMyExpenseClaims extends ExpenseClaimsEvent {}
class LoadPendingExpenseClaims extends ExpenseClaimsEvent {}
class CreateExpenseClaim extends ExpenseClaimsEvent {
  final Map<String, dynamic> data;
  CreateExpenseClaim(this.data);
  @override
  List<Object?> get props => [data];
}
class CancelExpenseClaim extends ExpenseClaimsEvent {
  final String id;
  CancelExpenseClaim(this.id);
  @override
  List<Object?> get props => [id];
}
class ApproveExpenseClaim extends ExpenseClaimsEvent {
  final String id;
  final String? notes;
  ApproveExpenseClaim(this.id, {this.notes});
  @override
  List<Object?> get props => [id, notes];
}
class RejectExpenseClaim extends ExpenseClaimsEvent {
  final String id;
  final String? notes;
  RejectExpenseClaim(this.id, {this.notes});
  @override
  List<Object?> get props => [id, notes];
}

abstract class ExpenseClaimsState extends Equatable {
  @override
  List<Object?> get props => [];
}
class ExpenseClaimsInitial extends ExpenseClaimsState {}
class ExpenseClaimsLoading extends ExpenseClaimsState {}
class ExpenseClaimsLoaded extends ExpenseClaimsState {
  final List<dynamic> claims;
  ExpenseClaimsLoaded(this.claims);
  @override
  List<Object?> get props => [claims];
}
class ExpenseClaimCreated extends ExpenseClaimsState {}
class ExpenseClaimCancelled extends ExpenseClaimsState {}
class ExpenseClaimDecisionMade extends ExpenseClaimsState {}
class ExpenseClaimsError extends ExpenseClaimsState {
  final String message;
  ExpenseClaimsError(this.message);
  @override
  List<Object?> get props => [message];
}

class ExpenseClaimsBloc extends Bloc<ExpenseClaimsEvent, ExpenseClaimsState> {
  final ExpenseClaimsRemoteDataSource _ds;
  ExpenseClaimsBloc(this._ds) : super(ExpenseClaimsInitial()) {
    on<LoadMyExpenseClaims>((event, emit) async {
      emit(ExpenseClaimsLoading());
      try {
        final result = await _ds.getMyExpenseClaims(null);
        final list = result is Map ? (result['data'] ?? []) : (result is List ? result : []);
        emit(ExpenseClaimsLoaded(List<dynamic>.from(list)));
      } catch (e) { emit(ExpenseClaimsError(e.toString())); }
    });
    on<LoadPendingExpenseClaims>((event, emit) async {
      emit(ExpenseClaimsLoading());
      try {
        final result = await _ds.getPendingExpenseClaims(null);
        final list = result is Map ? (result['data'] ?? []) : (result is List ? result : []);
        emit(ExpenseClaimsLoaded(List<dynamic>.from(list)));
      } catch (e) { emit(ExpenseClaimsError(e.toString())); }
    });
    on<CreateExpenseClaim>((event, emit) async {
      emit(ExpenseClaimsLoading());
      try { await _ds.createExpenseClaim(event.data); emit(ExpenseClaimCreated()); }
      catch (e) { emit(ExpenseClaimsError(e.toString())); }
    });
    on<CancelExpenseClaim>((event, emit) async {
      emit(ExpenseClaimsLoading());
      try { await _ds.cancelExpenseClaim(event.id); emit(ExpenseClaimCancelled()); }
      catch (e) { emit(ExpenseClaimsError(e.toString())); }
    });
    on<ApproveExpenseClaim>((event, emit) async {
      emit(ExpenseClaimsLoading());
      try { await _ds.approveExpenseClaim(event.id, notes: event.notes); emit(ExpenseClaimDecisionMade()); }
      catch (e) { emit(ExpenseClaimsError(e.toString())); }
    });
    on<RejectExpenseClaim>((event, emit) async {
      emit(ExpenseClaimsLoading());
      try { await _ds.rejectExpenseClaim(event.id, notes: event.notes); emit(ExpenseClaimDecisionMade()); }
      catch (e) { emit(ExpenseClaimsError(e.toString())); }
    });
  }
}
