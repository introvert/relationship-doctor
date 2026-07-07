import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_exception.dart';
import '../../core/theme.dart';
import '../../models/memory.dart';
import '../../providers/core_providers.dart';
import '../../providers/data_providers.dart';
import '../../widgets/async_views.dart';
import '../../widgets/buttons.dart';
import '../../widgets/mend_card.dart';
import '../../widgets/section_header.dart';

class MemoryDetailScreen extends ConsumerStatefulWidget {
  const MemoryDetailScreen({super.key, required this.memoryId});

  final String memoryId;

  @override
  ConsumerState<MemoryDetailScreen> createState() =>
      _MemoryDetailScreenState();
}

class _MemoryDetailScreenState extends ConsumerState<MemoryDetailScreen> {
  final _controller = TextEditingController();
  Memory? _memory;
  bool _loading = true;
  bool _editing = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final m = await ref.read(memoryRepositoryProvider).get(widget.memoryId);
      if (!mounted) return;
      setState(() {
        _memory = m;
        _controller.text = m.content;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final updated = await ref
          .read(memoryRepositoryProvider)
          .update(widget.memoryId, {'content': _controller.text.trim()});
      ref.invalidate(memoriesProvider);
      if (mounted) {
        setState(() {
          _memory = updated;
          _editing = false;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this memory?'),
        content: const Text('Mend will no longer use it in future advice.'),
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
      await ref.read(memoryRepositoryProvider).delete(widget.memoryId);
      ref.invalidate(memoriesProvider);
      if (mounted) context.pop();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Memory'),
        actions: [
          if (_memory != null && !_editing)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => setState(() => _editing = true),
            ),
          if (_memory != null)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _delete,
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _memory == null
              ? ErrorView(error: _error ?? 'Not found', onRetry: _load)
              : ListView(
                  padding: const EdgeInsets.all(MendSpace.lg),
                  children: [
                    const SectionHeader('Memory'),
                    if (_editing)
                      Column(
                        children: [
                          TextField(
                            controller: _controller,
                            minLines: 3,
                            maxLines: 8,
                            autofocus: true,
                          ),
                          const SizedBox(height: MendSpace.md),
                          Row(
                            children: [
                              Expanded(
                                child: PrimaryButton(
                                  label: 'Save',
                                  loading: _saving,
                                  onPressed: _save,
                                ),
                              ),
                              const SizedBox(width: MendSpace.sm),
                              SizedBox(
                                width: 120,
                                child: SecondaryButton(
                                  label: 'Cancel',
                                  onPressed: () {
                                    _controller.text = _memory!.content;
                                    setState(() => _editing = false);
                                  },
                                ),
                              ),
                            ],
                          ),
                        ],
                      )
                    else
                      MendCard(
                        child: Text(_memory!.content,
                            style: context.text.bodyLarge),
                      ),
                    if (_error != null && _editing) ...[
                      const SizedBox(height: MendSpace.sm),
                      Text(_error!,
                          style: context.text.bodyMedium
                              ?.copyWith(color: context.colors.error)),
                    ],
                    const SizedBox(height: MendSpace.lg),
                    const SectionHeader('Where it was used'),
                    _UsageList(memoryId: widget.memoryId),
                  ],
                ),
    );
  }
}

class _UsageList extends ConsumerWidget {
  const _UsageList({required this.memoryId});
  final String memoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final usage = ref.watch(memoryUsageProvider(memoryId));
    return usage.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(MendSpace.md),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => ErrorView(
        error: e,
        onRetry: () => ref.invalidate(memoryUsageProvider(memoryId)),
      ),
      data: (usages) {
        if (usages.isEmpty) {
          return MendCard(
            elevated: false,
            color: context.mutedSurface,
            child: Text(
              'This memory hasn\'t shaped any advice yet.',
              style: context.text.bodyMedium,
            ),
          );
        }
        return Column(
          children: [
            for (final u in usages)
              Padding(
                padding: const EdgeInsets.only(bottom: MendSpace.sm),
                child: MendCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(u.sessionTitle ?? 'A conversation',
                          style: context.text.titleMedium),
                      if (u.usageReason != null) ...[
                        const SizedBox(height: 4),
                        Text(u.usageReason!, style: context.text.bodyMedium),
                      ],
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
