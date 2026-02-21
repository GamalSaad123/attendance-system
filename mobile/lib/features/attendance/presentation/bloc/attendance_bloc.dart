import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../core/services/location_service.dart';
import '../../../../core/services/location_tracking_service.dart';
import '../../../../core/security/attendance_security_helper.dart';
import '../../../../core/utils/error_handler.dart';
import '../../domain/entities/attendance_entity.dart';
import '../../domain/usecases/secure_attendance_usecases.dart';
import '../../domain/usecases/get_attendance_history_usecase.dart';
import '../../domain/usecases/get_today_attendance_usecase.dart';

// ==================== Events ====================

abstract class AttendanceEvent extends Equatable {
  const AttendanceEvent();

  @override
  List<Object?> get props => [];
}

class GetTodayAttendanceEvent extends AttendanceEvent {}

/// حدث تسجيل الحضور الآمن
/// يدعم التحقق من الوجه مع جميع بيانات الأمان
class CheckInSecureEvent extends AttendanceEvent {
  final List<double>? faceEmbedding;
  final String? faceImage;
  final double? faceConfidence;
  final bool faceVerifiedLocally;
  
  const CheckInSecureEvent({
    this.faceEmbedding,
    this.faceImage,
    this.faceConfidence,
    this.faceVerifiedLocally = false,
  });
  
  @override
  List<Object?> get props => [faceEmbedding, faceImage, faceConfidence, faceVerifiedLocally];
}

/// حدث تسجيل الانصراف الآمن
class CheckOutSecureEvent extends AttendanceEvent {
  final List<double>? faceEmbedding;
  final String? faceImage;
  final double? faceConfidence;
  final bool faceVerifiedLocally;
  final String? notes;
  
  const CheckOutSecureEvent({
    this.faceEmbedding,
    this.faceImage,
    this.faceConfidence,
    this.faceVerifiedLocally = false,
    this.notes,
  });
  
  @override
  List<Object?> get props => [faceEmbedding, faceImage, faceConfidence, faceVerifiedLocally, notes];
}

class GetAttendanceHistoryEvent extends AttendanceEvent {
  final DateTime? startDate;
  final DateTime? endDate;
  final String? status;
  final int page;

  const GetAttendanceHistoryEvent({
    this.startDate,
    this.endDate,
    this.status,
    this.page = 1,
  });

  @override
  List<Object?> get props => [startDate, endDate, status, page];
}

class GetMonthlyStatsEvent extends AttendanceEvent {
  final int year;
  final int month;

  const GetMonthlyStatsEvent({required this.year, required this.month});

  @override
  List<Object?> get props => [year, month];
}

// ==================== States ====================

abstract class AttendanceState extends Equatable {
  const AttendanceState();

  @override
  List<Object?> get props => [];
}

class AttendanceInitial extends AttendanceState {}

class AttendanceLoading extends AttendanceState {
  final String? message;
  
  const AttendanceLoading({this.message});
  
  @override
  List<Object?> get props => [message];
}

class AttendanceLoaded extends AttendanceState {
  final AttendanceEntity? todayAttendance;
  final List<AttendanceEntity> history;
  final AttendanceStats? stats;

  const AttendanceLoaded({
    this.todayAttendance,
    this.history = const [],
    this.stats,
  });

  @override
  List<Object?> get props => [todayAttendance, history, stats];

  AttendanceLoaded copyWith({
    AttendanceEntity? todayAttendance,
    List<AttendanceEntity>? history,
    AttendanceStats? stats,
  }) {
    return AttendanceLoaded(
      todayAttendance: todayAttendance ?? this.todayAttendance,
      history: history ?? this.history,
      stats: stats ?? this.stats,
    );
  }
}

class AttendanceCheckInSuccess extends AttendanceState {
  final AttendanceEntity attendance;
  final int lateMinutes;
  final bool isLate;

  const AttendanceCheckInSuccess({
    required this.attendance,
    required this.lateMinutes,
    required this.isLate,
  });

