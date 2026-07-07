import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_exception.dart';
import '../../core/enums.dart';
import '../../core/theme.dart';
import '../../providers/core_providers.dart';
import '../../providers/data_providers.dart';
import '../../widgets/buttons.dart';
import '../../widgets/section_header.dart';

/// Add (personId == null) or edit an existing person.
class PersonEditScreen extends ConsumerStatefulWidget {
  const PersonEditScreen({super.key, this.personId});

  final String? personId;

  @override
  ConsumerState<PersonEditScreen> createState() => _PersonEditScreenState();
}

class _PersonEditScreenState extends ConsumerState<PersonEditScreen> {
  final _nameController = TextEditingController();
  final _labelController = TextEditingController();
  final _notesController = TextEditingController();
  String _category = 'friend';
  bool _saving = false;
  bool _loading = false;
  String? _error;

  bool get _isEdit => widget.personId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final p = await ref.read(peopleRepositoryProvider).get(widget.personId!);
      if (!mounted) return;
      setState(() {
        _nameController.text = p.displayName;
        _labelController.text = p.relationshipLabel ?? '';
        _notesController.text = p.notes ?? '';
        _category = p.relationshipCategory;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _labelController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty) {
      setState(() => _error = 'A name is required.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final repo = ref.read(peopleRepositoryProvider);
    try {
      if (_isEdit) {
        await repo.update(widget.personId!, {
          'display_name': _nameController.text.trim(),
          'relationship_category': _category,
          'relationship_label': _labelController.text.trim(),
          'notes': _notesController.text.trim(),
        });
      } else {
        await repo.create(
          displayName: _nameController.text.trim(),
          relationshipCategory: _category,
          relationshipLabel: _labelController.text.trim(),
          notes: _notesController.text.trim(),
        );
      }
      ref.invalidate(peopleProvider);
      if (mounted) context.pop();
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit person' : 'Add person')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(MendSpace.lg),
                children: [
                  const SectionHeader('Name'),
                  TextField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration:
                        const InputDecoration(hintText: 'e.g. Sam, Mum, Alex'),
                  ),
                  const SizedBox(height: MendSpace.lg),
                  const SectionHeader('Relationship'),
                  Wrap(
                    spacing: MendSpace.sm,
                    runSpacing: MendSpace.sm,
                    children: [
                      for (final c in RelationshipCategory.values)
                        ChoiceChip(
                          label: Text(RelationshipCategory.label(c)),
                          selected: _category == c,
                          showCheckmark: false,
                          onSelected: (_) => setState(() => _category = c),
                        ),
                    ],
                  ),
                  const SizedBox(height: MendSpace.lg),
                  const SectionHeader('Label (optional)'),
                  TextField(
                    controller: _labelController,
                    decoration: const InputDecoration(
                        hintText: 'e.g. "college roommate"'),
                  ),
                  const SizedBox(height: MendSpace.lg),
                  const SectionHeader('Notes (optional)'),
                  TextField(
                    controller: _notesController,
                    minLines: 3,
                    maxLines: 6,
                    decoration: const InputDecoration(
                      hintText:
                          'Anything that helps Mend understand this relationship…',
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: MendSpace.md),
                    Text(_error!,
                        style: context.text.bodyMedium
                            ?.copyWith(color: context.colors.error)),
                  ],
                  const SizedBox(height: MendSpace.lg),
                  PrimaryButton(
                    label: _isEdit ? 'Save changes' : 'Add person',
                    loading: _saving,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
    );
  }
}
