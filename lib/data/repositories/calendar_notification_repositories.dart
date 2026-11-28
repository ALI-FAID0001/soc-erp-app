import "package:drift/drift.dart" show Value, InsertMode, DoUpdate;
import "../../core/database/app_database.dart";
import "../../core/database/tables.dart";
import "../datasources/remote/api_service.dart";

class CalendarRepository {
  CalendarRepository(this._db, this._api);
  final AppDatabase _db;
  final ApiService _api;

  Future<List<CalendarDay>> getCachedMonth(String employeeId, int month, int year) {
    return _db.getCalendarForMonth(employeeId, month, year);
  }

  Future<void> fetchAndCacheMonth(String employeeId, {required int month, required int year}) async {
    final days = await _api.fetchCalendar(employeeId, month: month, year: year);
    for (final day in days) {
      final companion = CalendarDaysCompanion(
        employeeId: Value(employeeId),
        gregorianDate: Value(day.gregorianDate),
        hijriDate: Value(day.hijriDate),
        dayType: Value(day.dayType.name),
      );
      await _db.into(_db.calendarDays).insert(
            companion,
            onConflict: DoUpdate(
              (old) => companion,
              target: [_db.calendarDays.employeeId, _db.calendarDays.gregorianDate],
            ),
          );
    }
  }
}

class NotificationRepository {
  NotificationRepository(this._db, this._api);
  final AppDatabase _db;
  final ApiService _api;

  Stream<List<NotificationItem>> watchAll() => _db.watchNotifications();
  Future<int> unreadCount() => _db.unreadNotificationCount();

  Future<void> fetchAndCache(String employeeId) async {
    final remote = await _api.fetchNotifications(employeeId);
    for (final n in remote) {
      await _db.into(_db.notificationItems).insert(
            NotificationItemsCompanion.insert(
              titleAr: n.titleAr,
              titleEn: n.titleEn,
              bodyAr: n.bodyAr,
              bodyEn: n.bodyEn,
              category: n.category,
              createdAt: n.createdAt,
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
  }

  Future<void> markAsRead(int id) async {
    await (_db.update(_db.notificationItems)..where((t) => t.id.equals(id))).write(const NotificationItemsCompanion(isRead: Value(true)));
  }
}