  @override
  List<Object?> get props => [attendance, lateMinutes, isLate];
}

class AttendanceCheckOutSuccess extends AttendanceState {
  final AttendanceEntity attendance;
  final int earlyLeaveMinutes;
  final bool isEarlyLeave;
  final int workingMinutes;

  const AttendanceCheckOutSuccess({
    required this.attendance,
    required this.earlyLeaveMinutes,
    required this.isEarlyLeave,
    required this.workingMinutes,
  });

  @override
  List<Object?> get props => [attendance, earlyLeaveMinutes, isEarlyLeave, workingMinutes];
}

class AttendanceError extends AttendanceState {
  final String message;
  final AttendanceErrorType type;

  const AttendanceError(this.message, {this.type = AttendanceErrorType.general});

  @override
  List<Object?> get props => [message, type];
}

enum AttendanceErrorType {
  general,
  security,
  mockLocation,
  gpsAccuracy,
  network,
}

// ==================== Bloc ====================

/// BLoC الحضور مع الأمان الكامل
/// يجمع بيانات الأمان باستخدام AttendanceSecurityHelper
class AttendanceBloc extends Bloc<AttendanceEvent, AttendanceState> {
  final CheckInSecureUseCase checkInSecureUseCase;
  final CheckOutSecureUseCase checkOutSecureUseCase;
  final GetAttendanceHistoryUseCase getHistoryUseCase;
  final GetTodayAttendanceUseCase getTodayAttendanceUseCase;
  final LocationService locationService;
  final LocationTrackingService? locationTrackingService;
  final AttendanceSecurityHelper securityHelper;

  AttendanceEntity? _todayAttendance;
  List<AttendanceEntity> _history = [];

  AttendanceBloc({
    required this.checkInSecureUseCase,
    required this.checkOutSecureUseCase,
    required this.getHistoryUseCase,
    required this.getTodayAttendanceUseCase,
    required this.locationService,
    this.locationTrackingService,
    AttendanceSecurityHelper? securityHelper,
  }) : securityHelper = securityHelper ?? AttendanceSecurityHelper(),
       super(AttendanceInitial()) {
    on<GetTodayAttendanceEvent>(_onGetTodayAttendance);
    on<CheckInSecureEvent>(
      _onCheckInSecure,
      transformer: droppable(),
    );
    on<CheckOutSecureEvent>(
      _onCheckOutSecure,
      transformer: droppable(),
    );
    on<GetAttendanceHistoryEvent>(_onGetHistory);
    on<GetMonthlyStatsEvent>(_onGetMonthlyStats);
  }

  Future<void> _onGetTodayAttendance(
    GetTodayAttendanceEvent event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(const AttendanceLoading(message: 'جاري تحميل بيانات الحضور...'));

    final result = await getTodayAttendanceUseCase();

    result.fold(
      (failure) => emit(AttendanceError(failure.message)),
      (todayResult) {
        _todayAttendance = todayResult.attendance;
        emit(AttendanceLoaded(
          todayAttendance: _todayAttendance,
          history: _history,
        ));
      },
    );
  }

