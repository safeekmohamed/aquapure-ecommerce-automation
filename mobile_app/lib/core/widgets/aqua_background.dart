import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Crisp off-white / dark slate scaffold background for commercial screens.
class AquaBackground extends StatelessWidget {
  final Widget child;

  const AquaBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? AppTheme.darkBgStart : AppTheme.lightBg,
      child: child,
    );
  }
}
