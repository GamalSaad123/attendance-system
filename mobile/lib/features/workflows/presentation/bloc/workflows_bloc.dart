import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/workflows_remote_datasource.dart';

abstract class WorkflowsEvent extends Equatable { @override List<Object?> get props => []; }
class LoadMyWorkflowTasks extends WorkflowsEvent {}
class CompleteWorkflowStep extends WorkflowsEvent {
  final String instanceId, stepId;
  final Map<String, dynamic> data;
  CompleteWorkflowStep(this.instanceId, this.stepId, this.data);
  @override List<Object?> get props => [instanceId, stepId, data];
}

abstract class WorkflowsState extends Equatable { @override List<Object?> get props => []; }
class WorkflowsInitial extends WorkflowsState {}
class WorkflowsLoading extends WorkflowsState {}
class WorkflowTasksLoaded extends WorkflowsState {
  final List<dynamic> tasks;
  WorkflowTasksLoaded(this.tasks);
  @override List<Object?> get props => [tasks];
}
class WorkflowStepCompleted extends WorkflowsState {}
class WorkflowsError extends WorkflowsState {
  final String message;
  WorkflowsError(this.message);
  @override List<Object?> get props => [message];
}

class WorkflowsBloc extends Bloc<WorkflowsEvent, WorkflowsState> {
  final WorkflowsRemoteDataSource _ds;
  WorkflowsBloc(this._ds) : super(WorkflowsInitial()) {
    on<LoadMyWorkflowTasks>((event, emit) async {
      emit(WorkflowsLoading());
      try {
        final result = await _ds.getMyTasks(null);
        final list = result is List ? result : (result is Map ? (result['data'] ?? []) : []);
        emit(WorkflowTasksLoaded(List<dynamic>.from(list)));
      } catch (e) { emit(WorkflowsError(e.toString())); }
    });
    on<CompleteWorkflowStep>((event, emit) async {
      emit(WorkflowsLoading());
      try { await _ds.completeStep(event.instanceId, event.stepId, event.data); emit(WorkflowStepCompleted()); }
      catch (e) { emit(WorkflowsError(e.toString())); }
    });
  }
}
