import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/retro_pay_remote_datasource.dart';

// Events
abstract class RetroPayEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadMyRetroPay extends RetroPayEvent {}

// States
abstract class RetroPayState extends Equatable {
  @override
  List<Object?> get props => [];
}

class RetroPayInitial extends RetroPayState {}
class RetroPayLoading extends RetroPayState {}

class RetroPayLoaded extends RetroPayState {
  final List<dynamic> items;
  RetroPayLoaded(this.items);
  @override
  List<Object?> get props => [items];
}

class RetroPayError extends RetroPayState {
  final String message;
  RetroPayError(this.message);
  @override
  List<Object?> get props => [message];
}

// BLoC
class RetroPayBloc extends Bloc<RetroPayEvent, RetroPayState> {
  final RetroPayRemoteDataSource _dataSource;

  RetroPayBloc(this._dataSource) : super(RetroPayInitial()) {
    on<LoadMyRetroPay>(_onLoadMyRetroPay);
  }

  Future<void> _onLoadMyRetroPay(LoadMyRetroPay event, Emitter<RetroPayState> emit) async {
    emit(RetroPayLoading());
    try {
      final result = await _dataSource.getMyRetroPay();
      final list = result is List ? result : (result is Map ? (result['data'] ?? []) : []);
      emit(RetroPayLoaded(List<dynamic>.from(list)));
    } catch (e) {
      emit(RetroPayError(e.toString()));
    }
  }
}