  /// تسجيل الحضور مع الأمان الكامل
  Future<void> _onCheckInSecure(
    CheckInSecureEvent event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(const AttendanceLoading(message: 'جاري التحقق من الأمان...'));

    try {
      // 🔒 1. فحص أمان الجهاز أولاً
      final (isSecure, blockReason) = await securityHelper.checkDeviceSecurity();
      if (!isSecure) {
        emit(AttendanceError(
          blockReason ?? 'فشل الفحص الأمني. لا يمكن تسجيل الحضور.',
          type: AttendanceErrorType.security,
        ));
        return;
      }

      emit(const AttendanceLoading(message: 'جاري تحديد الموقع...'));

      // 📍 2. الحصول على الموقع الحالي
      final location = await locationService.getCurrentLocation();
      
      // تحويل LocationResult إلى Position
      final position = Position(
        latitude: location.latitude,
        longitude: location.longitude,
        accuracy: location.accuracy ?? 0,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
        timestamp: DateTime.now(),
      );

      // فحص صلاحية الموقع
      if (!securityHelper.validatePosition(position)) {
        if (location.isMockLocation) {
          emit(AttendanceError(
            'تم رصد استخدام موقع وهمي. لا يمكن تسجيل الحضور.',
            type: AttendanceErrorType.mockLocation,
          ));
        } else {
          emit(AttendanceError(
            'دقة GPS ضعيفة. يرجى الانتقال لمكان مفتوح.',
            type: AttendanceErrorType.gpsAccuracy,
          ));
        }
        return;
      }

      emit(const AttendanceLoading(message: 'جاري تسجيل الحضور...'));

      // 🔐 3. بناء payload الأمان الكامل (15 حقل)
      final securityPayload = await securityHelper.buildSecurityPayload(
        position: position,
        faceEmbedding: event.faceEmbedding,
        faceImage: event.faceImage,
        faceConfidence: event.faceConfidence,
        faceVerifiedLocally: event.faceVerifiedLocally,
      );

      // ✅ 4. إرسال الطلب مع جميع البيانات الأمنية
      final result = await checkInSecureUseCase(
        securityPayload: securityPayload,
      );

      result.fold(
        (failure) => emit(AttendanceError(failure.message)),
        (checkInResult) {
          _todayAttendance = checkInResult.attendance;
          
          // 📍 بدء تتبع الموقع بعد تسجيل الحضور
          locationTrackingService?.startTracking();
          
          emit(AttendanceCheckInSuccess(
            attendance: checkInResult.attendance,
            lateMinutes: checkInResult.lateMinutes,
            isLate: checkInResult.isLate,
          ));
          // تحديث الحالة المحملة أيضاً
          emit(AttendanceLoaded(
            todayAttendance: _todayAttendance,
            history: _history,
          ));
        },
      );
    } on LocationException catch (e) {
      emit(AttendanceError(e.message, type: AttendanceErrorType.gpsAccuracy));
    } catch (e) {
      emit(AttendanceError(
        ErrorHandler.handleError(e, defaultMessage: 'فشل تسجيل الحضور'),
        type: AttendanceErrorType.general,
      ));
    }
  }

  /// تسجيل الانصراف مع الأمان الكامل
  Future<void> _onCheckOutSecure(
    CheckOutSecureEvent event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(const AttendanceLoading(message: 'جاري التحقق من الأمان...'));

    try {
      // 🔒 1. فحص أمان الجهاز
      final (isSecure, blockReason) = await securityHelper.checkDeviceSecurity();
      if (!isSecure) {
        emit(AttendanceError(
          blockReason ?? 'فشل الفحص الأمني. لا يمكن تسجيل الانصراف.',
          type: AttendanceErrorType.security,
        ));
        return;
      }

      emit(const AttendanceLoading(message: 'جاري تحديد الموقع...'));

      // 📍 2. الحصول على الموقع
      final location = await locationService.getCurrentLocation();
      
      final position = Position(
        latitude: location.latitude,
        longitude: location.longitude,
        accuracy: location.accuracy ?? 0,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
        timestamp: DateTime.now(),
      );

      if (!securityHelper.validatePosition(position)) {
        if (location.isMockLocation) {
          emit(AttendanceError(
            'تم رصد استخدام موقع وهمي. لا يمكن تسجيل الانصراف.',
            type: AttendanceErrorType.mockLocation,
          ));
        } else {
          emit(AttendanceError(
            'دقة GPS ضعيفة. يرجى الانتقال لمكان مفتوح.',
            type: AttendanceErrorType.gpsAccuracy,
          ));
        }
        return;
      }

      emit(const AttendanceLoading(message: 'جاري تسجيل الانصراف...'));

      // 🔐 3. بناء payload الأمان الكامل
      final securityPayload = await securityHelper.buildSecurityPayload(
        position: position,
        faceEmbedding: event.faceEmbedding,
        faceImage: event.faceImage,
        faceConfidence: event.faceConfidence,
        faceVerifiedLocally: event.faceVerifiedLocally,
      );

      // ✅ 4. إرسال الطلب
      final result = await checkOutSecureUseCase(
        securityPayload: securityPayload,
        notes: event.notes,
      );

      result.fold(
        (failure) => emit(AttendanceError(failure.message)),
        (checkOutResult) {
          _todayAttendance = checkOutResult.attendance;
          
          // 🛑 إيقاف تتبع الموقع عند تسجيل الانصراف
          locationTrackingService?.stopTracking();
          
          emit(AttendanceCheckOutSuccess(
            attendance: checkOutResult.attendance,
            earlyLeaveMinutes: checkOutResult.earlyLeaveMinutes,
            isEarlyLeave: checkOutResult.isEarlyLeave,
            workingMinutes: checkOutResult.workingMinutes,
          ));
          emit(AttendanceLoaded(
            todayAttendance: _todayAttendance,
            history: _history,
          ));
        },
      );
    } on LocationException catch (e) {
      emit(AttendanceError(e.message, type: AttendanceErrorType.gpsAccuracy));
    } catch (e) {
      emit(AttendanceError(
        ErrorHandler.handleError(e, defaultMessage: 'فشل تسجيل الانصراف'),
        type: AttendanceErrorType.general,
      ));
    }
  }

