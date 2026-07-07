import 'package:flutter/material.dart';

import '../core/theme.dart';

/// A soft, rounded surface card used throughout the app.
class MendCard extends StatelessWidget {
  const MendCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(MendSpace.md),
    this.color,
    this.borderColor,
    this.onTap,
    this.radius = MendRadius.md,
    this.elevated = true,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final Color? borderColor;
  final VoidCallback? onTap;
  final double radius;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final bg = color ?? context.colors.surface;
    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor ?? context.hairline),
        boxShadow: elevated ? mendCardShadow(context.isDark) : null,
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: content,
      ),
    );
  }
}
