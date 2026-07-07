import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api_exception.dart';
import '../../core/theme.dart';
import '../../providers/auth_controller.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/buttons.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

enum _Step { email, token }

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _emailController = TextEditingController();
  final _tokenController = TextEditingController();
  _Step _step = _Step.email;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _tokenController.dispose();
    super.dispose();
  }

  bool get _emailValid {
    final e = _emailController.text.trim();
    return e.contains('@') && e.contains('.');
  }

  Future<void> _requestLink() async {
    if (!_emailValid) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final devToken = await ref
          .read(authControllerProvider.notifier)
          .requestMagicLink(_emailController.text);
      if (!mounted) return;
      setState(() {
        _step = _Step.token;
        if (devToken != null) _tokenController.text = devToken;
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verify() async {
    if (_tokenController.text.trim().isEmpty) {
      setState(() => _error = 'Paste the token from your email.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).verify(
            email: _emailController.text,
            magicToken: _tokenController.text,
          );
      // Router redirect will move us to /home.
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(MendSpace.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: MendSpace.xl),
                const MendMark(size: 60),
                const SizedBox(height: MendSpace.lg),
                Text('Welcome to Mend', style: context.text.displaySmall),
                const SizedBox(height: MendSpace.sm),
                Text(
                  'Before you send it, make it better.',
                  style: context.text.bodyLarge?.copyWith(color: context.inkSoft),
                ),
                const SizedBox(height: MendSpace.xl),
                if (_step == _Step.email) ..._emailStep(context) else ..._tokenStep(context),
                if (_error != null) ...[
                  const SizedBox(height: MendSpace.md),
                  Text(
                    _error!,
                    style: context.text.bodyMedium
                        ?.copyWith(color: context.colors.error),
                  ),
                ],
                const SizedBox(height: MendSpace.xl),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lock_outline_rounded,
                        size: 16, color: context.inkSoft),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Private by design. Raw messages expire by default — only memories you approve are kept.',
                        style: context.text.bodySmall
                            ?.copyWith(color: context.inkSoft),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _emailStep(BuildContext context) => [
        Text('Your email', style: context.text.titleMedium),
        const SizedBox(height: MendSpace.sm),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _requestLink(),
          decoration: const InputDecoration(hintText: 'you@example.com'),
        ),
        const SizedBox(height: MendSpace.lg),
        PrimaryButton(
          label: 'Send magic link',
          loading: _loading,
          onPressed: _requestLink,
        ),
      ];

  List<Widget> _tokenStep(BuildContext context) => [
        Text('Enter your token', style: context.text.titleMedium),
        const SizedBox(height: MendSpace.xs),
        Text(
          'We sent a sign-in token to ${_emailController.text.trim()}. In development it may already be filled in below.',
          style: context.text.bodyMedium,
        ),
        const SizedBox(height: MendSpace.md),
        TextField(
          controller: _tokenController,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _verify(),
          decoration: const InputDecoration(hintText: 'Paste token'),
        ),
        const SizedBox(height: MendSpace.lg),
        PrimaryButton(
          label: 'Continue',
          loading: _loading,
          onPressed: _verify,
        ),
        const SizedBox(height: MendSpace.sm),
        TextButton(
          onPressed: _loading
              ? null
              : () => setState(() {
                    _step = _Step.email;
                    _error = null;
                  }),
          child: const Text('Use a different email'),
        ),
      ];
}
