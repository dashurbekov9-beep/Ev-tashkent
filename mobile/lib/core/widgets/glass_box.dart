import 'dart:ui';
import 'package:flutter/material.dart';

class GlassBox extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final Color? tint;
  final double blur;

  const GlassBox({
    super.key,
    required this.child,
    this.borderRadius = 20,
    this.tint,
    this.blur = 28,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gradientColors = tint != null
        ? [
            tint!.withValues(alpha: 0.56),
            tint!.withValues(alpha: 0.28),
            tint!.withValues(alpha: 0.44),
          ]
        : isDark
            ? [
                Colors.white.withValues(alpha: 0.14),
                const Color(0xFF141416).withValues(alpha: 0.24),
                Colors.white.withValues(alpha: 0.06),
              ]
            : [
                Colors.white.withValues(alpha: 0.36),
                Colors.white.withValues(alpha: 0.12),
                Colors.white.withValues(alpha: 0.24),
              ];

    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.26)
        : Colors.white.withValues(alpha: 0.85);

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: borderColor, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.08),
                blurRadius: 22,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}