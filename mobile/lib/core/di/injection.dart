import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../network/api_client.dart';
import '../network/auth_interceptor.dart';
import '../services/location_service.dart';
import '../services/location_tracking_service.dart';
import '../services/notification_service.dart';
import '../services/storage_service.dart';

import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/login_usecase.dart';
import '../../features/auth/domain/usecases/logout_usecase.dart';
import '../../features/auth/domain/usecases/refresh_token_usecase.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';

import '../../features/attendance/data/datasources/attendance_remote_datasource.dart';
import '../../features/attendance/data/repositories/attendance_repository_impl.dart';
import '../../features/attendance/domain/repositories/attendance_repository.dart';
import '../../features/attendance/domain/usecases/check_in_usecase.dart';
import '../../features/attendance/domain/usecases/check_out_usecase.dart';
import '../../features/attendance/domain/usecases/get_attendance_history_usecase.dart';
import '../../features/attendance/domain/usecases/get_today_attendance_usecase.dart';
import '../../features/attendance/domain/usecases/secure_attendance_usecases.dart';
import '../../features/attendance/presentation/bloc/attendance_bloc.dart';

import '../../features/leaves/data/datasources/leaves_remote_datasource.dart';
import '../../features/leaves/data/repositories/leaves_repository_impl.dart';
import '../../features/leaves/domain/repositories/leaves_repository.dart';
import '../../features/leaves/presentation/bloc/leaves_bloc.dart';

import '../../features/letters/data/datasources/letters_remote_datasource.dart';
import '../../features/letters/data/repositories/letters_repository_impl.dart';
import '../../features/letters/domain/repositories/letters_repository.dart';
import '../../features/letters/presentation/bloc/letters_bloc.dart';

import '../../features/raises/data/datasources/raises_remote_datasource.dart';
import '../../features/raises/data/repositories/raises_repository_impl.dart';
import '../../features/raises/domain/repositories/raises_repository.dart';
import '../../features/raises/presentation/bloc/raises_bloc.dart';

import '../../features/notifications/data/datasources/notifications_remote_datasource.dart';
import '../../features/notifications/data/repositories/notifications_repository_impl.dart';
import '../../features/notifications/domain/repositories/notifications_repository.dart';
import '../../features/notifications/presentation/bloc/notifications_bloc.dart';

import '../../features/settings/presentation/bloc/settings_bloc.dart';
import '../../features/profile/presentation/bloc/profile_bloc.dart';

import '../../features/tasks/data/datasources/tasks_remote_datasource.dart';
import '../../features/tasks/data/repositories/tasks_repository_impl.dart';
import '../../features/tasks/domain/repositories/tasks_repository.dart';
import '../../features/tasks/presentation/bloc/tasks_bloc.dart';

import '../../features/bank_accounts/data/datasources/bank_accounts_remote_datasource.dart';
import '../../features/bank_accounts/data/repositories/bank_accounts_repository_impl.dart';
import '../../features/bank_accounts/domain/repositories/bank_accounts_repository.dart';
import '../../features/bank_accounts/presentation/bloc/bank_accounts_bloc.dart';

import '../../features/debts/data/datasources/debts_remote_datasource.dart';
import '../../features/debts/data/repositories/debts_repository_impl.dart';
import '../../features/debts/domain/repositories/debts_repository.dart';
import '../../features/debts/presentation/bloc/debts_bloc.dart';

import '../../features/contracts/data/datasources/contracts_remote_datasource.dart';
import '../../features/contracts/data/repositories/contracts_repository_impl.dart';
import '../../features/contracts/domain/repositories/contracts_repository.dart';
import '../../features/contracts/presentation/bloc/contracts_bloc.dart';

import '../../features/eos/data/datasources/eos_remote_datasource.dart';
import '../../features/eos/data/repositories/eos_repository_impl.dart';
import '../../features/eos/domain/repositories/eos_repository.dart';
import '../../features/eos/presentation/bloc/eos_bloc.dart';

