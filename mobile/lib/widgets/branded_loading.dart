import 'dart:async';

import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'app_logo.dart';

/// A thoughtful, branded loading state shown while analysis runs. Cycles
/// through reassuring phrases so the wait feels considered, not stalled.
class BrandedLoading extends StatefulWidget {
  const BrandedLoading({super.key, this.title = 'Reading it carefully…'});

  final String title;

  @override
  State<BrandedLoading> createState() => _BrandedLoadingState();
}

class _BrandedLoadingState extends State<BrandedLoading>
    with SingleTickerProviderStateMixin {
  static const _phrases = [
    'Reading it carefully…',
    'Considering how it might land…',
    'Weighing the risk…',
    'Finding a better way to say it…',
  ];

  late final AnimationController _pulse;
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _timer = Timer.periodic(const Duration(milliseconds: 1800), (_) {
      if (!mounted) return;
      setState(() => _index = (_index + 1) % _phrases.length);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(MendSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: Tween(begin: 0.94, end: 1.06).animate(
                CurvedAnimation(parent: _pulse, curve: Curves.easeInOut),
              ),
              child: const MendMark(size: 64),
            ),
            const SizedBox(height: MendSpace.lg),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: Text(
                _phrases[_index],
                key: ValueKey(_index),
                textAlign: TextAlign.center,
                style: context.text.titleMedium,
              ),
            ),
            const SizedBox(height: MendSpace.sm),
            Text(
              'This takes a moment. Good advice is worth it.',
              textAlign: TextAlign.center,
              style: context.text.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
