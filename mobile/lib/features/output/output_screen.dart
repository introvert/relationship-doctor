import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_exception.dart';
import '../../core/theme.dart';
import '../../providers/analyze_controller.dart';
import '../../providers/core_providers.dart';
import '../../providers/data_providers.dart';
import '../../widgets/adjustment_row.dart';
import '../../widgets/buttons.dart';
import '../../widgets/do_not_send_banner.dart';
import '../../widgets/memory_suggestion_card.dart';
import '../../widgets/next_move_badge.dart';
import '../../widgets/quotable_card.dart';
import '../../widgets/section_header.dart';

class OutputScreen extends ConsumerStatefulWidget {
  const OutputScreen({super.key});

  @override
  ConsumerState<OutputScreen> createState() => _OutputScreenState();
}

class _OutputScreenState extends ConsumerState<OutputScreen> {
  bool _pushbackOpen = false;
  bool _feedbackGiven = false;
  String? _pendingAdjust;

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _copy(String outputId, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    try {
      await ref.read(outputRepositoryProvider).markCopied(outputId);
    } on ApiException {
      // Non-fatal: the copy already happened locally.
    }
    _toast('Copied — ready to paste.');
  }

  Future<void> _useThis(String outputId) async {
    try {
      await ref.read(outputRepositoryProvider).markSelected(outputId);
      _toast('Marked as the reply you\'ll use.');
    } on ApiException catch (e) {
      _toast(e.message);
    }
  }

  Future<void> _adjust(String type, String label) async {
    setState(() => _pendingAdjust = type);
    await ref.read(analyzeControllerProvider.notifier).adjust(type, label);
    if (mounted) setState(() => _pendingAdjust = null);
  }

  Future<void> _sendFeedback(int rating) async {
    final outputId = ref.read(analyzeControllerProvider).current?.outputId;
    if (outputId == null) return;
    setState(() => _feedbackGiven = true);
    try {
      await ref.read(outputRepositoryProvider).sendFeedback(
            outputId,
            rating: rating,
            feedbackCategory: rating >= 4 ? 'helpful' : 'not_helpful',
          );
      _toast('Thanks — this makes Mend sharper.');
    } on ApiException {
      // ignore
    }
  }

  Future<void> _approveMemory(String suggestionId, String content) async {
    try {
      await ref
          .read(memoryRepositoryProvider)
          .approveSuggestion(suggestionId, content: content);
      ref.invalidate(memoriesProvider);
      ref.read(analyzeControllerProvider.notifier).dismissMemorySuggestion();
      _toast('Saved to your memory.');
    } on ApiException catch (e) {
      _toast(e.message);
    }
  }

  Future<void> _rejectMemory(String suggestionId) async {
    try {
      await ref.read(memoryRepositoryProvider).rejectSuggestion(suggestionId);
    } on ApiException {
      // ignore
    }
    ref.read(analyzeControllerProvider.notifier).dismissMemorySuggestion();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(analyzeControllerProvider);
    final entry = state.current;

    return Scaffold(
      appBar: AppBar(
        title: const Text('The read'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () {
            ref.read(analyzeControllerProvider.notifier).reset();
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
        ),
      ),
      body: entry == null
          ? _buildPlaceholder(context, state)
          : _buildBody(context, state, entry),
    );
  }

  Widget _buildPlaceholder(BuildContext context, AnalyzeState state) {
    if (state.phase == AnalyzePhase.working) {
      return const Center(child: CircularProgressIndicator());
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MendSpace.xl),
        child: Text(
          state.errorMessage ?? 'No analysis to show.',
          textAlign: TextAlign.center,
          style: context.text.bodyLarge,
        ),
      ),
    );
  }

  Widget _buildBody(
      BuildContext context, AnalyzeState state, OutputEntry entry) {
    final o = entry.output;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
          MendSpace.lg, MendSpace.md, MendSpace.lg, MendSpace.xl),
      children: [
        if (o.shouldNotSend) ...[
          DoNotSendBanner(reason: o.doNotSendReason),
          const SizedBox(height: MendSpace.lg),
        ],

        // Here's the read
        Text("Here's the read", style: context.text.headlineSmall),
        const SizedBox(height: MendSpace.lg),

        if (o.hereIsTheRead.isNotEmpty) ...[
          const SectionHeader('You are trying to say'),
          Text(o.hereIsTheRead, style: context.text.bodyLarge),
          const SizedBox(height: MendSpace.lg),
        ],

        if (o.theyMayHear.isNotEmpty) ...[
          _TheyMayHearCard(text: o.theyMayHear),
          const SizedBox(height: MendSpace.lg),
        ],

        if (o.riskSummary.isNotEmpty) ...[
          const SectionHeader('The risk'),
          Text(o.riskSummary, style: context.text.bodyLarge),
          const SizedBox(height: MendSpace.lg),
        ],

        const SectionHeader('Best next move'),
        NextMoveBadge(move: o.recommendedNextMove),
        const SizedBox(height: MendSpace.lg),

        // Try this
        const SectionHeader('Try this'),
        QuotableCard(
          text: o.bestReply.isNotEmpty ? o.bestReply : 'No suggested reply.',
          footer: Row(
            children: [
              TextButton.icon(
                onPressed: o.bestReply.isEmpty
                    ? null
                    : () => _copy(entry.outputId, o.bestReply),
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('Copy'),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => _useThis(entry.outputId),
                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                label: const Text('Use this'),
              ),
            ],
          ),
        ),
        const SizedBox(height: MendSpace.lg),

        // Pushback
        if (o.pushbackReply != null && o.pushbackReply!.trim().isNotEmpty)
          _PushbackSection(
            reply: o.pushbackReply!,
            open: _pushbackOpen,
            onToggle: () => setState(() => _pushbackOpen = !_pushbackOpen),
            onCopy: () => _copy(entry.outputId, o.pushbackReply!),
          ),

        const SizedBox(height: MendSpace.md),

        // Adjust
        const SectionHeader('Adjust the tone'),
        AdjustmentRow(
          busy: state.adjusting,
          activeType: _pendingAdjust,
          onAdjust: _adjust,
        ),
        const SizedBox(height: MendSpace.md),

        if (state.history.isNotEmpty)
          _CompareHistory(
            history: state.history,
            onRestore: (e) =>
                ref.read(analyzeControllerProvider.notifier).restore(e),
          ),

        const SizedBox(height: MendSpace.lg),

        // Memory (value-first: only after output)
        if (state.memorySuggestion != null && !state.memoryHandled) ...[
          MemorySuggestionCard(
            suggestion: state.memorySuggestion!.content,
            onRemember: (content) =>
                _approveMemory(state.memorySuggestion!.id, content),
            onReject: () => _rejectMemory(state.memorySuggestion!.id),
          ),
          const SizedBox(height: MendSpace.lg),
        ],

        // Feedback
        _FeedbackRow(given: _feedbackGiven, onRate: _sendFeedback),
        const SizedBox(height: MendSpace.lg),

        // Outcome
        PrimaryButton(
          label: 'How did it go?',
          icon: Icons.insights_rounded,
          onPressed: () {
            final sid = state.sessionId;
            context.push(sid == null ? '/outcome' : '/outcome?sessionId=$sid');
          },
        ),
      ],
    );
  }
}

