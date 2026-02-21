import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/smart_policies_remote_datasource.dart';

abstract class SmartPoliciesEvent extends Equatable { @override List<Object?> get props => []; }
class LoadMyPolicies extends SmartPoliciesEvent {}

abstract class SmartPoliciesState extends Equatable { @override List<Object?> get props => []; }
class SmartPoliciesInitial extends SmartPoliciesState {}
class SmartPoliciesLoading extends SmartPoliciesState {}
class SmartPoliciesLoaded extends SmartPoliciesState {
  final List<dynamic> policies;
  SmartPoliciesLoaded(this.policies);
  @override List<Object?> get props => [policies];
}
class SmartPoliciesError extends SmartPoliciesState {
  final String message;
  SmartPoliciesError(this.message);
  @override List<Object?> get props => [message];
}

class SmartPoliciesBloc extends Bloc<SmartPoliciesEvent, SmartPoliciesState> {
  final SmartPoliciesRemoteDataSource _ds;
  SmartPoliciesBloc(this._ds) : super(SmartPoliciesInitial()) {
    on<LoadMyPolicies>((event, emit) async {
      emit(SmartPoliciesLoading());
      try {
        final result = await _ds.getMyApplicablePolicies();
        final list = result is List ? result : (result is Map ? (result['data'] ?? []) : []);
        emit(SmartPoliciesLoaded(List<dynamic>.from(list)));
      } catch (e) { emit(SmartPoliciesError(e.toString())); }
    });
  }
}
