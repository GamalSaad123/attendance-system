import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/ai_predictive_remote_datasource.dart';

abstract class AiPredictiveEvent extends Equatable { @override List<Object?> get props => []; }
class LoadPredictions extends AiPredictiveEvent {}

abstract class AiPredictiveState extends Equatable { @override List<Object?> get props => []; }
class AiPredictiveInitial extends AiPredictiveState {}
class AiPredictiveLoading extends AiPredictiveState {}
class PredictionsLoaded extends AiPredictiveState {
  final List<dynamic> predictions;
  final Map<String, dynamic>? analysis;
  PredictionsLoaded({this.predictions = const [], this.analysis});
  @override List<Object?> get props => [predictions, analysis];
}
class AiPredictiveError extends AiPredictiveState {
  final String message;
  AiPredictiveError(this.message);
  @override List<Object?> get props => [message];
}

class AiPredictiveBloc extends Bloc<AiPredictiveEvent, AiPredictiveState> {
  final AiPredictiveRemoteDataSource _ds;
  AiPredictiveBloc(this._ds) : super(AiPredictiveInitial()) {
    on<LoadPredictions>((event, emit) async {
      emit(AiPredictiveLoading());
      try {
        final predictions = await _ds.getMyPredictions();
        final pList = predictions is List ? predictions : (predictions is Map ? (predictions['data'] ?? []) : []);
        Map<String, dynamic>? analysis;
        try { final a = await _ds.getPerformanceAnalysis(); analysis = a is Map ? Map<String, dynamic>.from(a) : null; } catch (_) {}
        emit(PredictionsLoaded(predictions: List<dynamic>.from(pList), analysis: analysis));
      } catch (e) { emit(AiPredictiveError(e.toString())); }
    });
  }
}
