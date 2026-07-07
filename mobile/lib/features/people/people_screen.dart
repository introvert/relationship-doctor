import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/enums.dart';
import '../../core/theme.dart';
import '../../providers/data_providers.dart';
import '../../widgets/async_views.dart';
import '../../widgets/mend_card.dart';

class PeopleScreen extends ConsumerWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final people = ref.watch(peopleProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('People')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/person/new'),
        icon: const Icon(Icons.add),
        label: const Text('Add person'),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.refresh(peopleProvider.future),
        child: people.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) =>
              ErrorView(error: e, onRetry: () => ref.invalidate(peopleProvider)),
          data: (list) {
            final active = list.where((p) => !p.isArchived).toList();
            if (active.isEmpty) {
              return ListView(
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.18),
                  EmptyState(
                    icon: Icons.people_outline_rounded,
                    title: 'No people yet',
                    message:
                        'Add the people you message often so Mend can tailor its read to each relationship.',
                    action: FilledButton(
                      onPressed: () => context.push('/person/new'),
                      child: const Text('Add someone'),
                    ),
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(MendSpace.lg),
              itemCount: active.length,
              separatorBuilder: (_, __) =>
                  const SizedBox(height: MendSpace.md),
              itemBuilder: (context, i) {
                final p = active[i];
                return MendCard(
                  onTap: () => context.push('/person/${p.id}'),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor:
                            context.colors.primary.withOpacity(0.14),
                        child: Text(
                          _initials(p.displayName),
                          style: context.text.titleMedium
                              ?.copyWith(color: context.colors.primary),
                        ),
                      ),
                      const SizedBox(width: MendSpace.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.displayName,
                                style: context.text.titleMedium),
                            const SizedBox(height: 2),
                            Text(
                              p.relationshipLabel?.trim().isNotEmpty == true
                                  ? p.relationshipLabel!
                                  : RelationshipCategory.label(
                                      p.relationshipCategory),
                              style: context.text.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: context.inkSoft),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return '?';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return (parts.first[0] + parts.last[0]).toUpperCase();
}
