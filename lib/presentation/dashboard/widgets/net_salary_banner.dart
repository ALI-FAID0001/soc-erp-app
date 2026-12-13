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
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "الصافي المتوقع · {0}/{1}".tf([now.month, now.year]),
                      style: TextStyle(fontSize: 13.5, color: AppColors.onPrimary),
                    ),
                  ),
                  IconButton(
                    tooltip: hidden ? "إظهار المبلغ".t : "إخفاء المبلغ".t,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(hidden ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: AppColors.onPrimary),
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
                      builder: (_, v, __) => Text(_formatNumber(v), textDirection: TextDirection.ltr, style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: AppColors.onPrimary)),
                    )
                  else
                    Text(shown, textDirection: TextDirection.ltr, style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: AppColors.onPrimary)),
                  const SizedBox(width: 8),
                  Text("د.ل".t, style: TextStyle(fontSize: 15, color: AppColors.onPrimary)),
                ],
              ),
              if (salary != null && !hidden) ...[
                const SizedBox(height: 6),
                _BalanceBeam(earnings: salary.totalEarnings, deductions: salary.totalDeductions, color: AppColors.onPrimary, fulcrum: AppColors.flare),
                const SizedBox(height: 6),
                Divider(height: 1, color: AppColors.onPrimary.withOpacity(0.28)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("خصومات {0} د.ل".tf([salary.totalDeductions.toStringAsFixed(0)]), style: TextStyle(fontSize: 13, color: AppColors.onPrimary)),
                    Text("إجمالي {0} د.ل".tf([salary.totalEarnings.toStringAsFixed(0)]), style: TextStyle(fontSize: 13, color: AppColors.onPrimary)),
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

/// ميزان صغير: الذراع تميل نحو الكفة الأثقل (الإيرادات)، ومحور البرتقالي في المنتصف.
class _BalanceBeam extends StatelessWidget {
  const _BalanceBeam({required this.earnings, required this.deductions, required this.color, required this.fulcrum});
  final double earnings;
  final double deductions;
  final Color color;
  final Color fulcrum;

  @override
  Widget build(BuildContext context) {
    final total = earnings + deductions;
    final tilt = total == 0 ? 0.0 : ((earnings - deductions) / total).clamp(0.0, 1.0);
    return SizedBox(
      height: 64,
      width: double.infinity,
      child: CustomPaint(painter: _BeamPainter(tilt: tilt, color: color, fulcrum: fulcrum)),
    );
  }
}

class _BeamPainter extends CustomPainter {
  _BeamPainter({required this.tilt, required this.color, required this.fulcrum});
  final double tilt;
  final Color color;
  final Color fulcrum;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final w = size.width;
    final cx = w / 2;
    final drop = 10 * tilt;
    // الإيرادات يمين (RTL) فتنخفض، الاستقطاعات يسار فترتفع
    final left = Offset(w * 0.1, 14 - drop);
    final right = Offset(w * 0.9, 14 + drop);
    canvas.drawLine(left, right, line);
    void pan(Offset p) {
      canvas.drawLine(p, Offset(p.dx - 11, p.dy + 24), line);
      canvas.drawLine(p, Offset(p.dx + 11, p.dy + 24), line);
      canvas.drawLine(Offset(p.dx - 16, p.dy + 24), Offset(p.dx + 16, p.dy + 24), line..strokeWidth = 3);
      line.strokeWidth = 2;
    }
    pan(left);
    pan(right);
    final tri = Path()
      ..moveTo(cx, 18)
      ..lineTo(cx - 9, 40)
      ..lineTo(cx + 9, 40)
      ..close();
    canvas.drawPath(tri, Paint()..color = fulcrum);
  }

  @override
  bool shouldRepaint(_BeamPainter old) => old.tilt != tilt || old.color != color || old.fulcrum != fulcrum;
}
