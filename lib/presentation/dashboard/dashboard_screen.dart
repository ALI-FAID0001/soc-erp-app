import "../../core/i18n/app_locale.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart";
import "../widgets/user_avatar.dart";
import "widgets/leave_balance_card.dart";

import "../../core/constants/app_colors.dart";
import "../../core/database/app_database.dart";
import "../../core/router/app_router.dart";
import "../providers/auth_provider.dart";
import "../providers/data_providers.dart";
import "../../domain/usecases/sync_payroll_usecase.dart";
import "../widgets/bottom_nav_bar.dart";
import "../widgets/offline_sync_badge.dart";
import "widgets/net_salary_banner.dart";
import "widgets/salary_donut.dart";
import "widgets/dual_calendar_card.dart";
import "widgets/stat_row.dart";
import "widgets/quick_actions_grid.dart";
import "widgets/mini_notification_center.dart";

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final syncState = ref.watch(syncStateProvider);
    final employeeId = ref.watch(authProvider).employeeId ?? "";
    final unreadCount = ref.watch(unreadNotificationCountProvider);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text("الرئيسية".t),
        actions: [
          unreadCount.when(
            data: (count) => Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  IconButton(icon: const Icon(Icons.notifications_outlined), onPressed: () => context.push(AppRoutes.notifications)),
                  if (count > 0)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(color: AppColors.dangerRed, shape: BoxShape.circle),
                        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                        child: Text("$count", style: const TextStyle(fontSize: 12, color: Colors.white), textAlign: TextAlign.center),
                      ),
                    ),
                ],
              ),
            ),
            loading: () => const SizedBox(width: 48),
            error: (_, __) => const SizedBox(width: 48),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.primaryBlue,
        onRefresh: () => ref.refresh(syncStateProvider.future),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            syncState.when(
              data: (result) => OfflineSyncBadge(result: result),
              loading: () => const OfflineSyncBadge(loading: true),
              error: (_, __) => const OfflineSyncBadge(result: SyncResult.errorFallbackToCache),
            ),
            const SizedBox(height: 12),
            _EmployeeHeaderCard(employeeId: employeeId),
            const SizedBox(height: 16),
            const DualCalendarCard(),
            const SizedBox(height: 16),
            const NetSalaryBanner(),
            const SizedBox(height: 16),
            const SalaryDonutCard(),
            const SizedBox(height: 16),
            const StatRow(),
            const SizedBox(height: 12),
            const LeaveBalanceCard(),
            const SizedBox(height: 16),
            const QuickActionsGrid(),
            const SizedBox(height: 16),
            const MiniNotificationCenter(),
            const SizedBox(height: 80),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNavBar(currentIndex: 0),
    );
  }
}

class _EmployeeHeaderCard extends ConsumerWidget {
  const _EmployeeHeaderCard({required this.employeeId});
  final String employeeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final db = ref.watch(appDatabaseProvider);
    ref.watch(syncStateProvider);

    return FutureBuilder<Employee?>(
      future: (db.select(db.employees)..where((t) => t.employeeId.equals(employeeId))).getSingleOrNull(),
      builder: (context, snapshot) {
        final employee = snapshot.data;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                UserAvatar(path: employee?.photoUrl, radius: 28),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(employee == null ? "—" : AppLocale.pick(employee.fullNameAr, employee.fullNameEn), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      Text(employee == null ? "" : (AppLocale.isEnglish ? employee.fullNameAr : employee.fullNameEn), style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      const SizedBox(height: 4),
                      Text("رقم الموظف : {0}".tf([employeeId]), style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
