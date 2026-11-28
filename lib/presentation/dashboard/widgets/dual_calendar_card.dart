import "package:flutter/material.dart";
import "package:hijri/hijri_calendar.dart";
import "../../../core/constants/app_colors.dart";

class DualCalendarCard extends StatelessWidget {
  const DualCalendarCard({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hijri = HijriCalendar.fromDate(now);
    final weekdayAr = _weekdayNameAr(now.weekday);
    final monthNameEn = _monthNameEn(now.month);

    return Row(
      children: [
        Expanded(child: _CalendarTile(titleAr: "التقويم الميلادي", titleEn: "Gregorian", dayNumber: "${now.day}", subLine1: "$monthNameEn ${now.year}", subLine2: weekdayAr)),
        const SizedBox(width: 12),
        Expanded(child: _CalendarTile(titleAr: "التقويم الهجري", titleEn: "Hijri", dayNumber: "${hijri.hDay}", subLine1: "${hijri.longMonthName} ${hijri.hYear}", subLine2: weekdayAr)),
      ],
    );
  }

  String _weekdayNameAr(int weekday) {
    const names = ["الإثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة", "السبت", "الأحد"];
    return names[weekday - 1];
  }

  String _monthNameEn(int month) {
    const names = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"];
    return names[month - 1];
  }
}

class _CalendarTile extends StatelessWidget {
  const _CalendarTile({required this.titleAr, required this.titleEn, required this.dayNumber, required this.subLine1, required this.subLine2});
  final String titleAr;
  final String titleEn;
  final String dayNumber;
  final String subLine1;
  final String subLine2;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        child: Column(
          children: [
            Text("$titleAr\n$titleEn", textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.4)),
            const SizedBox(height: 6),
            const Icon(Icons.calendar_month, size: 20, color: AppColors.primaryBlueLight),
            const SizedBox(height: 4),
            Text(dayNumber, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
            Text(subLine1, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
            Text(subLine2, style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}
