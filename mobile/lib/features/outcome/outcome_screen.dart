import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_exception.dart';
import '../../core/enums.dart';
import '../../core/theme.dart';
import '../../models/outcome.dart';
import '../../providers/analyze_controller.dart';
import '../../providers/core_providers.dart';
import '../../providers/data_providers.dart';
import '../../widgets/buttons.dart';
import '../../widgets/section_header.dart';

class OutcomeScreen extends ConsumerStatefulWidget {
  const OutcomeScreen({super.key, this.sessionId});

  final String? sessionId;

  @override
  ConsumerState<OutcomeScreen> createState() => _OutcomeScreenState();
}

class _OutcomeScreenState extends ConsumerState<OutcomeScreen> {
  final _noteController = TextEditingController();
  String? _status;
  int? _rating;
  bool? _didSend;
  bool _saving = false;
  String? _error;

  String? get _sessionId =>
      widget.sessionId ?? ref.read(analyzeControllerProvider).sessionId;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    final sid = _sessionId;
    if (sid == null) return;
    try {
      final existing = await ref.read(sessionRepositoryProvider).getOutcome(sid);
      if (existing != null && mounted) {
        setState(() {
          _status = existing.outcomeStatus;
          _rating = existing.userRating;
          _didSend = existing.didSend;
          if (existing.userNote != null) {
            _noteController.text = existing.userNote!;
          }
        });
      }
    } on ApiException {
      // No existing outcome — that's fine.
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final sid = _sessionId;
    if (sid == null) {
      setState(() => _error = 'No session to attach this outcome to.');
      return;
    }
    if (_status == null) {
      setState(() => _error = 'Pick how it went.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final outcome = Outcome(
      outputId: ref.read(analyzeControllerProvider).current?.outputId,
      outcomeStatus: _status!,
      userRating: _rating,
      userNote: _noteController.text.trim(),
      didSend: _didSend,
    );
    try {
      await ref.read(sessionRepositoryProvider).saveOutcome(sid, outcome);
      ref.invalidate(historyProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Outcome saved. Thank you.')),
        );
        context.pop();
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('How did it go?')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(MendSpace.lg),
          children: [
            Text(
              'A quick note helps Mend learn what actually works for you.',
              style: context.text.bodyLarge?.copyWith(color: context.inkSoft),
            ),
            const SizedBox(height: MendSpace.lg),
            const SectionHeader('The outcome'),
            Wrap(
              spacing: MendSpace.sm,
              runSpacing: MendSpace.sm,
              children: [
                for (final s in OutcomeStatus.values)
                  ChoiceChip(
                    label: Text(OutcomeStatus.label(s)),
                    selected: _status == s,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _status = s),
                  ),
              ],
            ),
            const SizedBox(height: MendSpace.lg),
            const SectionHeader('Did you send it?'),
            Row(
              children: [
                _YesNo(
                  label: 'Yes',
                  selected: _didSend == true,
                  onTap: () => setState(() => _didSend = true),
                ),
                const SizedBox(width: MendSpace.sm),
                _YesNo(
                  label: 'No',
                  selected: _didSend == false,
                  onTap: () => setState(() => _didSend = false),
                ),
              ],
            ),
            const SizedBox(height: MendSpace.lg),
            const SectionHeader('Rate the advice'),
            Row(
              children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    onPressed: () => setState(() => _rating = i),
                    icon: Icon(
                      (_rating ?? 0) >= i
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: context.colors.primary,
                      size: 30,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: MendSpace.md),
            const SectionHeader('Anything you want to remember?'),
            TextField(
              controller: _noteController,
              minLines: 3,
              maxLines: 6,
              decoration: const InputDecoration(
                hintText: 'Optional note about how it played out…',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: MendSpace.md),
              Text(_error!,
                  style: context.text.bodyMedium
                      ?.copyWith(color: context.colors.error)),
            ],
            const SizedBox(height: MendSpace.lg),
            PrimaryButton(label: 'Save', loading: _saving, onPressed: _save),
          ],
        ),
      ),
    );
  }
}

class _YesNo extends StatelessWidget {
  const _YesNo({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor:
              selected ? context.colors.primary.withOpacity(0.12) : null,
          side: BorderSide(
            color: selected ? context.colors.primary : context.hairline,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? context.colors.primary : context.colors.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
