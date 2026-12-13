import "../../core/i18n/app_locale.dart";
import "package:flutter/material.dart";
import "package:go_router/go_router.dart";
import "../../core/constants/app_colors.dart";
import "../../core/router/app_router.dart";

/// شريط تنقل مسطح بخط رفيع علوي؛ العنصر النشط داخل كبسولة فاتحة.
class AppBottomNavBar extends StatelessWidget {
  const AppBottomNavBar({super.key, required this.currentIndex});
  final int currentIndex;

  static List<_NavItem> get _items => [
    _NavItem(icon: Icons.home_rounded, labelAr: "الرئيسية".t, route: AppRoutes.dashboard),
    _NavItem(icon: Icons.account_balance_wallet_rounded, labelAr: "الراتب".t, route: AppRoutes.salary),
    _NavItem(icon: Icons.event_available_rounded, labelAr: "الحضور".t, route: AppRoutes.attendance),
    _NavItem(icon: Icons.bar_chart_rounded, labelAr: "التقارير".t, route: AppRoutes.reports),
    _NavItem(icon: Icons.tune_rounded, labelAr: "الإعدادات".t, route: AppRoutes.settings),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: [
              for (int i = 0; i < _items.length; i++)
                Expanded(
                  child: _NavButton(
                    item: _items[i],
                    selected: i == currentIndex,
                    onTap: () {
                      if (i == currentIndex) return;
                      context.go(_items[i].route);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.item, required this.selected, required this.onTap});
  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: item.labelAr,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
              decoration: BoxDecoration(
                color: selected ? AppColors.primaryTint : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Icon(item.icon, size: 22, color: selected ? AppColors.primary : AppColors.textMuted),
            ),
            const SizedBox(height: 2),
            Text(
              item.labelAr,
              maxLines: 1,
              style: TextStyle(fontSize: 13, fontWeight: selected ? FontWeight.w800 : FontWeight.w600, color: selected ? AppColors.primary : AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({required this.icon, required this.labelAr, required this.route});
  final IconData icon;
  final String labelAr;
  final String route;
}
