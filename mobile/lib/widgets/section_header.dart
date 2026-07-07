import 'package:flutter/material.dart';

import '../core/theme.dart';

/// A small, muted label that introduces a section of the output.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.icon, this.trailing});

  final String title;
  final IconData? icon;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MendSpace.sm),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: context.inkSoft),
            const SizedBox(width: 6),
          ],
          Text(
            title.toUpperCase(),
            style: context.text.labelSmall?.copyWith(
              color: context.inkSoft,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
          if (trailing != null) ...[const Spacer(), trailing!],
        ],
      ),
    );
  }
}
