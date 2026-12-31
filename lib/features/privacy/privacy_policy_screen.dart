import 'package:flutter/material.dart';

import '../../app/online_entry.dart';
import '../../shared/widgets/app_card.dart';
import '../../theme/app_spacing.dart';
import 'privacy_policy.dart';

/// Shown as text inside the app, so it can be read offline.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // The policy says nothing is sent, which is wrong for the online version.
    final online = OnlineEntry.available(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy policy')),
      body: SafeArea(
        child: SelectionArea(
          child: ListView(
            padding: AppSpacing.page(context),
            children: online ? const [_OnlineNotice()] : _policy(context),
          ),
        ),
      ),
    );
  }

  List<Widget> _policy(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return [
      if (privacyPolicyIsDraft) ...[
        const AppCard(
          child: Text(
            'Draft: the parts in [brackets] are still missing, and a legal review is still needed.',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      Semantics(
        header: true,
        child: Text('BopBop Privacy Policy', style: text.headlineSmall),
      ),
      const SizedBox(height: AppSpacing.xs),
      const Text(privacyPolicyDate),
      for (final section in privacyPolicy) ...[
        const SizedBox(height: AppSpacing.lg),
        if (section.title case final title?)
          Semantics(header: true, child: Text(title, style: text.titleMedium)),
        for (final paragraph in section.paragraphs)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(paragraph),
          ),
      ],
      const SizedBox(height: AppSpacing.lg),
    ];
  }
}

class _OnlineNotice extends StatelessWidget {
  const _OnlineNotice();

  @override
  Widget build(BuildContext context) => const AppCard(
    child: Text(
      'This is a test version with online play, and it has no privacy policy yet.\n\nSolo and pass-and-play stay on this device. Playing online creates a guest identity and sends your nickname, answers, votes and reports to the BopBop service. You can delete your online data from the Play online menu. This build collects no analytics.',
    ),
  );
}
