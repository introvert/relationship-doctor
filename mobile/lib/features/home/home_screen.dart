import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme.dart';
import '../../models/person.dart';
import '../../providers/analyze_controller.dart';
import '../../providers/data_providers.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/buttons.dart';
import '../../widgets/mend_card.dart';
import '../../widgets/section_header.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _controller = TextEditingController();
  String? _personId;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _analyze() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Paste the message you want help with.')),
      );
      return;
    }
    ref
        .read(analyzeControllerProvider.notifier)
        .analyzeText(text, personId: _personId);
    context.push('/analyze');
  }

  Future<void> _uploadScreenshot() async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;
      ref
          .read(analyzeControllerProvider.notifier)
          .analyzeScreenshot(file.path, personId: _personId);
      if (mounted) context.push('/analyze');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the photo library.')),
        );
      }
    }
  }

  void _comingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature is coming soon.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final people = ref.watch(peopleProvider);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
              MendSpace.lg, MendSpace.lg, MendSpace.lg, MendSpace.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const MendWordmark(),
              const SizedBox(height: MendSpace.xl),
              Text(
                'Before you send it,\nmake it better.',
                style: context.text.displaySmall?.copyWith(height: 1.12),
              ),
              const SizedBox(height: MendSpace.sm),
              Text(
                'Paste the message you received — or the one you\'re about to send — and Mend will help you read it clearly and reply well.',
                style: context.text.bodyLarge?.copyWith(color: context.inkSoft),
              ),
              const SizedBox(height: MendSpace.lg),
              MendCard(
                padding: const EdgeInsets.all(MendSpace.sm),
                child: TextField(
                  controller: _controller,
                  minLines: 5,
                  maxLines: 12,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    hintText:
                        'Paste the conversation or the message here…\n\ne.g. "I can\'t believe you forgot again. Don\'t bother replying."',
                    contentPadding: EdgeInsets.all(MendSpace.sm),
                  ),
                ),
              ),
              const SizedBox(height: MendSpace.md),
              _PersonPicker(
                people: people.asData?.value ?? const [],
                selectedId: _personId,
                onSelect: (id) => setState(() => _personId = id),
              ),
              const SizedBox(height: MendSpace.lg),
              PrimaryButton(
                label: 'Analyze',
                icon: Icons.auto_awesome,
                onPressed: _analyze,
              ),
              const SizedBox(height: MendSpace.sm),
              SecondaryButton(
                label: 'Upload screenshot',
                icon: Icons.image_outlined,
                onPressed: _uploadScreenshot,
              ),
              const SizedBox(height: MendSpace.xl),
              const SectionHeader('Other ways'),
              Row(
                children: [
                  Expanded(
                    child: _OtherWayCard(
                      icon: Icons.mic_none_rounded,
                      title: 'Talk it out',
                      onTap: () => _comingSoon('Voice'),
                    ),
                  ),
                  const SizedBox(width: MendSpace.md),
                  Expanded(
                    child: _OtherWayCard(
                      icon: Icons.event_note_outlined,
                      title: 'Prepare a conversation',
                      onTap: () => _comingSoon('Conversation prep'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PersonPicker extends StatelessWidget {
  const _PersonPicker({
    required this.people,
    required this.selectedId,
    required this.onSelect,
  });

  final List<Person> people;
  final String? selectedId;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('This is about…',
            style: context.text.labelLarge?.copyWith(color: context.inkSoft)),
        const SizedBox(height: MendSpace.sm),
        Wrap(
          spacing: MendSpace.sm,
          runSpacing: MendSpace.sm,
          children: [
            ChoiceChip(
              label: const Text('No one specific'),
              selected: selectedId == null,
              showCheckmark: false,
              onSelected: (_) => onSelect(null),
            ),
            for (final p in people.where((p) => !p.isArchived))
              ChoiceChip(
                label: Text(p.displayName),
                selected: selectedId == p.id,
                showCheckmark: false,
                onSelected: (_) => onSelect(p.id),
              ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('Add'),
              onPressed: () => context.push('/person/new'),
            ),
          ],
        ),
      ],
    );
  }
}

class _OtherWayCard extends StatelessWidget {
  const _OtherWayCard({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MendCard(
      onTap: onTap,
      padding: const EdgeInsets.all(MendSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: context.colors.primary),
          const SizedBox(height: MendSpace.sm),
          Text(title, style: context.text.titleMedium),
          const SizedBox(height: 2),
          Text('Coming soon',
              style: context.text.bodySmall?.copyWith(color: context.inkSoft)),
        ],
      ),
    );
  }
}
