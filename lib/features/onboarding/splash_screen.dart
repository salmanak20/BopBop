import 'package:flutter/material.dart';

import '../../shared/widgets/bop_mascot.dart';
import '../../theme/app_spacing.dart';

/// Follows Android's own splash screen: same background, with the mascot in the
/// same place and size, so nothing jumps while saved settings load.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SizedBox.expand(
        child: Column(
          children: [
            const Spacer(),
            const BopMascot(size: 192),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Text(
                      'BopBop',
                      style: text.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Play. Laugh. Repeat.',
                      style: text.titleMedium,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
