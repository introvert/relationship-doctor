import 'package:flutter/material.dart';

import '../core/enums.dart';
import '../core/theme.dart';

/// Selectable chips for the goal selector. [options] defaults to all 7 goals.
class GoalChips extends StatelessWidget {
  const GoalChips({
    super.key,
    required this.selected,
    required this.onSelected,
    this.options,
  });

  final String? selected;
  final ValueChanged<String> onSelected;
  final List<String>? options;

  @override
  Widget build(BuildContext context) {
    final goals =
        (options == null || options!.isEmpty) ? Goal.values : options!;
    return Wrap(
      spacing: MendSpace.sm,
      runSpacing: MendSpace.sm,
      children: [
        for (final goal in goals)
          ChoiceChip(
            label: Text(Goal.label(goal)),
            selected: selected == goal,
            onSelected: (_) => onSelected(goal),
            showCheckmark: false,
            labelStyle: context.text.labelLarge?.copyWith(
              color: selected == goal
                  ? context.colors.primary
                  : context.colors.onSurface,
              fontWeight:
                  selected == goal ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
      ],
    );
  }
}
