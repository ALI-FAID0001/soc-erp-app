import "package:flutter/material.dart";
import "../constants/app_colors.dart";

/// خلفية متدرجة لكل التطبيق (داكنة أو فاتحة) مع بقع ضوئية ناعمة.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.isDark;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: _Decor(dark: dark)),
        child,
      ],
    );
  }
}

class _Decor extends StatelessWidget {
  const _Decor({required this.dark});
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: dark
                  ? const [Color(0xFF0E2266), Color(0xFF081030), Color(0xFF150B3A)]
                  : const [Color(0xFFD9E7FF), Color(0xFFF1F6FF), Color(0xFFE9E2FF)],
              stops: const [0.0, 0.55, 1.0],
            ),
          ),
        ),
        Positioned(top: -140, right: -110, child: _Blob(color: const Color(0xFF3FB6FF), size: 380, opacity: dark ? 0.38 : 0.35)),
        Positioned(top: 300, left: -170, child: _Blob(color: const Color(0xFF2F5BE8), size: 420, opacity: dark ? 0.34 : 0.22)),
        Positioned(bottom: -150, right: -100, child: _Blob(color: const Color(0xFFE0394A), size: 360, opacity: dark ? 0.20 : 0.14)),
      ],
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.color, required this.size, required this.opacity});
  final Color color;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color.withOpacity(opacity), color.withOpacity(0)]),
        ),
      ),
    );
  }
}
