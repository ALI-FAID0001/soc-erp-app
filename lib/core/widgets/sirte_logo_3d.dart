import "dart:math" as math;
import "package:flutter/material.dart";

/// شعار شركة سرت بتأثير ثلاثي الأبعاد وحركة افتتاحية.
/// - [intro] true: يُرسم الشعار تدريجيًا عند الظهور.
/// - بعد الظهور يميل الشعار ويدور ببطء ويلمع.
class SirteLogo3D extends StatefulWidget {
  const SirteLogo3D({super.key, this.size = 210, this.intro = true, this.showTile = true});

  final double size;
  final bool intro;
  final bool showTile;

  @override
  State<SirteLogo3D> createState() => _SirteLogo3DState();
}

class _SirteLogo3DState extends State<SirteLogo3D> with TickerProviderStateMixin {
  late final AnimationController _intro;
  late final AnimationController _loop;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));
    _loop = AnimationController(vsync: this, duration: const Duration(seconds: 7));
    if (widget.intro) {
      _intro.forward();
    } else {
      _intro.value = 1;
    }
    _loop.repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduce = MediaQuery.of(context).disableAnimations;
    if (reduce != _reduceMotion) {
      _reduceMotion = reduce;
      if (reduce) {
        _loop.stop();
        _intro.value = 1;
      } else if (!_loop.isAnimating) {
        _loop.repeat();
      }
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;

    return AnimatedBuilder(
      animation: Listenable.merge([_intro, _loop]),
      builder: (context, _) {
        final v = _loop.value;
        final sway = _reduceMotion ? 0.0 : math.sin(v * 2 * math.pi);
        final nod = _reduceMotion ? 0.0 : math.cos(v * 2 * math.pi);
        final ry = sway * 0.42;
        final rx = 0.12 + nod * 0.06;
        final pulse = _reduceMotion ? 1.0 : 0.92 + 0.14 * (0.5 + 0.5 * math.sin(v * 4 * math.pi));
        final pop = Curves.easeOutBack.transform((_intro.value / 0.35).clamp(0.0, 1.0));
        final opacity = pop.clamp(0.0, 1.0);

        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              if (widget.showTile) ...[
                Positioned(
                  left: -size * 0.22,
                  right: -size * 0.22,
                  top: -size * 0.22,
                  bottom: -size * 0.22,
                  child: Transform.scale(
                    scale: pulse,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [const Color(0xFF4678FF).withOpacity(0.5 * opacity), Colors.transparent],
                          stops: const [0.0, 0.7],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Opacity(
                    opacity: opacity,
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0012)
                        ..rotateX(rx * 0.5)
                        ..rotateY(ry * 0.5),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(size * 0.25),
                          gradient: const LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: [Color(0x38FFFFFF), Color(0x14789FFF)],
                          ),
                          border: Border.all(color: const Color(0x47FFFFFF)),
                          boxShadow: const [BoxShadow(color: Color(0x99000000), blurRadius: 36, offset: Offset(0, 22), spreadRadius: -14)],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              Transform.scale(
                scale: 0.6 + 0.4 * pop,
                child: Opacity(
                  opacity: opacity,
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateX(rx)
                      ..rotateY(ry),
                    child: CustomPaint(
                      size: Size(size, size),
                      painter: _LogoPainter(progress: _intro.value, tiltX: rx, tiltY: ry, orbit: v),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter({required this.progress, required this.tiltX, required this.tiltY, required this.orbit});

  final double progress;
  final double tiltX;
  final double tiltY;
  final double orbit;

  static const int _layers = 9;

  static Path _ringPath() {
    return Path()
      ..moveTo(128, 150)
      ..cubicTo(100, 118, 40, 132, 38, 205)
      ..cubicTo(36, 276, 110, 301, 165, 297)
      ..cubicTo(235, 293, 291, 270, 289, 200)
      ..cubicTo(287, 150, 246, 117, 215, 138)
      ..cubicTo(205, 145, 198, 150, 192, 150);
  }

  static Path _towerPath() {
    const top = 16.0;
    const base = 150.0;
    double halfWidth(double y) => 3 + (y - top) / (base - top) * 33;

    final path = Path();
    path.moveTo(160 - halfWidth(top), top);
    path.lineTo(160 - halfWidth(base), base);
    path.moveTo(160 + halfWidth(top), top);
    path.lineTo(160 + halfWidth(base), base);
    path.moveTo(160, top - 4);
    path.lineTo(160, top + 6);

    final ys = <double>[];
    for (int i = 0; i <= 8; i++) {
      ys.add(top + 14 + i * ((base - top - 14) / 8));
    }
    for (int i = 0; i < ys.length; i++) {
      final y = ys[i];
      path.moveTo(160 - halfWidth(y), y);
      path.lineTo(160 + halfWidth(y), y);
      if (i < ys.length - 1) {
        final y2 = ys[i + 1];
        path.moveTo(160 - halfWidth(y), y);
        path.lineTo(160 + halfWidth(y2), y2);
        path.moveTo(160 + halfWidth(y), y);
        path.lineTo(160 - halfWidth(y2), y2);
      }
    }
    return path;
  }

  double _segment(double from, double to, Curve curve) {
    return curve.transform(((progress - from) / (to - from)).clamp(0.0, 1.0));
  }

  void _strokePartial(Canvas canvas, Path path, Paint paint, double fraction, Offset offset) {
    if (fraction <= 0) return;
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * fraction), paint);
    }
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 320, size.height / 320);

    final ring = _ringPath();
    final tower = _towerPath();
    final ringProgress = _segment(0.0, 0.55, Curves.easeInOut);
    final towerProgress = _segment(0.3, 0.8, Curves.easeOut);
    final textProgress = _segment(0.6, 1.0, Curves.easeOut);

    // سماكة الشعار: طبقات داكنة خلف الحلقة تتحرك مع الميلان.
    for (int i = _layers; i >= 1; i--) {
      final color = HSLColor.fromAHSL(1, 225, 0.7, (0.34 - i * 0.022).clamp(0.05, 0.5)).toColor();
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 22
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color;
      _strokePartial(canvas, ring, paint, ringProgress, Offset(-tiltY * i * 3.2, i * 0.9 + tiltX * i * 2));
    }

    const full = Rect.fromLTWH(0, 0, 320, 320);

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF8FB4FF), Color(0xFF2F5BE8), Color(0xFF1A2F9A)],
        stops: [0.0, 0.45, 1.0],
      ).createShader(full);
    _strokePartial(canvas, ring, ringPaint, ringProgress, Offset.zero);

    final highlight = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..color = const Color(0x8CFFFFFF);
    _strokePartial(canvas, ring, highlight, ringProgress, const Offset(-4, -5));

    // البرج
    final towerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFCFE0FF), Color(0xFF3A63E6)],
      ).createShader(const Rect.fromLTWH(100, 10, 120, 150));
    _strokePartial(canvas, tower, towerPaint, towerProgress, Offset(-tiltY * _layers * 2.2, tiltX * _layers * 1.2));

    // كلمة سرت
    if (textProgress > 0) {
      final textOffset = Offset(-tiltY * _layers * 3.6, tiltX * _layers * 1.8 + (1 - textProgress) * 18);
      canvas.saveLayer(full, Paint()..color = Color.fromRGBO(255, 255, 255, textProgress));
      canvas.translate(textOffset.dx, textOffset.dy);

      final outline = TextPainter(
        text: TextSpan(
          text: "سرت",
          style: TextStyle(
            fontSize: 84,
            fontWeight: FontWeight.w900,
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 5
              ..strokeJoin = StrokeJoin.round
              ..color = const Color(0xFF5A0A14),
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();

      final fill = TextPainter(
        text: TextSpan(
          text: "سرت",
          style: TextStyle(
            fontSize: 84,
            fontWeight: FontWeight.w900,
            foreground: Paint()
              ..shader = const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFF6B78), Color(0xFFD12A3B), Color(0xFF8E1220)],
                stops: [0.0, 0.55, 1.0],
              ).createShader(const Rect.fromLTWH(60, 170, 200, 100)),
          ),
        ),
        textDirection: TextDirection.rtl,
      )..layout();

      final baseline = fill.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      final pos = Offset(163 - fill.width / 2, 250 - baseline);
      outline.paint(canvas, pos);
      fill.paint(canvas, pos);
      canvas.restore();
    }

    // نقاط مضيئة تدور حول الشعار
    if (progress > 0.85) {
      final alpha = ((progress - 0.85) / 0.15).clamp(0.0, 1.0);
      final dotPaint = Paint()
        ..color = Color.fromRGBO(156, 196, 255, alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
      for (int k = 0; k < 3; k++) {
        final a = orbit * 2 * math.pi + k * 2.1;
        final dx = 160 + 150 * math.cos(a);
        final dy = 200 + 58 * math.sin(a);
        canvas.drawCircle(Offset(dx, dy), k == 0 ? 3.6 : 2.4, dotPaint);
      }
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LogoPainter oldDelegate) => true;
}
