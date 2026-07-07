import 'package:flutter/material.dart';

import '../core/enums.dart';
import '../core/theme.dart';

/// Horizontal wrap of adjustment pills. Tapping one triggers [onAdjust] with
/// the raw adjustment_type and its friendly label.
class AdjustmentRow extends StatelessWidget {
  const AdjustmentRow({
    super.key,
    required this.onAdjust,
    this.busy = false,
    this.activeType,
  });

  final void Function(String type, String label) onAdjust;
  final bool busy;
  final String? activeType;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: MendSpace.sm,
      runSpacing: MendSpace.sm,
      children: [
        for (final type in AdjustmentType.values)
          _Pill(
            label: AdjustmentType.label(type),
            loading: busy && activeType == type,
            enabled: !busy,
            onTap: () => onAdjust(type, AdjustmentType.label(type)),
          ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.onTap,
    required this.enabled,
    required this.loading,
  });

  final String label;
  final VoidCallback onTap;
  final bool enabled;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.mutedSurface,
      borderRadius: BorderRadius.circular(MendRadius.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(MendRadius.pill),
        onTap: enabled ? onTap : null,
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MendRadius.pill),
            border: Border.all(color: context.hairline),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading) ...[
                SizedBox(
                  width: 13,
                  height: 13,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor:
                        AlwaysStoppedAnimation(context.colors.primary),
                  ),
                ),
                const SizedBox(width: 8),
              ] else ...[
                Icon(Icons.tune_rounded, size: 15, color: context.inkSoft),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: context.text.labelLarge?.copyWith(
                  color: enabled ? context.colors.onSurface : context.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
