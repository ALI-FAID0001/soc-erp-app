import "../../../core/i18n/app_locale.dart";
import "package:flutter/material.dart";
import "package:hijri/hijri_calendar.dart";
import "../../../core/constants/app_colors.dart";

class DualCalendarCard extends StatelessWidget {
  const DualCalendarCard({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hijri = HijriCalendar.fromDate(now);
    final monthAr = ["يناير", "فبراير", "مارس", "أبريل", "مايو", "يونيو", "يوليو", "أغسطس", "سبتمبر", "أكتوبر", "نوفمبر", "ديسمبر"][now.month - 1];
    final greg = "${_weekdayName(now.weekday)} ${now.day} ${AppLocale.pick(monthAr, _monthNameEn(now.month))} ${now.year}";
    final hij = "${hijri.hDay} ${hijri.longMonthName} ${hijri.hYear}";
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.primaryBlue),
            const SizedBox(width: 10),
            Expanded(child: Text(greg, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700))),
            Container(width: 1, height: 18, color: AppColors.divider),
            const SizedBox(width: 10),
            Text(hij, style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  String _weekdayName(int weekday) {
    final names = ["الإثنين".t, "الثلاثاء".t, "الأربعاء".t, "الخميس".t, "الجمعة".t, "السبت".t, "الأحد".t];
    return names[weekday - 1];
  }

  String _monthNameEn(int month) {
    final names = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
    return names[month - 1];
  }
}
