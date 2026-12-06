import "../../../core/i18n/app_locale.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "../../../core/constants/app_colors.dart";
import "../../../data/models/leave_balance.dart";
import "../../providers/auth_provider.dart";
import "../../providers/data_providers.dart";

final leaveBalanceProvider = FutureProvider.autoDispose<LeaveBalance>((ref) async {
  ref.watch(syncStateProvider); // يُعاد الحساب عند حفظ الحضور أو تعديل الملف الشخصي
  final id = ref.watch(authProvider).employeeId ?? "";
  return ref.watch(apiServiceProvider).fetchLeaveBalance(id);
});

/// رصيد الإجازة الحقلية والسنوية.
class LeaveBalanceCard extends ConsumerWidget {
  const LeaveBalanceCard({super.key});

  static String _n(num v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ref.watch(leaveBalanceProvider).valueOrNull;
    final field = b == null ? "—" : "${b.fieldBalance > 0 ? "+" : ""}${b.fieldBalance}";
    final annual = b == null ? "—" : _n(b.annualRemaining);
    return Row(
      children: [
        Expanded(
          child: _LeaveTile(
            title: "الإجازة الحقلية".t,
            value: field,
            subtitle: "حسب الأشهر المحفوظة".t,
            color: AppColors.leaveDot,
            icon: Icons.terrain_rounded,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _LeaveTile(
            title: "الإجازة السنوية".t,
            value: annual,
            subtitle: b == null ? "" : "مستخدم هذه السنة: {0}".tf([b.annualUsed]),
            color: AppColors.primaryBlue,
            icon: Icons.beach_access_rounded,
          ),
        ),
      ],
    );
  }
}

class _LeaveTile extends StatelessWidget {
  const _LeaveTile({required this.title, required this.value, required this.subtitle, required this.color, required this.icon});
  final String title;
  final String value;
  final String subtitle;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Flexible(child: Text(title, style: TextStyle(fontSize: 13, color: AppColors.textSecondary))),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                const SizedBox(width: 4),
                Text("يوم".t, style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
            if (subtitle.isNotEmpty) Text(subtitle, style: TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}
