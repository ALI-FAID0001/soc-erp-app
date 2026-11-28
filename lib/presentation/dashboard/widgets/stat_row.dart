import "../../../core/i18n/app_locale.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "../../../core/constants/app_colors.dart";
import "../../../core/database/app_database.dart";
import "../../providers/auth_provider.dart";
import "../../providers/data_providers.dart";

/// أعداد أيام الوردية وبدل T والإجازات للشهر الحالي، تُحسب من جدول التقويم المحفوظ.
class StatRow extends ConsumerWidget {
  const StatRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(syncStateProvider);
    final db = ref.watch(appDatabaseProvider);
    final employeeId = ref.watch(authProvider).employeeId ?? "";
    final now = DateTime.now();

    return FutureBuilder<List<CalendarDay>>(
      future: db.getCalendarForMonth(employeeId, now.month, now.year),
      builder: (context, snapshot) {
        final days = snapshot.data ?? <CalendarDay>[];
        int count(String type) => days.where((d) => d.dayType == type).length;
        final ready = snapshot.hasData && days.isNotEmpty;
        String show(int n) => ready ? "$n" : "—";

        return Row(
          children: [
            Expanded(child: _StatCard(titleAr: "أيام الوردية".t, value: show(count("shift")), dotColor: AppColors.shiftDot)),
            const SizedBox(width: 10),
            Expanded(child: _StatCard(titleAr: "أيام T".t, value: show(count("tDay")), dotColor: AppColors.tDaysDot)),
            const SizedBox(width: 10),
            Expanded(child: _StatCard(titleAr: "الإجازات".t, value: show(count("leave")), dotColor: AppColors.leaveDot)),
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.titleAr, required this.value, required this.dotColor});
  final String titleAr;
  final String value;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(width: 8, height: 8, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Flexible(child: Text(titleAr, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary))),
              ],
            ),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            Text("يوم".t, style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}
