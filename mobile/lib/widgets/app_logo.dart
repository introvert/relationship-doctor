import 'package:flutter/material.dart';

import '../core/theme.dart';

/// A small "seam" mark for Mend — two halves brought together.
class MendMark extends StatelessWidget {
  const MendMark({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [context.colors.primary, context.colors.primary.withOpacity(0.75)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.healing_rounded,
        color: Colors.white,
        size: size * 0.56,
      ),
    );
  }
}

class MendWordmark extends StatelessWidget {
  const MendWordmark({super.key, this.showTagline = false});

  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MendMark(size: 34),
            const SizedBox(width: 10),
            Text(
              'Mend',
              style: context.text.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        if (showTagline) ...[
          const SizedBox(height: 6),
          Text(
            'Before you send it, make it better.',
            style: context.text.bodyMedium,
          ),
        ],
      ],
    );
  }
}
