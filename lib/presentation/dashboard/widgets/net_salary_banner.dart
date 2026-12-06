import "../../../core/i18n/app_locale.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "../../../core/constants/app_colors.dart";
import "../../providers/auth_provider.dart";
import "../../providers/data_providers.dart";

class NetSalaryBanner extends ConsumerWidget {
  const NetSalaryBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // نعيد البناء بعد انتهاء المزامنة حتى تظهر البيانات الجديدة
    ref.watch(syncStateProvider);
    final employeeId = ref.watch(authProvider).employeeId ?? "";
    final hidden = ref.watch(balanceHiddenProvider);
    final now = DateTime.now();
    final salaryRepo = ref.watch(salaryRepositoryProvider);

    return FutureBuilder(
      future: salaryRepo.getCachedSalary(employeeId, now.month, now.year),
      builder: (context, snapshot) {
        final salary = snapshot.data;
        final netSalary = salary?.netSalary;
        final shown = hidden ? "••••••" : (netSalary != null ? _formatNumber(netSalary) : "— —");

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          decoration: BoxDecoration(
            gradient: AppColors.heroGradient,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0x33FFFFFF)),
            boxShadow: const [BoxShadow(color: Color(0x663B6BFF), blurRadius: 30, offset: Offset(0, 16), spreadRadius: -12)],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "الصافي المتوقع · {0}/{1}".tf([now.month, now.year]),
                      style: const TextStyle(fontSize: 13.5, color: Color(0xE6FFFFFF)),
                    ),
                  ),
                  IconButton(
                    tooltip: hidden ? "إظهار المبلغ".t : "إخفاء المبلغ".t,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: Colors.white),
                    onPressed: () => ref.read(balanceHiddenProvider.notifier).state = !hidden,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  if (!hidden && netSalary != null)
                    TweenAnimationBuilder<double>(
                      key: ValueKey(netSalary),
                      tween: Tween(begin: 0, end: netSalary),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => Text(_formatNumber(v), textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white)),
                    )
                  else
                    Text(shown, textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w800, color: Colors.white)),
                  const SizedBox(width: 8),
                  Text("د.ل".t, style: TextStyle(fontSize: 15, color: Color(0xE6FFFFFF))),
                ],
              ),
              if (salary != null && !hidden) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: salary.totalEarnings == 0 ? 0 : (salary.netSalary / salary.totalEarnings).clamp(0.0, 1.0),
                    minHeight: 7,
                    color: Colors.white,
                    backgroundColor: const Color(0x40FFFFFF),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("خصومات {0} د.ل".tf([salary.totalDeductions.toStringAsFixed(0)]), style: const TextStyle(fontSize: 12.5, color: Color(0xCCFFFFFF))),
                    Text("إجمالي {0} د.ل".tf([salary.totalEarnings.toStringAsFixed(0)]), style: const TextStyle(fontSize: 12.5, color: Color(0xCCFFFFFF))),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  String _formatNumber(double value) {
    final parts = value.toStringAsFixed(3).split(".");
    final intPart = parts[0].replaceAllMapped(RegExp(r"(\d)(?=(\d{3})+(?!\d))"), (m) => "${m[1]},");
    return "$intPart.${parts[1]}";
  }
}
