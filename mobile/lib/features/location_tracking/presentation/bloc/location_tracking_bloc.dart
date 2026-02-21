import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../data/datasources/location_tracking_remote_datasource.dart';

abstract class LocationTrackingEvent extends Equatable { @override List<Object?> get props => []; }
class LoadMyLocation extends LocationTrackingEvent {}
class LoadExitEvents extends LocationTrackingEvent {}

abstract class LocationTrackingState extends Equatable { @override List<Object?> get props => []; }
class LocationTrackingInitial extends LocationTrackingState {}
class LocationTrackingLoading extends LocationTrackingState {}
class LocationLoaded extends LocationTrackingState {
  final Map<String, dynamic>? location;
  final List<dynamic> exitEvents;
  LocationLoaded({this.location, this.exitEvents = const []});
  @override List<Object?> get props => [location, exitEvents];
}
class LocationTrackingError extends LocationTrackingState {
  final String message;
  LocationTrackingError(this.message);
  @override List<Object?> get props => [message];
}

class LocationTrackingBloc extends Bloc<LocationTrackingEvent, LocationTrackingState> {
  final LocationTrackingRemoteDataSource _ds;
  LocationTrackingBloc(this._ds) : super(LocationTrackingInitial()) {
    on<LoadMyLocation>((event, emit) async {
      emit(LocationTrackingLoading());
      try {
        final loc = await _ds.getMyLocation();
        final exits = await _ds.getMyExitEvents();
        final exitList = exits is List ? exits : (exits is Map ? (exits['data'] ?? []) : []);
        emit(LocationLoaded(location: loc is Map ? Map<String, dynamic>.from(loc) : null, exitEvents: List<dynamic>.from(exitList)));
      } catch (e) { emit(LocationTrackingError(e.toString())); }
    });
    on<LoadExitEvents>((event, emit) async {
      emit(LocationTrackingLoading());
      try {
        final exits = await _ds.getMyExitEvents();
        final exitList = exits is List ? exits : (exits is Map ? (exits['data'] ?? []) : []);
        emit(LocationLoaded(exitEvents: List<dynamic>.from(exitList)));
      } catch (e) { emit(LocationTrackingError(e.toString())); }
    });
  }
}
