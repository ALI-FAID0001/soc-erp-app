import "../../core/i18n/app_locale.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "../../core/constants/app_colors.dart";
import "../../core/database/app_database.dart";
import "../providers/data_providers.dart";

enum _NotificationFilter { all, salary, calendar, general }

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});
  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  _NotificationFilter _filter = _NotificationFilter.all;

  List<NotificationItem> _applyFilter(List<NotificationItem> items) {
    switch (_filter) {
      case _NotificationFilter.salary:
        return items.where((n) => n.category == "salary").toList();
      case _NotificationFilter.calendar:
        return items.where((n) => n.category == "calendar").toList();
      case _NotificationFilter.general:
        return items.where((n) => n.category == "general").toList();
      case _NotificationFilter.all:
        return items;
    }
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

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return "الآن".t;
    if (diff.inMinutes < 60) return "منذ {0} د".tf([diff.inMinutes]);
    if (diff.inHours < 24) return "منذ {0} س".tf([diff.inHours]);
    return "منذ {0} يوم".tf([diff.inDays]);
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(notificationRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text("الإشعارات".t),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _FilterChip(label: "الكل".t, selected: _filter == _NotificationFilter.all, onTap: () => setState(() => _filter = _NotificationFilter.all)),
                  const SizedBox(width: 8),
                  _FilterChip(label: "الراتب".t, selected: _filter == _NotificationFilter.salary, onTap: () => setState(() => _filter = _NotificationFilter.salary)),
                  const SizedBox(width: 8),
                  _FilterChip(label: "التقويم".t, selected: _filter == _NotificationFilter.calendar, onTap: () => setState(() => _filter = _NotificationFilter.calendar)),
                  const SizedBox(width: 8),
                  _FilterChip(label: "عام".t, selected: _filter == _NotificationFilter.general, onTap: () => setState(() => _filter = _NotificationFilter.general)),
                ],
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<NotificationItem>>(
              stream: repo.watchAll(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.primaryBlue));
                }
                final items = _applyFilter(snapshot.data!);
                if (items.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.notifications_none_rounded, size: 64, color: AppColors.textMuted),
                        const SizedBox(height: 12),
                        Text("لا توجد إشعارات".t, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                        const SizedBox(height: 4),
                        Text("ستظهر هنا تنبيهات الراتب والحضور".t, style: TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
                      ],
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final n = items[index];
                    return Card(
                      color: n.isRead ? AppColors.surface : AppColors.surfaceLight,
                      child: ListTile(
                        onTap: () async {
                          if (!n.isRead) await repo.markAsRead(n.id);
                        },
                        leading: CircleAvatar(
                          backgroundColor: AppColors.background,
                          child: Icon(_iconForCategory(n.category), color: n.isRead ? AppColors.textMuted : AppColors.primaryBlueLight, size: 20),
                        ),
                        title: Text(AppLocale.pick(n.titleAr, n.titleEn), style: TextStyle(fontSize: 13.5, fontWeight: n.isRead ? FontWeight.w400 : FontWeight.w700)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(AppLocale.pick(n.bodyAr, n.bodyEn), style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            const SizedBox(height: 4),
                            Text(_timeAgo(n.createdAt), style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                          ],
                        ),
                        trailing: n.isRead ? null : Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.primaryBlueLight, shape: BoxShape.circle)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(color: selected ? AppColors.primary : AppColors.surfaceLight, borderRadius: BorderRadius.circular(20)),
        child: Text(label, style: TextStyle(fontSize: 12, fontWeight: selected ? FontWeight.w700 : FontWeight.w400, color: selected ? AppColors.onPrimary : AppColors.textSecondary)),
      ),
    );
  }
}
