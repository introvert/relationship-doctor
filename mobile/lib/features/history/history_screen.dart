import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_exception.dart';
import '../../core/theme.dart';
import '../../models/session.dart';
import '../../providers/analyze_controller.dart';
import '../../providers/core_providers.dart';
import '../../providers/data_providers.dart';
import '../../widgets/async_views.dart';
import '../../widgets/mend_card.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(historyProvider.future),
        child: history.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) =>
              ErrorView(error: e, onRetry: () => ref.invalidate(historyProvider)),
          data: (sessions) {
            if (sessions.isEmpty) {
              return ListView(
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                  const EmptyState(
                    icon: Icons.history_rounded,
                    title: 'Nothing here yet',
                    message:
                        'Messages you analyze will show up here so you can revisit the advice.',
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(MendSpace.lg),
              itemCount: sessions.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: MendSpace.md),
              itemBuilder: (context, i) =>
                  _SessionTile(session: sessions[i]),
            );
          },
        ),
      ),
    );
  }
}

class _SessionTile extends ConsumerWidget {
  const _SessionTile({required this.session});

  final SessionSummary session;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    await ref.read(analyzeControllerProvider.notifier).loadSession(session.id);
    if (context.mounted) context.push('/output');
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this session?'),
        content: const Text('This removes the analysis permanently.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ref.read(sessionRepositoryProvider).delete(session.id);
      ref.invalidate(historyProvider);
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snippet = session.title?.trim().isNotEmpty == true
        ? session.title!
        : (session.summary ?? 'Message analysis');
    return MendCard(
      onTap: () => _open(context, ref),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (session.personDisplayName != null) ...[
                      Icon(Icons.person_outline_rounded,
                          size: 15, color: context.inkSoft),
                      const SizedBox(width: 4),
                      Text(session.personDisplayName!,
                          style: context.text.labelLarge
                              ?.copyWith(color: context.colors.primary)),
                      const SizedBox(width: 8),
                    ],
                    _StatusChip(status: session.status),
                  ],
                ),
                const SizedBox(height: MendSpace.sm),
                Text(
                  snippet,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyLarge,
                ),
                if (session.createdAt != null) ...[
                  const SizedBox(height: 6),
                  Text(_formatDate(session.createdAt!),
                      style: context.text.bodySmall
                          ?.copyWith(color: context.inkSoft)),
                ],
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.delete_outline_rounded, color: context.inkSoft),
            onPressed: () => _delete(context, ref),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});
  final String status;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: context.mutedSurface,
        borderRadius: BorderRadius.circular(MendRadius.pill),
      ),
      child: Text(
        status.replaceAll('_', ' '),
        style: context.text.labelSmall?.copyWith(color: context.inkSoft),
      ),
    );
  }
}

String _formatDate(DateTime date) {
  final local = date.toLocal();
  final now = DateTime.now();
  final diff = now.difference(local);
  if (diff.inMinutes < 1) return 'Just now';
  if (diff.inHours < 1) return '${diff.inMinutes}m ago';
  if (diff.inDays < 1) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
}
