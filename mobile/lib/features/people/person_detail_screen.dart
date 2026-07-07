import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_exception.dart';
import '../../core/enums.dart';
import '../../core/theme.dart';
import '../../models/person.dart';
import '../../providers/core_providers.dart';
import '../../providers/data_providers.dart';
import '../../widgets/async_views.dart';
import '../../widgets/mend_card.dart';
import '../../widgets/section_header.dart';

class PersonDetailScreen extends ConsumerWidget {
  const PersonDetailScreen({super.key, required this.personId});

  final String personId;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this person?'),
        content: const Text(
            'Their profile will be removed. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ref.read(peopleRepositoryProvider).delete(personId);
      ref.invalidate(peopleProvider);
      if (context.mounted) context.pop();
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final peopleAsync = ref.watch(peopleProvider);
    Person? person;
    final list = peopleAsync.asData?.value;
    if (list != null) {
      for (final p in list) {
        if (p.id == personId) {
          person = p;
          break;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(person?.displayName ?? 'Person'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push('/person/$personId/edit'),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _delete(context, ref),
          ),
        ],
      ),
      body: person == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(MendSpace.lg),
              children: [
                MendCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        person.relationshipLabel?.trim().isNotEmpty == true
                            ? person.relationshipLabel!
                            : RelationshipCategory.label(
                                person.relationshipCategory),
                        style: context.text.titleMedium
                            ?.copyWith(color: context.colors.primary),
                      ),
                      if (person.notes?.trim().isNotEmpty == true) ...[
                        const SizedBox(height: MendSpace.sm),
                        Text(person.notes!, style: context.text.bodyLarge),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: MendSpace.lg),
                const SectionHeader('Memories'),
                _MemoriesList(personId: personId),
              ],
            ),
    );
  }
}

class _MemoriesList extends ConsumerWidget {
  const _MemoriesList({required this.personId});
  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final memories = ref.watch(personMemoriesProvider(personId));
    return memories.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(MendSpace.lg),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => ErrorView(
        error: e,
        onRetry: () => ref.invalidate(personMemoriesProvider(personId)),
      ),
      data: (list) {
        if (list.isEmpty) {
          return MendCard(
            elevated: false,
            color: context.mutedSurface,
            child: Text(
              'No memories yet. As you analyze messages about this person, Mend will suggest things worth remembering.',
              style: context.text.bodyMedium,
            ),
          );
        }
        return Column(
          children: [
            for (final m in list)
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
                        child: Text(m.content, style: context.text.bodyLarge),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
