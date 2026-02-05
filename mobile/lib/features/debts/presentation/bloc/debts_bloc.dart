import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../domain/entities/debt_entity.dart';
import '../../domain/repositories/debts_repository.dart';

// Events
abstract class DebtsEvent extends Equatable {
  const DebtsEvent();

  @override
  List<Object?> get props => [];
}

class LoadDebts extends DebtsEvent {
  final String? status;
  const LoadDebts({this.status});

  @override
  List<Object?> get props => [status];
}

class RefreshDebts extends DebtsEvent {
  const RefreshDebts();
}

// States
abstract class DebtsState extends Equatable {
  const DebtsState();

  @override
  List<Object?> get props => [];
}

class DebtsInitial extends DebtsState {
  const DebtsInitial();
}

class DebtsLoading extends DebtsState {
  const DebtsLoading();
}

class DebtsLoaded extends DebtsState {
  final List<DebtEntity> debts;
  final TotalDebts totalDebts;

  const DebtsLoaded({required this.debts, required this.totalDebts});

  @override
  List<Object?> get props => [debts, totalDebts];
}

class DebtsError extends DebtsState {
  final String message;

  const DebtsError(this.message);

  @override
  List<Object?> get props => [message];
}

// Bloc
class DebtsBloc extends Bloc<DebtsEvent, DebtsState> {
  final DebtsRepository _repository;

  DebtsBloc(this._repository) : super(const DebtsInitial()) {
    on<LoadDebts>(_onLoadDebts);
    on<RefreshDebts>(_onRefreshDebts);
  }

  Future<void> _onLoadDebts(
    LoadDebts event,
    Emitter<DebtsState> emit,
  ) async {
    emit(const DebtsLoading());
    try {
      final results = await Future.wait([
        _repository.getMyDebts(status: event.status),
        _repository.getMyTotalDebts(),
      ]);
      
      emit(DebtsLoaded(
        debts: results[0] as List<DebtEntity>,
        totalDebts: results[1] as TotalDebts,
      ));
    } catch (e) {
      emit(DebtsError('فشل في تحميل الديون: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }

  Future<void> _onRefreshDebts(
    RefreshDebts event,
    Emitter<DebtsState> emit,
  ) async {
    try {
      final results = await Future.wait([
        _repository.getMyDebts(),
        _repository.getMyTotalDebts(),
      ]);
      
      emit(DebtsLoaded(
        debts: results[0] as List<DebtEntity>,
        totalDebts: results[1] as TotalDebts,
      ));
    } catch (e) {
      emit(DebtsError('فشل في تحميل الديون: ${e.toString().replaceAll('Exception: ', '')}'));
    }
  }
}
