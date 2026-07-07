import 'package:flutter/material.dart';

import '../core/theme.dart';

/// A quotable reply card — the copy-able suggested message.
class QuotableCard extends StatelessWidget {
  const QuotableCard({
    super.key,
    required this.text,
    this.footer,
    this.highlight = true,
  });

  final String text;
  final Widget? footer;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final borderColor = highlight
        ? context.colors.primary.withOpacity(0.35)
        : context.hairline;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(MendRadius.md),
        border: Border.all(color: borderColor),
        boxShadow: mendCardShadow(context.isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                MendSpace.md, MendSpace.md, MendSpace.md, MendSpace.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.format_quote_rounded,
                    color: context.colors.primary, size: 22),
                const SizedBox(width: MendSpace.sm),
                Expanded(
                  child: SelectableText(
                    text,
                    style: context.text.bodyLarge?.copyWith(
                      height: 1.45,
                      fontSize: 16.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (footer != null) ...[
            Divider(height: 1, color: context.hairline),
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: MendSpace.sm, vertical: MendSpace.xs),
              child: footer,
            ),
          ],
        ],
      ),
    );
  }
}
