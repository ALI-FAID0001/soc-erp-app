import "package:flutter/material.dart";

/// خلفية متدرجة لكل التطبيق: تدرج أزرق عميق مع بقع ضوئية ناعمة (سماوي، أزرق، ولمسة أحمر سرت).
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF0E2266), Color(0xFF081030), Color(0xFF150B3A)],
              stops: [0.0, 0.55, 1.0],
            ),
          ),
        ),
        const Positioned(top: -140, right: -110, child: _Blob(color: Color(0xFF3FB6FF), size: 380, opacity: 0.38)),
        const Positioned(top: 300, left: -170, child: _Blob(color: Color(0xFF2F5BE8), size: 420, opacity: 0.34)),
        const Positioned(bottom: -150, right: -100, child: _Blob(color: Color(0xFFE0394A), size: 360, opacity: 0.20)),
        child,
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
