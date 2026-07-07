import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../models/memory.dart';
import '../../providers/data_providers.dart';
import '../../widgets/async_views.dart';
import '../../widgets/mend_card.dart';
import '../../widgets/section_header.dart';

class MemoriesScreen extends ConsumerWidget {
  const MemoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memories = ref.watch(memoriesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Memory')),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(memoriesProvider.future),
        child: memories.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorView(
              error: e, onRetry: () => ref.invalidate(memoriesProvider)),
          data: (list) {
            final active =
                list.where((m) => m.status != 'archived').toList();
            if (active.isEmpty) {
              return ListView(
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.18),
                  const EmptyState(
                    icon: Icons.bookmark_border_rounded,
                    title: 'No memories yet',
                    message:
                        'After an analysis, Mend may suggest something worth remembering. Approve it and it lives here — durable and private.',
                  ),
                ],
              );
            }
            final groups = _groupByPerson(active);
            return ListView(
              padding: const EdgeInsets.all(MendSpace.lg),
              children: [
                Text(
                  'Approved memories are durable and used to sharpen future advice. You can edit or delete any of them.',
                  style:
                      context.text.bodyMedium?.copyWith(color: context.inkSoft),
                ),
                const SizedBox(height: MendSpace.lg),
                for (final entry in groups.entries) ...[
                  SectionHeader(entry.key),
                  for (final m in entry.value)
                    Padding(
                      padding: const EdgeInsets.only(bottom: MendSpace.sm),
                      child: MendCard(
                        onTap: () => context.push('/memory/${m.id}'),
                        child: Row(
                          children: [
                            Icon(Icons.bookmark_rounded,
                                size: 18, color: context.colors.primary),
                            const SizedBox(width: MendSpace.sm),
                            Expanded(
                              child: Text(m.content,
                                  style: context.text.bodyLarge),
                            ),
                            Icon(Icons.chevron_right_rounded,
                                color: context.inkSoft),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: MendSpace.md),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Map<String, List<Memory>> _groupByPerson(List<Memory> memories) {
    final map = <String, List<Memory>>{};
    for (final m in memories) {
      final key = (m.personDisplayName?.trim().isNotEmpty == true)
          ? m.personDisplayName!
          : 'General';
      map.putIfAbsent(key, () => []).add(m);
    }
    return map;
  }
}
