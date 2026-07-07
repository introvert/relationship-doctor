import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../providers/analyze_controller.dart';
import '../../widgets/branded_loading.dart';
import '../../widgets/buttons.dart';
import '../../widgets/goal_chips.dart';

class AnalyzeLoadingScreen extends ConsumerStatefulWidget {
  const AnalyzeLoadingScreen({super.key});

  @override
  ConsumerState<AnalyzeLoadingScreen> createState() =>
      _AnalyzeLoadingScreenState();
}

class _AnalyzeLoadingScreenState extends ConsumerState<AnalyzeLoadingScreen> {
  String? _selectedGoal;
  bool _navigated = false;

  @override
  Widget build(BuildContext context) {
    ref.listen<AnalyzeState>(analyzeControllerProvider, (prev, next) {
      if (next.phase == AnalyzePhase.ready && !_navigated) {
        _navigated = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.pushReplacement('/output');
        });
      }
    });

    final state = ref.watch(analyzeControllerProvider);

    return Scaffold(
      appBar: AppBar(leading: const BackButton()),
      body: SafeArea(
        child: switch (state.phase) {
          AnalyzePhase.needsGoal => _goalSelector(context, state),
          AnalyzePhase.error => _error(context, state),
          _ => const BrandedLoading(),
        },
      ),
    );
  }

  Widget _goalSelector(BuildContext context, AnalyzeState state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(MendSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: MendSpace.sm),
          Text('What are you hoping for?', style: context.text.headlineSmall),
          const SizedBox(height: MendSpace.sm),
          Text(
            'Pick the outcome that matters most here. It shapes the advice Mend gives you.',
            style: context.text.bodyLarge?.copyWith(color: context.inkSoft),
          ),
          const SizedBox(height: MendSpace.lg),
          GoalChips(
            selected: _selectedGoal,
            options: state.goalOptions,
            onSelected: (g) => setState(() => _selectedGoal = g),
          ),
          const SizedBox(height: MendSpace.xl),
          PrimaryButton(
            label: 'Analyze with this goal',
            onPressed: _selectedGoal == null
                ? null
                : () => ref
                    .read(analyzeControllerProvider.notifier)
                    .selectGoal(_selectedGoal!),
          ),
        ],
      ),
    );
  }

  Widget _error(BuildContext context, AnalyzeState state) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MendSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, size: 44, color: context.inkSoft),
            const SizedBox(height: MendSpace.md),
            Text(
              state.errorMessage ?? 'Analysis failed.',
              textAlign: TextAlign.center,
              style: context.text.bodyLarge,
            ),
            const SizedBox(height: MendSpace.lg),
            SizedBox(
              width: 180,
              child: SecondaryButton(
                label: 'Go back',
                onPressed: () => context.pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