import '../../features/attendance_excuses/data/datasources/excuses_remote_datasource.dart';
import '../../features/attendance_excuses/presentation/bloc/excuses_bloc.dart';

import '../../features/holidays/data/datasources/holidays_remote_datasource.dart';
import '../../features/holidays/presentation/bloc/holidays_bloc.dart';

import '../../features/loan_payments/data/datasources/loan_payments_remote_datasource.dart';
import '../../features/loan_payments/presentation/bloc/loan_payments_bloc.dart';

import '../../features/retro_pay/data/datasources/retro_pay_remote_datasource.dart';
import '../../features/retro_pay/presentation/bloc/retro_pay_bloc.dart';

import '../../features/expense_claims/data/datasources/expense_claims_remote_datasource.dart';
import '../../features/expense_claims/presentation/bloc/expense_claims_bloc.dart';

import '../../features/timesheets/data/datasources/timesheets_remote_datasource.dart';
import '../../features/timesheets/presentation/bloc/timesheets_bloc.dart';

import '../../features/kpi/data/datasources/kpi_remote_datasource.dart';
import '../../features/kpi/presentation/bloc/kpi_bloc.dart';

import '../../features/ai_chat/data/datasources/ai_chat_remote_datasource.dart';
import '../../features/ai_chat/presentation/bloc/ai_chat_bloc.dart';
import '../../features/location_tracking/data/datasources/location_tracking_remote_datasource.dart';
import '../../features/location_tracking/presentation/bloc/location_tracking_bloc.dart';
import '../../features/sales_commission/data/datasources/sales_commission_remote_datasource.dart';
import '../../features/sales_commission/presentation/bloc/sales_commission_bloc.dart';
import '../../features/workflows/data/datasources/workflows_remote_datasource.dart';
import '../../features/workflows/presentation/bloc/workflows_bloc.dart';

import '../../features/audit_logs/data/datasources/audit_logs_remote_datasource.dart';
import '../../features/audit_logs/presentation/bloc/audit_logs_bloc.dart';
import '../../features/custody_audit/data/datasources/custody_audit_remote_datasource.dart';
import '../../features/custody_audit/presentation/bloc/custody_audit_bloc.dart';
import '../../features/reports/data/datasources/reports_remote_datasource.dart';
import '../../features/reports/presentation/bloc/reports_bloc.dart';
import '../../features/ai_predictive/data/datasources/ai_predictive_remote_datasource.dart';
import '../../features/ai_predictive/presentation/bloc/ai_predictive_bloc.dart';
import '../../features/smart_policies/data/datasources/smart_policies_remote_datasource.dart';
import '../../features/smart_policies/presentation/bloc/smart_policies_bloc.dart';

final getIt = GetIt.instance;

