import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../widgets/app_logo.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MendMark(size: 72),
            const SizedBox(height: MendSpace.lg),
            Text('Mend', style: context.text.headlineMedium),
            const SizedBox(height: MendSpace.xl),
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.4,
                valueColor: AlwaysStoppedAnimation(context.colors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