class _TheyMayHearCard extends StatelessWidget {
  const _TheyMayHearCard({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(MendSpace.md),
      decoration: BoxDecoration(
        color: context.alertBg,
        borderRadius: BorderRadius.circular(MendRadius.md),
        border: Border.all(color: MendColors.warn.withOpacity(0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.hearing_rounded,
                  size: 16, color: MendColors.warn),
              const SizedBox(width: 6),
              Text(
                'THEY MAY HEAR',
                style: context.text.labelSmall?.copyWith(
                  color: MendColors.warn,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
          const SizedBox(height: MendSpace.sm),
          Text(
            text,
            style: context.text.bodyLarge?.copyWith(
              color: context.isDark ? MendColors.inkDark : MendColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _PushbackSection extends StatelessWidget {
  const _PushbackSection({
    required this.reply,
    required this.open,
    required this.onToggle,
    required this.onCopy,
  });

  final String reply;
  final bool open;
  final VoidCallback onToggle;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.mutedSurface,
        borderRadius: BorderRadius.circular(MendRadius.md),
        border: Border.all(color: context.hairline),
      ),
      child: Column(
        children: [
          ListTile(
            onTap: onToggle,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(MendRadius.md),
            ),
            leading: Icon(Icons.reply_all_rounded, color: context.inkSoft),
            title: Text('If they push back', style: context.text.titleMedium),
            trailing: Icon(
              open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
            ),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  MendSpace.md, 0, MendSpace.md, MendSpace.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(reply, style: context.text.bodyLarge),
                  const SizedBox(height: MendSpace.sm),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: onCopy,
                      icon: const Icon(Icons.copy_rounded, size: 18),
                      label: const Text('Copy'),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CompareHistory extends StatelessWidget {
  const _CompareHistory({required this.history, required this.onRestore});

  final List<OutputEntry> history;
  final ValueChanged<OutputEntry> onRestore;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('Earlier versions'),
        for (final e in history)
          Padding(
            padding: const EdgeInsets.only(bottom: MendSpace.sm),
            child: Material(
              color: context.colors.surface,
              borderRadius: BorderRadius.circular(MendRadius.sm),
              child: InkWell(
                borderRadius: BorderRadius.circular(MendRadius.sm),
                onTap: () => onRestore(e),
                child: Container(
                  padding: const EdgeInsets.all(MendSpace.md),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(MendRadius.sm),
                    border: Border.all(color: context.hairline),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.history_rounded,
                          size: 18, color: context.inkSoft),
                      const SizedBox(width: MendSpace.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(e.label ?? 'Version',
                                style: context.text.labelLarge),
                            Text(
                              e.output.bestReply,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      Text('Restore',
                          style: context.text.labelLarge
                              ?.copyWith(color: context.colors.primary)),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _FeedbackRow extends StatelessWidget {
  const _FeedbackRow({required this.given, required this.onRate});

  final bool given;
  final ValueChanged<int> onRate;

  @override
  Widget build(BuildContext context) {
    if (given) {
      return Row(
        children: [
          Icon(Icons.favorite_rounded, size: 18, color: context.colors.primary),
          const SizedBox(width: 8),
          Text('Thanks for the feedback.', style: context.text.bodyMedium),
        ],
      );
    }
    return Row(
      children: [
        Text('Was this helpful?', style: context.text.titleMedium),
        const Spacer(),
        IconButton(
          onPressed: () => onRate(5),
          icon: const Icon(Icons.thumb_up_alt_outlined),
          color: context.inkSoft,
        ),
        IconButton(
          onPressed: () => onRate(1),
          icon: const Icon(Icons.thumb_down_alt_outlined),
          color: context.inkSoft,
        ),
      ],
    );
  }
}
