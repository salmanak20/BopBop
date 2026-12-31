import 'package:flutter/material.dart';

import '../../shared/widgets/app_card.dart';
import '../../theme/app_spacing.dart';
import '../backend/backend_contracts.dart';
import 'online_messages.dart';

/// The supported online games. Slang Clash is listed as offline-only so its
/// absence is not a mystery.
class GamePicker extends StatelessWidget {
  const GamePicker({
    required this.selected,
    required this.onSelected,
    super.key,
  });
  final OnlineGame? selected;
  final ValueChanged<OnlineGame>? onSelected;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: AppSpacing.sm,
        children: [
          for (final game in onlineGames)
            ChoiceChip(
              label: Text(gameName(game)),
              selected: game == selected,
              onSelected: onSelected == null ? null : (_) => onSelected!(game),
            ),
        ],
      ),
      Text(
        'Slang Clash is solo and pass-and-play only for now.',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ],
  );
}

/// Scrolling, width-limited column shared by the online screens.
class OnlineBody extends StatelessWidget {
  const OnlineBody({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: children,
          ),
        ),
      ),
    ),
  );
}

/// Shown above both ways into a room, so it is always seen before anything can
/// be sent. Google Play's Families policy asks for such a reminder.
class SafetyReminder extends StatelessWidget {
  const SafetyReminder({super.key});

  @override
  Widget build(BuildContext context) => AppCard(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.shield_outlined,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              Text(
                'Stay safe online',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Text(
                'Play with people you know in real life. Someone online may not be who they say they are.',
              ),
              const Text(
                'Never share your real name, school, address, phone number or passwords, and never agree to meet someone you only know online.',
              ),
              const Text(
                'If anything feels wrong, leave the room, report it and tell an adult you trust.',
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class OnlineError extends StatelessWidget {
  const OnlineError(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
