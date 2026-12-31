import 'package:flutter/material.dart';

import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_state_message.dart';
import '../../theme/app_spacing.dart';
import '../backend/backend_contracts.dart';
import 'online_messages.dart';
import 'online_room_controller.dart';
import 'online_room_view.dart';
import 'online_services.dart';
import 'online_widgets.dart';

/// Create, join and play online rooms. Connects only when opened.
class OnlineScreen extends StatefulWidget {
  const OnlineScreen({this.sessionStore, super.key});
  final OnlineSessionStore? sessionStore;

  @override
  State<OnlineScreen> createState() => _OnlineScreenState();
}

class _OnlineScreenState extends State<OnlineScreen>
    with WidgetsBindingObserver {
  OnlineRoomController? _controller;
  bool _failedToConnect = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _connect());
  }

  Future<void> _connect() async {
    if (!mounted) return;
    setState(() => _failedToConnect = false);
    try {
      final services = await OnlineScope.of(context)!();
      if (!mounted) return;
      final controller = OnlineRoomController(
        services: services,
        sessionStore: widget.sessionStore ?? PreferencesOnlineSessionStore(),
      );
      setState(() => _controller = controller);
      await controller.resume();
    } on Object {
      if (mounted) setState(() => _failedToConnect = true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _controller?.retryNow();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Play online')),
        body: _failedToConnect
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const AppStateMessage(
                    icon: Icons.cloud_off_rounded,
                    title: 'Online play is not available',
                    message:
                        'Check your connection. Solo and pass-and-play games still work.',
                  ),
                  TextButton(
                    onPressed: _connect,
                    child: const Text('Try again'),
                  ),
                ],
              )
            : const Center(child: CircularProgressIndicator()),
      );
    }
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => controller.room == null
          ? OnlineEntryView(controller: controller)
          : OnlineRoomView(controller: controller),
    );
  }
}

/// Choose a nickname, then create a room or join one with a code.
class OnlineEntryView extends StatefulWidget {
  const OnlineEntryView({required this.controller, super.key});
  final OnlineRoomController controller;

  @override
  State<OnlineEntryView> createState() => _OnlineEntryViewState();
}

class _OnlineEntryViewState extends State<OnlineEntryView> {
  final _alias = TextEditingController();
  final _code = TextEditingController();
  OnlineGame _game = onlineGames.first;
  String? _problem;

  @override
  void dispose() {
    _alias.dispose();
    _code.dispose();
    super.dispose();
  }

  String? _validAlias() {
    final alias = _alias.text.trim();
    if (alias.isNotEmpty) return alias;
    setState(() => _problem = 'Enter a nickname first.');
    return null;
  }

  Future<void> _create() async {
    final alias = _validAlias();
    if (alias == null) return;
    setState(() => _problem = null);
    final controller = widget.controller;
    final game = _game;
    await controller.create(alias);
    // If this is lost, the lobby still lets the host pick the game.
    if (controller.room?.game == null) {
      await controller.send(RoomCommandType.selectGame, value: game.name);
    }
  }

  Future<void> _join() async {
    final alias = _validAlias();
    if (alias == null) return;
    final RoomCode code;
    try {
      code = RoomCode(_code.text);
    } on ArgumentError {
      setState(() => _problem = 'Room codes have 6 letters and numbers.');
      return;
    }
    setState(() => _problem = null);
    await widget.controller.join(code, alias);
  }

  Future<void> _deleteData() async {
    final confirmed = await confirmAction(
      context,
      title: 'Delete online data?',
      message:
          'This deletes your guest identity, closes rooms you host and removes your block list. It cannot be undone. Solo and pass-and-play are not affected.',
      action: 'Delete',
    );
    if (!confirmed || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    if (await widget.controller.deleteOnlineData()) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Your online data was deleted.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final text = Theme.of(context).textTheme;
    final failure = controller.failure;
    final problem =
        _problem ??
        (failure == null
            ? null
            : failure.kind == BackendFailureKind.unreachable
            ? 'We could not connect. Check your connection and try again.'
            : describeFailure(failure));
    final busy = controller.busy;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Play online'),
        actions: [
          PopupMenuButton<void>(
            itemBuilder: (_) => [
              PopupMenuItem(
                onTap: _deleteData,
                child: const Text('Delete online data'),
              ),
            ],
          ),
        ],
      ),
      body: OnlineBody(
        children: [
          if (controller.endedReason != null)
            const AppCard(
              child: Text(
                'You are no longer in that room. It may have expired, or the host removed you.',
              ),
            ),
          if (problem != null) OnlineError(problem),
          if (controller.canResume)
            OutlinedButton(
              onPressed: busy ? null : controller.resume,
              child: const Text('Return to your room'),
            ),
          const SafetyReminder(),
          TextField(
            controller: _alias,
            maxLength: 20,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Your nickname',
              hintText: 'Not your real name',
              counterText: '',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Start a room', style: text.titleLarge),
          GamePicker(
            selected: _game,
            onSelected: busy ? null : (game) => setState(() => _game = game),
          ),
          AppButton(
            label: busy ? 'Connecting…' : 'Create private room',
            icon: Icons.add_rounded,
            onPressed: busy ? null : _create,
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Join a friend', style: text.titleLarge),
          TextField(
            controller: _code,
            maxLength: 6,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Room code',
              counterText: '',
            ),
          ),
          OutlinedButton(
            onPressed: busy ? null : _join,
            child: const Text('Join room'),
          ),
          Text(
            'Playing online creates a guest identity. Rooms are private to people with the code.',
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }
}
