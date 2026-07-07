import 'package:flutter/material.dart';

import '../core/enums.dart';
import '../core/theme.dart';

/// A labelled badge + description for the recommended next move.
class NextMoveBadge extends StatelessWidget {
  const NextMoveBadge({super.key, required this.move});

  final String move;

  IconData get _icon {
    switch (move) {
      case 'pause':
        return Icons.pause_circle_outline_rounded;
      case 'clarify':
        return Icons.help_outline_rounded;
      case 'apologize':
        return Icons.favorite_border_rounded;
      case 'set_boundary':
        return Icons.shield_outlined;
      case 'de_escalate':
        return Icons.spa_outlined;
      case 'ask_accountability':
        return Icons.balance_outlined;
      case 'move_to_live_conversation':
        return Icons.record_voice_over_outlined;
      case 'document':
        return Icons.description_outlined;
      case 'do_not_engage':
        return Icons.do_not_disturb_on_outlined;
      case 'seek_support':
        return Icons.groups_outlined;
      case 'reply':
      default:
        return Icons.send_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final primary = context.colors.primary;
    return Container(
      padding: const EdgeInsets.all(MendSpace.md),
      decoration: BoxDecoration(
        color: primary.withOpacity(context.isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(MendRadius.md),
        border: Border.all(color: primary.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: primary, shape: BoxShape.circle),
            child: Icon(_icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: MendSpace.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  NextMove.label(move),
                  style: context.text.titleMedium?.copyWith(color: primary),
                ),
                const SizedBox(height: 2),
                Text(NextMove.description(move), style: context.text.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
