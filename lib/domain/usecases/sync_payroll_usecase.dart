import "package:connectivity_plus/connectivity_plus.dart";
import "../../core/database/app_database.dart";
import "../../data/repositories/salary_repository.dart";
import "../../data/repositories/calendar_notification_repositories.dart";

enum SyncResult { synced, offlineUsingCache, upToDate, errorFallbackToCache }

class SyncPayrollUseCase {
  SyncPayrollUseCase({
    required AppDatabase db,
    required SalaryRepository salaryRepository,
    required CalendarRepository calendarRepository,
    required NotificationRepository notificationRepository,
    Connectivity? connectivity,
    this.assumeOnline = false,
  })  : _db = db,
        _salaryRepository = salaryRepository,
        _calendarRepository = calendarRepository,
        _notificationRepository = notificationRepository,
        _connectivity = connectivity ?? Connectivity();

  final AppDatabase _db;
  final SalaryRepository _salaryRepository;
  final CalendarRepository _calendarRepository;
  final NotificationRepository _notificationRepository;
  final Connectivity _connectivity;
  final bool assumeOnline;

  Future<SyncResult> execute({required String employeeId, required int currentMonth, required int currentYear}) async {
    final isConnected = await _hasConnection();
    if (!isConnected) return SyncResult.offlineUsingCache;

    try {
      final syncStatus = await _db.getSyncStatus();
      final localVersion = syncStatus?.lastPayrollVersion;
      final remoteVersion = await _salaryRepository.getRemotePayrollVersion(employeeId);
      final needsFullSync = localVersion == null || localVersion != remoteVersion;

      if (!needsFullSync) return SyncResult.upToDate;

      await _salaryRepository.fetchAndCacheSalary(employeeId, month: currentMonth, year: currentYear);
      await _salaryRepository.fetchAndCacheHistory(employeeId, limitMonths: 12);
      await _calendarRepository.fetchAndCacheMonth(employeeId, month: currentMonth, year: currentYear);
      await _notificationRepository.fetchAndCache(employeeId);

      await _db.updateSyncStatus(remoteVersion);
      return SyncResult.synced;
    } catch (_) {
      return SyncResult.errorFallbackToCache;
    }
  }

  Future<bool> _hasConnection() async {
    if (assumeOnline) return true;
    final result = await _connectivity.checkConnectivity();
    return result.isNotEmpty && !result.contains(ConnectivityResult.none);
  }
}
