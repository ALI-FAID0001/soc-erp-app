import "../../core/i18n/app_locale.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:table_calendar/table_calendar.dart";
import "package:hijri/hijri_calendar.dart";

import "../../core/constants/app_colors.dart";
import "../../core/database/app_database.dart";
import "../../data/models/calendar_notification_models.dart";
import "../providers/auth_provider.dart";
import "../providers/data_providers.dart";
import "../widgets/bottom_nav_bar.dart";

enum _CalendarSystem { gregorian, hijri }

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});
  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  _CalendarSystem _system = _CalendarSystem.gregorian;
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDay;
  Map<DateTime, CalendarDayType> _dayTypes = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMonth(_focusedMonth);
  }

  Future<void> _loadMonth(DateTime month) async {
    setState(() => _loading = true);
    final employeeId = ref.read(authProvider).employeeId;
    if (employeeId == null) {
      setState(() => _loading = false);
      return;
    }
    final repo = ref.read(calendarRepositoryProvider);
    final cached = await repo.getCachedMonth(employeeId, month.month, month.year);
    _applyDays(cached);
    if (mounted) setState(() => _loading = false);

    try {
      await repo.fetchAndCacheMonth(employeeId, month: month.month, year: month.year);
      final refreshed = await repo.getCachedMonth(employeeId, month.month, month.year);
      if (mounted) _applyDays(refreshed);
    } catch (_) {}
  }

  void _applyDays(List<CalendarDay> days) {
    final map = <DateTime, CalendarDayType>{};
    for (final d in days) {
      final key = DateTime(d.gregorianDate.year, d.gregorianDate.month, d.gregorianDate.day);
      map[key] = calendarDayTypeFromString(d.dayType);
    }
    setState(() => _dayTypes = map);
  }

  Color? _colorForDay(DateTime day) {
    final key = DateTime(day.year, day.month, day.day);
    switch (_dayTypes[key]) {
      case CalendarDayType.shift:
        return AppColors.shiftDot;
      case CalendarDayType.tDay:
        return AppColors.tDaysDot;
      case CalendarDayType.leave:
        return AppColors.leaveDot;
      case CalendarDayType.holiday:
        return AppColors.holidayDot;
      default:
        return null;
    }
  }

  String _labelForDay(CalendarDayType? type) {
    switch (type) {
      case CalendarDayType.shift:
        return "دوام وردية".t;
      case CalendarDayType.tDay:
        return "T Day";
      case CalendarDayType.leave:
        return "إجازة".t;
      case CalendarDayType.holiday:
        return "عطلة دينية".t;
      default:
        return "يوم عادي".t;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("التقويم".t),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: _SystemToggle(system: _system, onChanged: (s) => setState(() => _system = s)),
          ),
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: TableCalendar(
                        locale: "ar",
                        firstDay: DateTime(2020, 1, 1),
                        lastDay: DateTime(2035, 12, 31),
                        focusedDay: _focusedMonth,
                        currentDay: DateTime.now(),
                        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
                        startingDayOfWeek: StartingDayOfWeek.saturday,
                        calendarFormat: CalendarFormat.month,
                        headerStyle: HeaderStyle(
                          formatButtonVisible: false,
                          titleCentered: true,
                          titleTextStyle: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
                          leftChevronIcon: Icon(Icons.chevron_left, color: AppColors.textPrimary),
                          rightChevronIcon: Icon(Icons.chevron_right, color: AppColors.textPrimary),
                        ),
                        daysOfWeekStyle: DaysOfWeekStyle(weekdayStyle: TextStyle(color: AppColors.textMuted), weekendStyle: TextStyle(color: AppColors.textMuted)),
                        calendarStyle: CalendarStyle(
                          defaultTextStyle: TextStyle(color: AppColors.textPrimary),
                          weekendTextStyle: TextStyle(color: AppColors.textPrimary),
                          todayDecoration: BoxDecoration(color: AppColors.primaryBlue, shape: BoxShape.circle),
                          selectedDecoration: BoxDecoration(color: AppColors.primaryBlueLight, shape: BoxShape.circle),
                          outsideTextStyle: TextStyle(color: AppColors.textMuted),
                        ),
                        onDaySelected: (selected, focused) {
                          setState(() {
                            _selectedDay = selected;
                            _focusedMonth = focused;
                          });
                        },
                        onPageChanged: (focused) {
                          _focusedMonth = focused;
                          _loadMonth(focused);
                        },
                        calendarBuilders: CalendarBuilders(
                          defaultBuilder: (context, day, focusedDay) => _dayCell(day),
                          todayBuilder: (context, day, focusedDay) => _dayCell(day, isToday: true),
                          selectedBuilder: (context, day, focusedDay) => _dayCell(day, isSelected: true),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const _Legend(),
                  const SizedBox(height: 12),
                  if (_selectedDay != null)
                    _SelectedDayCard(
                      date: _selectedDay!,
                      typeLabel: _labelForDay(_dayTypes[DateTime(_selectedDay!.year, _selectedDay!.month, _selectedDay!.day)]),
                      color: _colorForDay(_selectedDay!) ?? AppColors.textMuted,
                      system: _system,
                    ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNavBar(currentIndex: 2),
    );
  }

  Widget _dayCell(DateTime day, {bool isToday = false, bool isSelected = false}) {
    final dotColor = _colorForDay(day);
    final displayNumber = _system == _CalendarSystem.hijri ? HijriCalendar.fromDate(day).hDay.toString() : day.day.toString();

    return Container(
      margin: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: isSelected ? AppColors.primaryBlueLight : isToday ? AppColors.primaryBlue : null, shape: BoxShape.circle),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(displayNumber, style: const TextStyle(fontSize: 13)),
          if (dotColor != null) Container(margin: const EdgeInsets.only(top: 2), width: 5, height: 5, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
        ],
      ),
    );
  }
}

