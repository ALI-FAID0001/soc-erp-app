import "package:flutter/material.dart";
import "../constants/app_colors.dart";

/// خلفية مسطحة بلون ورق المكتب (أو الليل) — بلا تدرجات ولا بقع.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(color: AppColors.background, child: child);
  }
}
