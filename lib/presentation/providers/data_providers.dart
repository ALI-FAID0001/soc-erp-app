import "package:flutter_riverpod/flutter_riverpod.dart";
import "../../core/database/app_database.dart";
import "../../core/security/biometric_service.dart";
import "../../data/datasources/remote/api_service.dart";
import "../../core/constants/app_config.dart";
import "../../data/datasources/remote/local_api_service.dart";
import "../../data/datasources/remote/server_api_service.dart";
import "../../data/repositories/salary_repository.dart";
import "../../data/repositories/calendar_notification_repositories.dart";
import "../../domain/usecases/sync_payroll_usecase.dart";
import "../../domain/usecases/export_payslip_pdf_usecase.dart";
import "../../domain/usecases/login_usecase.dart";
import "../../domain/usecases/change_password_usecase.dart";
import "auth_provider.dart";

final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

final apiServiceProvider = Provider<ApiService>((ref) {
  return AppConfig.useServer ? ServerApiService() : LocalApiService();
});

final balanceHiddenProvider = StateProvider<bool>((ref) => false);

final biometricServiceProvider = Provider<BiometricService>((ref) => BiometricService());

final salaryRepositoryProvider = Provider<SalaryRepository>((ref) {
  return SalaryRepository(ref.watch(appDatabaseProvider), ref.watch(apiServiceProvider));
});

final calendarRepositoryProvider = Provider<CalendarRepository>((ref) {
  return CalendarRepository(ref.watch(appDatabaseProvider), ref.watch(apiServiceProvider));
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(ref.watch(appDatabaseProvider), ref.watch(apiServiceProvider));
});

final syncPayrollUseCaseProvider = Provider<SyncPayrollUseCase>((ref) {
  return SyncPayrollUseCase(
    db: ref.watch(appDatabaseProvider),
    salaryRepository: ref.watch(salaryRepositoryProvider),
    calendarRepository: ref.watch(calendarRepositoryProvider),
    notificationRepository: ref.watch(notificationRepositoryProvider),
    assumeOnline: !AppConfig.useServer,
  );
});

final loginUseCaseProvider = Provider<LoginUseCase>((ref) {
  return LoginUseCase(api: ref.watch(apiServiceProvider), db: ref.watch(appDatabaseProvider), biometricService: ref.watch(biometricServiceProvider));
});

final changePasswordUseCaseProvider = Provider<ChangePasswordUseCase>((ref) => ChangePasswordUseCase(ref.watch(apiServiceProvider)));

final exportPayslipPdfUseCaseProvider = Provider<ExportPayslipPdfUseCase>((ref) => ExportPayslipPdfUseCase());

final syncStateProvider = FutureProvider.autoDispose<SyncResult>((ref) async {
  final employeeId = ref.watch(authProvider).employeeId;
  if (employeeId == null) return SyncResult.offlineUsingCache;
  final now = DateTime.now();
  return ref.read(syncPayrollUseCaseProvider).execute(employeeId: employeeId, currentMonth: now.month, currentYear: now.year);
});

final unreadNotificationCountProvider = StreamProvider.autoDispose<int>((ref) {
  final repo = ref.watch(notificationRepositoryProvider);
  return repo.watchAll().map((list) => list.where((n) => !n.isRead).length);
});