class _SystemToggle extends StatelessWidget {
  const _SystemToggle({required this.system, required this.onChanged});
  final _CalendarSystem system;
  final ValueChanged<_CalendarSystem> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(12)),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(child: _ToggleButton(label: "ميلادي\nGregorian".t, selected: system == _CalendarSystem.gregorian, onTap: () => onChanged(_CalendarSystem.gregorian))),
          Expanded(child: _ToggleButton(label: "هجري\nHijri".t, selected: system == _CalendarSystem.hijri, onTap: () => onChanged(_CalendarSystem.hijri))),
        ],
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  const _ToggleButton({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: selected ? AppColors.primaryBlue : Colors.transparent, borderRadius: BorderRadius.circular(10)),
        child: Text(label, textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, height: 1.3, fontWeight: selected ? FontWeight.w700 : FontWeight.w400, color: selected ? Colors.white : AppColors.textSecondary)),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 16,
          runSpacing: 8,
          children: const [
            _LegendItem(color: AppColors.shiftDot, labelAr: "دوام رسمي".t, labelEn: "Shift"),
            _LegendItem(color: AppColors.tDaysDot, labelAr: "T Days", labelEn: "T Days"),
            _LegendItem(color: AppColors.leaveDot, labelAr: "إجازة".t, labelEn: "Leave"),
            _LegendItem(color: AppColors.holidayDot, labelAr: "عطلة دينية".t, labelEn: "Holiday"),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.labelAr, required this.labelEn});
  final Color color;
  final String labelAr;
  final String labelEn;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Text(AppLocale.isEnglish ? labelEn : "$labelAr / $labelEn", style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
      ],
    );
  }
}

class _SelectedDayCard extends StatelessWidget {
  const _SelectedDayCard({required this.date, required this.typeLabel, required this.color, required this.system});
  final DateTime date;
  final String typeLabel;
  final Color color;
  final _CalendarSystem system;

  @override
  Widget build(BuildContext context) {
    final hijri = HijriCalendar.fromDate(date);
    final dateLabel = system == _CalendarSystem.hijri ? "${hijri.hDay} ${hijri.longMonthName} ${hijri.hYear}${AppLocale.isEnglish ? " AH" : "هـ".t}" : "${date.day}/${date.month}/${date.year}";

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dateLabel, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                  Text(typeLabel, style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