  Future<void> _onGetHistory(
    GetAttendanceHistoryEvent event,
    Emitter<AttendanceState> emit,
  ) async {
    emit(const AttendanceLoading(message: 'جاري تحميل السجل...'));

    final result = await getHistoryUseCase(
      startDate: event.startDate,
      endDate: event.endDate,
      status: event.status,
      page: event.page,
    );

    result.fold(
      (failure) => emit(AttendanceError(failure.message)),
      (historyResult) {
        _history = historyResult.data;
        emit(AttendanceLoaded(
          todayAttendance: _todayAttendance,
          history: _history,
        ));
      },
    );
  }

  Future<void> _onGetMonthlyStats(
    GetMonthlyStatsEvent event,
    Emitter<AttendanceState> emit,
  ) async {
    // تحميل السجل للشهر أولاً
    final startDate = DateTime(event.year, event.month, 1);
    final endDate = DateTime(event.year, event.month + 1, 0);
    
    final result = await getHistoryUseCase(
      startDate: startDate,
      endDate: endDate,
    );

    result.fold(
      (failure) {
        emit(AttendanceLoaded(
          todayAttendance: _todayAttendance,
          history: _history,
          stats: const AttendanceStats(),
        ));
      },
      (historyResult) {
        // حساب الإحصائيات
        int presentDays = 0;
        int lateDays = 0;
        int absentDays = 0;
        int onLeaveDays = 0;
        int totalWorkingMinutes = 0;
        int totalLateMinutes = 0;

        for (final attendance in historyResult.data) {
          switch (attendance.status) {
            case 'PRESENT':
              presentDays++;
              break;
            case 'LATE':
              lateDays++;
              presentDays++;
              totalLateMinutes += attendance.lateMinutes;
              break;
            case 'ABSENT':
              absentDays++;
              break;
            case 'ON_LEAVE':
              onLeaveDays++;
              break;
          }
          totalWorkingMinutes += attendance.workingMinutes;
        }

        final stats = AttendanceStats(
          totalDays: historyResult.data.length,
          presentDays: presentDays,
          lateDays: lateDays,
          absentDays: absentDays,
          onLeaveDays: onLeaveDays,
          totalWorkingMinutes: totalWorkingMinutes,
          totalLateMinutes: totalLateMinutes,
        );

        emit(AttendanceLoaded(
          todayAttendance: _todayAttendance,
          history: _history,
          stats: stats,
        ));
      },
    );
  }
}
