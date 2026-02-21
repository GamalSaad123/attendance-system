import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/holidays_remote_datasource.dart';

// Events
abstract class HolidaysEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadHolidays extends HolidaysEvent {
  final int? year;
  LoadHolidays({this.year});
  @override
  List<Object?> get props => [year];
}

// States
abstract class HolidaysState extends Equatable {
  @override
  List<Object?> get props => [];
}

class HolidaysInitial extends HolidaysState {}
class HolidaysLoading extends HolidaysState {}

class HolidaysLoaded extends HolidaysState {
  final List<dynamic> holidays;
  HolidaysLoaded(this.holidays);
  @override
  List<Object?> get props => [holidays];
}

class HolidaysError extends HolidaysState {
  final String message;
  HolidaysError(this.message);
  @override
  List<Object?> get props => [message];
}

// BLoC
class HolidaysBloc extends Bloc<HolidaysEvent, HolidaysState> {
  final HolidaysRemoteDataSource _dataSource;

  HolidaysBloc(this._dataSource) : super(HolidaysInitial()) {
    on<LoadHolidays>(_onLoadHolidays);
  }

  Future<void> _onLoadHolidays(LoadHolidays event, Emitter<HolidaysState> emit) async {
    emit(HolidaysLoading());
    try {
      final result = await _dataSource.getHolidays(year: event.year);
      final list = result is List ? result : (result is Map ? (result['data'] ?? []) : []);
      emit(HolidaysLoaded(List<dynamic>.from(list)));
    } catch (e) {
      emit(HolidaysError(e.toString()));
    }
  }
}
