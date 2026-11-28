import "../../../core/i18n/app_locale.dart";
import "dart:math" as math;
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "../../../core/constants/app_colors.dart";
import "../../providers/auth_provider.dart";
import "../../providers/data_providers.dart";

/// بطاقة حلقية لتوزيع الراتب بين الصافي والخصومات (مستوحاة من تصميم Nexora).
class SalaryDonutCard extends ConsumerWidget {
  const SalaryDonutCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(syncStateProvider);
    final employeeId = ref.watch(authProvider).employeeId ?? "";
    final hidden = ref.watch(balanceHiddenProvider);
    final now = DateTime.now();
    final repo = ref.watch(salaryRepositoryProvider);

    return FutureBuilder(
      future: repo.getCachedSalary(employeeId, now.month, now.year),
      builder: (context, snapshot) {
        final salary = snapshot.data;
        if (salary == null) return const SizedBox.shrink();
        final total = salary.totalEarnings <= 0 ? 1.0 : salary.totalEarnings;
        final netFraction = (salary.netSalary / total).clamp(0.0, 1.0);

        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                SizedBox(
                  width: 130,
                  height: 130,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(size: const Size(130, 130), painter: _DonutPainter(netFraction)),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(hidden ? "••%" : "${(netFraction * 100).round()}%", style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                          Text("من الإجمالي".t, style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("توزيع الراتب".t, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                      const SizedBox(height: 12),
                      _Legend(color: AppColors.accentCyan, label: "الصافي".t, value: hidden ? "••••" : salary.netSalary.toStringAsFixed(0)),
                      const SizedBox(height: 8),
                      _Legend(color: AppColors.sirteRed, label: "الخصومات".t, value: hidden ? "••••" : salary.totalDeductions.toStringAsFixed(0)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label, required this.value});
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 11, height: 11, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 8),
        Expanded(child: Text(label, style: TextStyle(fontSize: 13, color: AppColors.textSecondary))),
        Text("{0} د.ل".tf([value]), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ],
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.netFraction);
  final double netFraction;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = AppColors.sirteRed.withOpacity(0.85);
    canvas.drawArc(rect, 0, math.pi * 2, false, track);

    final net = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: math.pi * 1.5,
        colors: [AppColors.accentCyan, AppColors.primaryBlue, AppColors.accentCyan],
        transform: GradientRotation(-math.pi / 2),
      ).createShader(rect);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * netFraction, false, net);
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.netFraction != netFraction;
}
