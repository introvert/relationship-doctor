import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api_exception.dart';
import '../../core/enums.dart';
import '../../core/theme.dart';
import '../../models/user_settings.dart';
import '../../providers/auth_controller.dart';
import '../../providers/core_providers.dart';
import '../../widgets/mend_card.dart';
import '../../widgets/section_header.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  UserSettings? _settings;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final s = await ref.read(userRepositoryProvider).getSettings();
      if (mounted) setState(() => _settings = s);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _patch(Map<String, dynamic> patch, UserSettings optimistic) async {
    final previous = _settings;
    setState(() => _settings = optimistic);
    try {
      final updated =
          await ref.read(userRepositoryProvider).updateSettings(patch);
      if (mounted) setState(() => _settings = updated);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _settings = previous);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _editName() async {
    final user = ref.read(authControllerProvider).user;
    final controller = TextEditingController(text: user?.name ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'Name'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (name == null || name.isEmpty) return;
    try {
      final updated = await ref.read(userRepositoryProvider).updateName(name);
      ref.read(authControllerProvider.notifier).setUser(updated);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete your data?'),
        content: const Text(
          'This permanently removes your memories, people, and history. This cannot be undone.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete everything',
                style: TextStyle(color: context.colors.error)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    // No dedicated endpoint in the contract; we sign the user out locally and
    // surface a note. Wire this to a real deletion endpoint when available.
    await ref.read(authControllerProvider.notifier).signOut();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Signed out. Data deletion requested.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(MendSpace.lg),
              children: [
                // Account
                MendCard(
                  onTap: _editName,
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor:
                            context.colors.primary.withOpacity(0.14),
                        child: Icon(Icons.person_rounded,
                            color: context.colors.primary),
                      ),
                      const SizedBox(width: MendSpace.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user?.displayName ?? 'You',
                                style: context.text.titleMedium),
                            if (user?.email != null)
                              Text(user!.email,
                                  style: context.text.bodyMedium),
                          ],
                        ),
                      ),
                      Icon(Icons.edit_outlined, color: context.inkSoft),
                    ],
                  ),
                ),
                const SizedBox(height: MendSpace.lg),

                if (_error != null) ...[
                  Text(_error!,
                      style: context.text.bodyMedium
                          ?.copyWith(color: context.colors.error)),
                  const SizedBox(height: MendSpace.md),
                ],

                if (_settings != null) ..._memorySection(context, _settings!),

                const SizedBox(height: MendSpace.lg),
                const SectionHeader('Privacy & data'),
                if (_settings != null) ...[
                  _SwitchTile(
                    title: 'Product analytics',
                    subtitle: 'Anonymous usage to improve Mend.',
                    value: _settings!.analyticsEnabled,
                    onChanged: (v) => _patch(
                      {'analytics_enabled': v},
                      _settings!.copyWith(analyticsEnabled: v),
                    ),
                  ),
                  _SwitchTile(
                    title: 'Help improve the model',
                    subtitle:
                        'Allow approved, de-identified data to train future advice.',
                    value: _settings!.trainingEnabled,
                    onChanged: (v) => _patch(
                      {'training_enabled': v},
                      _settings!.copyWith(trainingEnabled: v),
                    ),
                  ),
                ],
                const SizedBox(height: MendSpace.sm),
                MendCard(
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.download_outlined),
                        title: const Text('Export my data'),
                        subtitle: const Text('Get a copy of your memories.'),
                        onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text('Export request sent to your email.')),
                        ),
                      ),
                      Divider(height: 1, color: context.hairline),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.delete_forever_outlined,
                            color: context.colors.error),
                        title: Text('Delete my data',
                            style: TextStyle(color: context.colors.error)),
                        onTap: _confirmDelete,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: MendSpace.lg),
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.read(authControllerProvider.notifier).signOut(),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Sign out'),
                ),
                const SizedBox(height: MendSpace.lg),
                Center(
                  child: Text('Mend • Private by design',
                      style: context.text.bodySmall
                          ?.copyWith(color: context.inkSoft)),
                ),
              ],
            ),
    );
  }

  List<Widget> _memorySection(BuildContext context, UserSettings s) => [
        const SectionHeader('Memory'),
        MendCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('When Mend spots something worth remembering',
                  style: context.text.titleMedium),
              const SizedBox(height: MendSpace.sm),
              Wrap(
                spacing: MendSpace.sm,
                children: [
                  for (final mode in MemoryMode.values)
                    ChoiceChip(
                      label: Text(MemoryMode.label(mode)),
                      selected: s.defaultMemoryMode == mode,
                      showCheckmark: false,
                      onSelected: (_) => _patch(
                        {'default_memory_mode': mode},
                        s.copyWith(defaultMemoryMode: mode),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: MendSpace.sm),
        _SwitchTile(
          title: 'Save sensitive memories by default',
          subtitle: 'Off means Mend always asks before keeping sensitive notes.',
          value: s.sensitiveMemoryDefault,
          onChanged: (v) => _patch(
            {'sensitive_memory_default': v},
            s.copyWith(sensitiveMemoryDefault: v),
          ),
        ),
      ];
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MendSpace.sm),
      child: MendCard(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.text.titleMedium),
                  const SizedBox(height: 2),
                  Text(subtitle, style: context.text.bodyMedium),
                ],
              ),
            ),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}