Future<void> configureDependencies() async {
  debugPrint('🔧 Starting dependency injection...');
  
  // External dependencies
  SharedPreferences? sharedPreferences;
  try {
    sharedPreferences = await SharedPreferences.getInstance();
    getIt.registerSingleton<SharedPreferences>(sharedPreferences);
    debugPrint('✅ SharedPreferences registered');
  } catch (e) {
    debugPrint('❌ Error initializing SharedPreferences: $e');
    rethrow;
  }
  
  try {
    const secureStorage = FlutterSecureStorage(
      aOptions: AndroidOptions(encryptedSharedPreferences: true),
      iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
    );
    getIt.registerSingleton<FlutterSecureStorage>(secureStorage);
    debugPrint('✅ FlutterSecureStorage registered');
  } catch (e) {
    debugPrint('❌ Error initializing FlutterSecureStorage: $e');
    rethrow;
  }
  
  // Services
  try {
    getIt.registerLazySingleton<StorageService>(
      () => StorageService(getIt<SharedPreferences>(), getIt<FlutterSecureStorage>()),
    );
    debugPrint('✅ StorageService registered');
  } catch (e) {
    debugPrint('❌ Error registering StorageService: $e');
  }
  
  getIt.registerLazySingleton<LocationService>(
    () => LocationService(),
  );
  
  getIt.registerLazySingleton<NotificationService>(
    () => NotificationService(),
    dispose: (s) => s.dispose(),
  );
  
  // تسجيل خدمة تتبع الموقع (يتم التسجيل بعد ApiClient)
  debugPrint('✅ Services registered');
  
  // Network - استخدام الإعدادات من AppConfig
  debugPrint('🔧 Setting up Network...');
  try {
    final dio = Dio(BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(milliseconds: AppConfig.connectionTimeout),
      receiveTimeout: const Duration(milliseconds: AppConfig.receiveTimeout),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));
    
    // 🔐 SSL Pinning (Forensic Grade) - MitM Protection
    // Substitute actual SHA-256 fingerprints of your server's certificates.
    /*
    if (!kIsWeb) {
      dio.httpClientAdapter = IOHttpClientAdapter(
        createHttpClient: () {
          final client = HttpClient();
          client.badCertificateCallback = (cert, host, port) {
            if (host == 'omooma-api.com') {
               // FORENSIC GRADE: Validate SHA-256 fingerprint
               // final serverFingerprint = sha256.convert(cert.der).toString();
               // return serverFingerprint == 'EXPECTED_SHA256_HASH';
               return false; 
            }
            return false;
          };
          return client;
        },
      );
    }
    */
    
    // Add AuthInterceptor - make sure StorageService is registered first
    try {
      dio.interceptors.add(AuthInterceptor(getIt<StorageService>()));
      debugPrint('✅ AuthInterceptor added');
    } catch (e) {
      debugPrint('⚠️ Warning: Could not add AuthInterceptor: $e');
      // Continue without auth interceptor - app should still work
    }
    
    dio.interceptors.add(LogInterceptor(
      requestBody: true,
      responseBody: true,
      logPrint: (obj) => debugPrint('🌐 API: $obj'),
    ));
    
    getIt.registerSingleton<Dio>(dio, dispose: (s) => s.close());
    debugPrint('✅ Dio registered');
  } catch (e) {
    debugPrint('❌ Error setting up Network: $e');
    rethrow;
  }
  
  getIt.registerLazySingleton<ApiClient>(
    () => ApiClient(getIt()),
  );
  
  // تسجيل خدمة تتبع الموقع (بعد ApiClient)
  getIt.registerLazySingleton<LocationTrackingService>(
    () => LocationTrackingService(getIt<ApiClient>(), getIt<LocationService>()),
    dispose: (s) => s.dispose(),
  );
  debugPrint('✅ LocationTrackingService registered');
  
  // Data sources
  getIt.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(getIt()),
  );
  
  getIt.registerLazySingleton<AttendanceRemoteDataSource>(
    () => AttendanceRemoteDataSourceImpl(getIt()),
  );
  
  getIt.registerLazySingleton<LeavesRemoteDataSource>(
    () => LeavesRemoteDataSourceImpl(getIt()),
  );
  
  getIt.registerLazySingleton<LettersRemoteDataSource>(
    () => LettersRemoteDataSourceImpl(getIt()),
  );
  
  getIt.registerLazySingleton<NotificationsRemoteDataSource>(
    () => NotificationsRemoteDataSourceImpl(getIt()),
  );
  
  getIt.registerLazySingleton<RaisesRemoteDatasource>(
    () => RaisesRemoteDatasourceImpl(apiClient: getIt()),
  );
  
  // Repositories
  getIt.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(getIt(), getIt()),
  );
  
  getIt.registerLazySingleton<AttendanceRepository>(
    () => AttendanceRepositoryImpl(getIt()),
  );
  
  getIt.registerLazySingleton<LeavesRepository>(
    () => LeavesRepositoryImpl(getIt()),
  );
  
  getIt.registerLazySingleton<LettersRepository>(
    () => LettersRepositoryImpl(getIt()),
  );
  
  getIt.registerLazySingleton<NotificationsRepository>(
    () => NotificationsRepositoryImpl(getIt()),
  );
  
  getIt.registerLazySingleton<RaisesRepository>(
    () => RaisesRepositoryImpl(remoteDatasource: getIt()),
  );
  
  // Use cases
  debugPrint('🔧 Registering Use Cases...');
  try {
    getIt.registerLazySingleton<LoginUseCase>(
      () => LoginUseCase(getIt<AuthRepository>()),
    );
    debugPrint('✅ LoginUseCase registered');
  } catch (e) {
    debugPrint('❌ Error registering LoginUseCase: $e');
    rethrow;
  }
  
  try {
    getIt.registerLazySingleton<LogoutUseCase>(
      () => LogoutUseCase(getIt<AuthRepository>()),
    );
    debugPrint('✅ LogoutUseCase registered');
  } catch (e) {
    debugPrint('❌ Error registering LogoutUseCase: $e');
    rethrow;
  }
  
  try {
    getIt.registerLazySingleton<RefreshTokenUseCase>(
      () => RefreshTokenUseCase(getIt<AuthRepository>()),
    );
    debugPrint('✅ RefreshTokenUseCase registered');
  } catch (e) {
    debugPrint('❌ Error registering RefreshTokenUseCase: $e');
    rethrow;
  }
  
  getIt.registerLazySingleton<CheckInUseCase>(
    () => CheckInUseCase(getIt<AttendanceRepository>()),
  );
  
  getIt.registerLazySingleton<CheckOutUseCase>(
    () => CheckOutUseCase(getIt<AttendanceRepository>()),
  );
  
  // 🔐 Secure Use Cases (Enterprise Security)
  getIt.registerLazySingleton<CheckInSecureUseCase>(
    () => CheckInSecureUseCase(getIt<AttendanceRepository>()),
  );
  
  getIt.registerLazySingleton<CheckOutSecureUseCase>(
    () => CheckOutSecureUseCase(getIt<AttendanceRepository>()),
  );
  
  getIt.registerLazySingleton<GetAttendanceHistoryUseCase>(
    () => GetAttendanceHistoryUseCase(getIt<AttendanceRepository>()),
  );
  
  getIt.registerLazySingleton<GetTodayAttendanceUseCase>(
    () => GetTodayAttendanceUseCase(getIt<AttendanceRepository>()),
  );
  
  debugPrint('✅ All Use Cases registered (including Secure Use Cases)');
  
  // Blocs
  debugPrint('🔧 Registering Blocs...');
  
  try {
    getIt.registerFactory<AuthBloc>(
      () {
        debugPrint('🔧 Creating AuthBloc instance...');
        return AuthBloc(
          loginUseCase: getIt<LoginUseCase>(),
          logoutUseCase: getIt<LogoutUseCase>(),
          refreshTokenUseCase: getIt<RefreshTokenUseCase>(),
          storageService: getIt<StorageService>(),
          notificationService: getIt<NotificationService>(),
          authRepository: getIt<AuthRepository>(),
        );
      },
    );
    debugPrint('✅ AuthBloc registered');
  } catch (e) {
    debugPrint('❌ Error registering AuthBloc: $e');
    rethrow;
  }
  
  // 🔐 AttendanceBloc with Enterprise Security
  getIt.registerFactory<AttendanceBloc>(
    () => AttendanceBloc(
      checkInSecureUseCase: getIt<CheckInSecureUseCase>(),
      checkOutSecureUseCase: getIt<CheckOutSecureUseCase>(),
      getHistoryUseCase: getIt<GetAttendanceHistoryUseCase>(),
      getTodayAttendanceUseCase: getIt<GetTodayAttendanceUseCase>(),
      locationService: getIt<LocationService>(),
      locationTrackingService: getIt<LocationTrackingService>(),
    ),
  );
  
  getIt.registerFactory<LeavesBloc>(
    () => LeavesBloc(getIt<LeavesRepository>()),
  );
  
  getIt.registerFactory<LettersBloc>(
    () => LettersBloc(getIt<LettersRepository>()),
  );
  
  getIt.registerFactory<RaisesBloc>(
    () => RaisesBloc(repository: getIt<RaisesRepository>()),
  );
  
  getIt.registerFactory<NotificationsBloc>(
    () => NotificationsBloc(getIt<NotificationsRepository>()),
  );
  
  getIt.registerFactory<SettingsBloc>(
    () => SettingsBloc(getIt<StorageService>()),
  );

  getIt.registerFactory<ProfileBloc>(
    () => ProfileBloc(
      storageService: getIt<StorageService>(),
      apiClient: getIt<ApiClient>(),
    ),
  );

  // Tasks feature
  getIt.registerLazySingleton<TasksRemoteDataSource>(
    () => TasksRemoteDataSource(getIt<ApiClient>()),
  );
  
  getIt.registerLazySingleton<TasksRepository>(
    () => TasksRepositoryImpl(getIt<TasksRemoteDataSource>()),
  );
  
  getIt.registerFactory<TasksBloc>(
    () => TasksBloc(getIt<TasksRepository>()),
  );

  // Bank Accounts feature
  getIt.registerLazySingleton<BankAccountsRemoteDataSource>(
    () => BankAccountsRemoteDataSource(getIt<ApiClient>()),
  );
  
  getIt.registerLazySingleton<BankAccountsRepository>(
    () => BankAccountsRepositoryImpl(getIt<BankAccountsRemoteDataSource>()),
  );
  
  getIt.registerFactory<BankAccountsBloc>(
    () => BankAccountsBloc(getIt<BankAccountsRepository>()),
  );

  // Debts feature
  getIt.registerLazySingleton<DebtsRemoteDataSource>(
    () => DebtsRemoteDataSource(getIt<ApiClient>()),
  );
  
  getIt.registerLazySingleton<DebtsRepository>(
    () => DebtsRepositoryImpl(getIt<DebtsRemoteDataSource>()),
  );
  
  getIt.registerFactory<DebtsBloc>(
    () => DebtsBloc(getIt<DebtsRepository>()),
  );

  // Contracts feature
  getIt.registerLazySingleton<ContractsRemoteDataSource>(
    () => ContractsRemoteDataSource(getIt<ApiClient>()),
  );
  
  getIt.registerLazySingleton<ContractsRepository>(
    () => ContractsRepositoryImpl(getIt<ContractsRemoteDataSource>()),
  );
  
  getIt.registerFactory<ContractsBloc>(
    () => ContractsBloc(getIt<ContractsRepository>()),
  );

  // EOS - End of Service feature
  getIt.registerLazySingleton<EosRemoteDataSource>(
    () => EosRemoteDataSource(getIt<ApiClient>()),
  );
  
  getIt.registerLazySingleton<EosRepository>(
    () => EosRepositoryImpl(getIt<EosRemoteDataSource>()),
  );
  
  getIt.registerFactory<EosBloc>(
    () => EosBloc(getIt<EosRepository>()),
  );

  debugPrint('✅ All Blocs registered');

  // ===== Phase 1 Features =====

  // Attendance Excuses
  getIt.registerLazySingleton<ExcusesRemoteDataSource>(
    () => ExcusesRemoteDataSourceImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory<ExcusesBloc>(
    () => ExcusesBloc(getIt<ExcusesRemoteDataSource>()),
  );

  // Holidays
  getIt.registerLazySingleton<HolidaysRemoteDataSource>(
    () => HolidaysRemoteDataSourceImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory<HolidaysBloc>(
    () => HolidaysBloc(getIt<HolidaysRemoteDataSource>()),
  );

  // Loan Payments
  getIt.registerLazySingleton<LoanPaymentsRemoteDataSource>(
    () => LoanPaymentsRemoteDataSourceImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory<LoanPaymentsBloc>(
    () => LoanPaymentsBloc(getIt<LoanPaymentsRemoteDataSource>()),
  );

  // Retro Pay
  getIt.registerLazySingleton<RetroPayRemoteDataSource>(
    () => RetroPayRemoteDataSourceImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory<RetroPayBloc>(
    () => RetroPayBloc(getIt<RetroPayRemoteDataSource>()),
  );

  debugPrint('✅ Phase 1 features registered');

  // ===== Phase 2 Features =====

  // Expense Claims
  getIt.registerLazySingleton<ExpenseClaimsRemoteDataSource>(
    () => ExpenseClaimsRemoteDataSourceImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory<ExpenseClaimsBloc>(
    () => ExpenseClaimsBloc(getIt<ExpenseClaimsRemoteDataSource>()),
  );

  // Timesheets
  getIt.registerLazySingleton<TimesheetsRemoteDataSource>(
    () => TimesheetsRemoteDataSourceImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory<TimesheetsBloc>(
    () => TimesheetsBloc(getIt<TimesheetsRemoteDataSource>()),
  );

  // KPI
  getIt.registerLazySingleton<KpiRemoteDataSource>(
    () => KpiRemoteDataSourceImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory<KpiBloc>(
    () => KpiBloc(getIt<KpiRemoteDataSource>()),
  );

  debugPrint('✅ Phase 2 features registered');

  // ===== Phase 3 Features =====

  // AI Chat
  getIt.registerLazySingleton<AiChatRemoteDataSource>(
    () => AiChatRemoteDataSourceImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory<AiChatBloc>(
    () => AiChatBloc(getIt<AiChatRemoteDataSource>()),
  );

  // Location Tracking
  getIt.registerLazySingleton<LocationTrackingRemoteDataSource>(
    () => LocationTrackingRemoteDataSourceImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory<LocationTrackingBloc>(
    () => LocationTrackingBloc(getIt<LocationTrackingRemoteDataSource>()),
  );

  // Sales Commission
  getIt.registerLazySingleton<SalesCommissionRemoteDataSource>(
    () => SalesCommissionRemoteDataSourceImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory<SalesCommissionBloc>(
    () => SalesCommissionBloc(getIt<SalesCommissionRemoteDataSource>()),
  );

  // Workflows
  getIt.registerLazySingleton<WorkflowsRemoteDataSource>(
    () => WorkflowsRemoteDataSourceImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory<WorkflowsBloc>(
    () => WorkflowsBloc(getIt<WorkflowsRemoteDataSource>()),
  );

  debugPrint('✅ Phase 3 features registered');

  // ===== Phase 4 Features =====

  // Audit Logs
  getIt.registerLazySingleton<AuditLogsRemoteDataSource>(
    () => AuditLogsRemoteDataSourceImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory<AuditLogsBloc>(
    () => AuditLogsBloc(getIt<AuditLogsRemoteDataSource>()),
  );

  // Custody Audit
  getIt.registerLazySingleton<CustodyAuditRemoteDataSource>(
    () => CustodyAuditRemoteDataSourceImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory<CustodyAuditBloc>(
    () => CustodyAuditBloc(getIt<CustodyAuditRemoteDataSource>()),
  );

  // Reports
  getIt.registerLazySingleton<ReportsRemoteDataSource>(
    () => ReportsRemoteDataSourceImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory<ReportsBloc>(
    () => ReportsBloc(getIt<ReportsRemoteDataSource>()),
  );

  // AI Predictive
  getIt.registerLazySingleton<AiPredictiveRemoteDataSource>(
    () => AiPredictiveRemoteDataSourceImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory<AiPredictiveBloc>(
    () => AiPredictiveBloc(getIt<AiPredictiveRemoteDataSource>()),
  );

  // Smart Policies
  getIt.registerLazySingleton<SmartPoliciesRemoteDataSource>(
    () => SmartPoliciesRemoteDataSourceImpl(getIt<ApiClient>()),
  );
  getIt.registerFactory<SmartPoliciesBloc>(
    () => SmartPoliciesBloc(getIt<SmartPoliciesRemoteDataSource>()),
  );

  debugPrint('✅ All features registered! 🚀');
}
