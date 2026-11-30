import "dart:io";
import "package:flutter/material.dart";
import "../../core/constants/app_colors.dart";

/// صورة المستخدم: تعرض الصورة المحفوظة محليًا، وإلا أيقونة افتراضية.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.path, required this.radius});
  final String? path;
  final double radius;

  @override
  Widget build(BuildContext context) {
    ImageProvider? image;
    final p = path;
    if (p != null && p.isNotEmpty) {
      try {
        final f = File(p);
        if (f.existsSync()) image = FileImage(f);
      } catch (_) {}
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.surfaceLight,
      backgroundImage: image,
      child: image == null ? Icon(Icons.person, size: radius * 1.1, color: AppColors.textSecondary) : null,
    );
  }
}
