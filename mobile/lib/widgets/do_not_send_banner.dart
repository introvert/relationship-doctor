import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Prominent, soft-alert banner shown at the top of the output when
/// `should_not_send` is true. Amber, attention-getting, but not alarming.
class DoNotSendBanner extends StatelessWidget {
  const DoNotSendBanner({super.key, this.reason});

  final String? reason;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(MendSpace.md),
      decoration: BoxDecoration(
        color: context.alertBg,
        borderRadius: BorderRadius.circular(MendRadius.md),
        border: Border.all(color: MendColors.alert.withOpacity(0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.pause_circle_outline_rounded,
              color: MendColors.alert, size: 26),
          const SizedBox(width: MendSpace.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "I wouldn't send this yet",
                  style: context.text.titleMedium?.copyWith(
                    color: context.isDark ? MendColors.inkDark : MendColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (reason != null && reason!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    reason!.trim(),
                    style: context.text.bodyMedium?.copyWith(
                      color:
                          context.isDark ? MendColors.inkDark : MendColors.ink,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
