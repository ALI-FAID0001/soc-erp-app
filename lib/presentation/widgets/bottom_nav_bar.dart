import "../../core/i18n/app_locale.dart";
import "dart:ui" show ImageFilter;
import "package:flutter/material.dart";
import "package:go_router/go_router.dart";
import "../../core/constants/app_colors.dart";
import "../../core/router/app_router.dart";

/// شريط تنقل عائم بتصميم زجاجي؛ العنصر النشط يظهر داخل كبسولة زرقاء.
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
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Container(
            height: 68,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0x40FFFFFF), Color(0x14789FFF)],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0x40FFFFFF)),
            ),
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
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            padding: EdgeInsets.symmetric(horizontal: selected ? 12 : 8, vertical: 8),
            decoration: BoxDecoration(
              gradient: selected ? AppColors.buttonGradient : null,
              borderRadius: BorderRadius.circular(20),
              boxShadow: selected ? const [BoxShadow(color: Color(0x663B6BFF), blurRadius: 14, offset: Offset(0, 6), spreadRadius: -4)] : null,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(item.icon, size: 22, color: selected ? Colors.white : AppColors.textMuted),
                const SizedBox(height: 2),
                Text(
                  item.labelAr,
                  maxLines: 1,
                  style: TextStyle(fontSize: 12.5, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? Colors.white : AppColors.textMuted),
                ),
              ],
            ),
          ),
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
