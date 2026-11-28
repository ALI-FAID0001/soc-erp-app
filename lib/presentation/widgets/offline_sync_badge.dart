import "../../core/i18n/app_locale.dart";
import "package:flutter/material.dart";
import "../../core/constants/app_colors.dart";
import "../../domain/usecases/sync_payroll_usecase.dart";

class OfflineSyncBadge extends StatelessWidget {
  const OfflineSyncBadge({super.key, this.result, this.loading = false});
  final SyncResult? result;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    late final IconData icon;
    late final Color color;
    late final String textAr;

    if (loading) {
      icon = Icons.sync;
      color = AppColors.primaryBlueLight;
      textAr = "جارِ التحقق من التحديثات...".t;
    } else {
      switch (result) {
        case SyncResult.synced:
          icon = Icons.cloud_done_outlined;
          color = AppColors.successGreen;
          textAr = "تم تحديث البيانات الآن".t;
          break;
        case SyncResult.upToDate:
          icon = Icons.check_circle_outline;
          color = AppColors.successGreen;
          textAr = "بياناتك محدّثة".t;
          break;
        case SyncResult.offlineUsingCache:
          icon = Icons.wifi_off;
          color = AppColors.textMuted;
          textAr = "غير متصل — تُعرض آخر بيانات محفوظة".t;
          break;
        case SyncResult.errorFallbackToCache:
          icon = Icons.error_outline;
          color = AppColors.dangerRed;
          textAr = "تعذّر التحديث — تُعرض آخر بيانات محفوظة".t;
          break;
        default:
          icon = Icons.cloud_outlined;
          color = AppColors.textMuted;
          textAr = "";
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
      child: Row(children: [Icon(icon, size: 16, color: color), const SizedBox(width: 8), Expanded(child: Text(textAr, style: TextStyle(fontSize: 12.5, color: color)))]),
    );
  }
}
