import "package:flutter/material.dart";
import "package:go_router/go_router.dart";
import "../../../core/constants/app_colors.dart";
import "../../../core/router/app_router.dart";

class QuickActionsGrid extends StatelessWidget {
  const QuickActionsGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final actions = [
      _Action("الرواتب", "Salaries", Icons.account_balance_wallet_outlined, AppRoutes.salary),
      _Action("التقويم", "Calendar", Icons.calendar_today_outlined, AppRoutes.calendar),
      _Action("الحضور والغياب", "Attendance", Icons.event_available_outlined, AppRoutes.attendance),
      _Action("الاستقطاعات", "Deductions", Icons.assignment_outlined, AppRoutes.deductions),
      _Action("التقارير", "Reports", Icons.bar_chart_outlined, AppRoutes.reports),
      _Action("الملف الشخصي", "Profile", Icons.person_outline, AppRoutes.profile),
      _Action("الإعدادات", "Settings", Icons.settings_outlined, AppRoutes.settings),
    ];

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.05,
      children: actions.map((a) => _QuickActionTile(action: a)).toList(growable: false),
    );
  }
}

class _Action {
  final String labelAr;
  final String labelEn;
  final IconData icon;
  final String route;
  _Action(this.labelAr, this.labelEn, this.icon, this.route);
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({required this.action});
  final _Action action;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => context.push(action.route),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(action.icon, color: AppColors.primaryBlueLight, size: 24),
              const SizedBox(height: 6),
              Text(action.labelAr, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              Text(action.labelEn, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}
