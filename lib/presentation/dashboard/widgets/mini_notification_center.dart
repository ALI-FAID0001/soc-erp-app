import "../../../core/i18n/app_locale.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:go_router/go_router.dart";
import "../../../core/constants/app_colors.dart";
import "../../../core/router/app_router.dart";
import "../../providers/data_providers.dart";

class MiniNotificationCenter extends ConsumerWidget {
  const MiniNotificationCenter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationRepositoryProvider).watchAll();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text("مركز الإشعارات".t, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                const Spacer(),
                TextButton(onPressed: () => context.push(AppRoutes.notifications), child: Text("عرض الكل".t)),
              ],
            ),
            StreamBuilder(
              stream: notificationsAsync,
              builder: (context, snapshot) {
                final items = snapshot.data?.take(3).toList() ?? [];
                if (items.isEmpty) {
                  return Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text("لا توجد إشعارات جديدة".t, style: TextStyle(color: AppColors.textMuted)),
                  );
                }
                return Column(children: items.map((n) => _NotificationRow(title: AppLocale.pick(n.titleAr, n.titleEn), isRead: n.isRead, icon: _iconForCategory(n.category))).toList());
              },
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconForCategory(String category) {
    switch (category) {
      case "salary":
        return Icons.payments_outlined;
      case "calendar":
        return Icons.event_note_outlined;
      default:
        return Icons.notifications_none;
    }
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({required this.title, required this.isRead, required this.icon});
  final String title;
  final bool isRead;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: isRead ? AppColors.textMuted : AppColors.primaryBlueLight),
          const SizedBox(width: 10),
          Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: isRead ? FontWeight.w400 : FontWeight.w700))),
          Icon(Icons.chevron_left, size: 18, color: AppColors.textMuted),
        ],
      ),
    );
  }
}
