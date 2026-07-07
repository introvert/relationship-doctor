import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'section_header.dart';

/// Value-first memory prompt shown at the bottom of the output. Lets the user
/// Remember (approve), Edit the text before saving, or say No (reject).
class MemorySuggestionCard extends StatefulWidget {
  const MemorySuggestionCard({
    super.key,
    required this.suggestion,
    required this.onRemember,
    required this.onReject,
  });

  final String suggestion;
  final Future<void> Function(String content) onRemember;
  final Future<void> Function() onReject;

  @override
  State<MemorySuggestionCard> createState() => _MemorySuggestionCardState();
}

class _MemorySuggestionCardState extends State<MemorySuggestionCard> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.suggestion);
  bool _editing = false;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(MendSpace.md),
      decoration: BoxDecoration(
        color: context.mutedSurface,
        borderRadius: BorderRadius.circular(MendRadius.md),
        border: Border.all(color: context.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader('Worth remembering?',
              icon: Icons.bookmark_border_rounded),
          const SizedBox(height: 4),
          Text(
            'Approved memories are durable and help Mend give you sharper advice next time. Raw messages are never kept.',
            style: context.text.bodyMedium,
          ),
          const SizedBox(height: MendSpace.md),
          if (_editing)
            TextField(
              controller: _controller,
              maxLines: null,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Memory text'),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(MendSpace.md),
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(MendRadius.sm),
                border: Border.all(color: context.hairline),
              ),
              child: Text(_controller.text, style: context.text.bodyLarge),
            ),
          const SizedBox(height: MendSpace.md),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: _busy
                      ? null
                      : () => _run(() => widget.onRemember(_controller.text.trim())),
                  style: FilledButton.styleFrom(
                    backgroundColor: context.colors.primary,
                    minimumSize: const Size.fromHeight(46),
                  ),
                  child: _busy
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation(Colors.white)),
                        )
                      : const Text('Remember'),
                ),
              ),
              const SizedBox(width: MendSpace.sm),
              OutlinedButton(
                onPressed:
                    _busy ? null : () => setState(() => _editing = !_editing),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(64, 46),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                ),
                child: Text(_editing ? 'Done' : 'Edit'),
              ),
              const SizedBox(width: MendSpace.sm),
              TextButton(
                onPressed: _busy ? null : () => _run(widget.onReject),
                child: const Text('No'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
