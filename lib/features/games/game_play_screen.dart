import 'package:flutter/material.dart';

import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../theme/app_spacing.dart';
import 'game_catalog_screen.dart';
import 'content_safety.dart';
import 'game_session.dart';

class GamePlayScreen extends StatefulWidget {
  const GamePlayScreen({required this.game, super.key});
  final GameSummary game;

  @override
  State<GamePlayScreen> createState() => _GamePlayScreenState();
}

class _GamePlayScreenState extends State<GamePlayScreen> {
  final List<TextEditingController> _nameControllers = [
    TextEditingController(),
    TextEditingController(),
  ];
  final TextEditingController _answerController = TextEditingController();
  GameSession? _session;
  bool _showSetup = false;
  bool _solo = false;
  String? _error;

  GameKind get _kind => switch (widget.game.name) {
    'Judge-a-Lot' => GameKind.judgeALot,
    'Wrongos' => GameKind.wrongos,
    'Slang Clash' => GameKind.slangClash,
    _ => GameKind.roastAThing,
  };

  @override
  void dispose() {
    for (final controller in _nameControllers) {
      controller.dispose();
    }
    _answerController.dispose();
    super.dispose();
  }

  void _start() {
    try {
      _session = GameSession.create(
        _kind,
        _nameControllers
            .take(_solo ? 1 : _nameControllers.length)
            .map((controller) => controller.text)
            .toList(),
        solo: _solo,
      );
      _error = null;
      _showSetup = false;
    } on Object catch (error) {
      _error = error.toString().replaceFirst('Invalid argument(s): ', '');
    }
    setState(() {});
  }

  void _act(VoidCallback action) {
    try {
      action();
      _error = null;
    } on Object catch (error) {
      _error = error
          .toString()
          .replaceFirst('Bad state: ', '')
          .replaceFirst('Invalid argument(s): ', '');
    }
    setState(() {});
  }

  void _addPlayer() {
    if (_nameControllers.length >= 8) return;
    setState(() => _nameControllers.add(TextEditingController()));
  }

  void _removePlayer(int index) {
    if (_nameControllers.length <= (_kind == GameKind.slangClash ? 1 : 2))
      return;
    final removed = _nameControllers.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return Scaffold(
      appBar: AppBar(title: Text(widget.game.name)),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (session != null) _progress(context, session),
                    if (_error != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    if (session == null && !_showSetup)
                      _intro(context)
                    else if (session == null)
                      _setup(context)
                    else
                      _stageView(context, session),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _intro(BuildContext context) {
    final instructions = switch (_kind) {
      GameKind.judgeALot =>
        'Take turns as the judge. Everyone else writes a short argument; the judge picks the winning case. It is all pretend and never legal advice.',
      GameKind.wrongos =>
        'Write a silly, deliberately incorrect answer. Pass the device so everyone can submit, then vote for a favorite. You cannot vote for your own answer.',
      GameKind.slangClash =>
        'Choose the meaning that best fits each expression. Slang can vary by place and context; the explanation is a friendly guide, not the only valid usage.',
      GameKind.roastAThing =>
        'Write a playful one-liner about a fictional everyday object, then vote for a favorite. Keep the joke on the object: no people, animals, bodies or identity groups.',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(widget.game.icon, size: 48, color: widget.game.accent),
        const SizedBox(height: AppSpacing.sm),
        Text(
          widget.game.tagline,
          style: Theme.of(context).textTheme.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.md),
        AppCard(child: Text(instructions)),
        const SizedBox(height: AppSpacing.md),
        const Text('Local pass-and-play · No account or internet required'),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Play solo',
          onPressed: () => setState(() {
            _solo = true;
            _showSetup = true;
          }),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton(
          onPressed: () => setState(() {
            _solo = false;
            _showSetup = true;
          }),
          child: const Text('Set up players'),
        ),
      ],
    );
  }

  Widget _setup(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _solo ? 'Solo player' : 'Who is playing?',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          _solo
              ? 'One player · 3 quick rounds.'
              : _kind == GameKind.slangClash
              ? 'Add 1–8 players. Default: 3 quick rounds.'
              : 'Add 2–8 players. Default: 3 quick rounds.',
        ),
        const SizedBox(height: AppSpacing.md),
        for (var i = 0; i < (_solo ? 1 : _nameControllers.length); i++) ...[
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _nameControllers[i],
                  textCapitalization: TextCapitalization.words,
                  maxLength: 20,
                  decoration: InputDecoration(
                    labelText: 'Player ${i + 1}',
                    hintText: 'Enter a nickname',
                    counterText: '',
                  ),
                ),
              ),
              if (_nameControllers.length >
                  (_kind == GameKind.slangClash ? 1 : 2))
                IconButton(
                  tooltip: 'Remove player ${i + 1}',
                  onPressed: () => _removePlayer(i),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (!_solo)
          OutlinedButton.icon(
            onPressed: _nameControllers.length < 8 ? _addPlayer : null,
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Add player'),
          ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Start game',
          icon: Icons.play_arrow_rounded,
          onPressed: _start,
        ),
      ],
    );
  }

  Widget _progress(BuildContext context, GameSession session) {
    if (session.stage == GameStage.complete) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Round ${session.roundNumber} of ${session.roundCount}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        LinearProgressIndicator(
          value: session.roundNumber / session.roundCount,
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }

  Widget _stageView(BuildContext context, GameSession session) =>
      switch (session.stage) {
        GameStage.intro => _intro(context),
        GameStage.setup => _setup(context),
        GameStage.answer => _answer(context, session),
        GameStage.judgeDecision => _judge(context, session),
        GameStage.vote => _vote(context, session),
        GameStage.roundResult => _roundResult(context, session),
        GameStage.complete => _results(context, session),
      };

  Widget _prompt(GameSession session) => AppCard(
    child: Text(
      session.prompt.text,
      style: Theme.of(context).textTheme.titleMedium,
    ),
  );

  Widget _answer(BuildContext context, GameSession session) {
    final player = session.isSlang || session.solo
        ? session.roundIndex % session.players.length
        : _nextSubmitter(session);
    if (session.isSlang) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _prompt(session),
          const SizedBox(height: AppSpacing.md),
          Text(
            '${session.players[player].name}, choose one:',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < session.prompt.choices.length; i++) ...[
            AppButton(
              label: session.prompt.choices[i],
              onPressed: () => _act(() => session.answerSlang(player, i)),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      );
    }
    if (session.solo && session.kind != GameKind.roastAThing) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _prompt(session),
          const SizedBox(height: AppSpacing.md),
          const Text('Choose the best playful answer to earn a point.'),
          for (var i = 0; i < session.prompt.choices.length; i++)
            AppButton(
              label: session.prompt.choices[i],
              onPressed: () => _act(() => session.answerSolo(i)),
            ),
        ],
      );
    }
    final role =
        session.kind == GameKind.judgeALot && player == session.judgeIndex
        ? 'Judge'
        : 'Your turn';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _prompt(session),
        const SizedBox(height: AppSpacing.md),
        if (session.kind == GameKind.judgeALot)
          Text(
            'Judge: ${session.players[session.judgeIndex].name}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        Text(
          '${session.players[player].name} · $role',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        TextField(
          controller: _answerController,
          maxLength: 140,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Your short answer',
            hintText: 'Keep it playful and kind.',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Submit answer',
          onPressed: () => _act(() {
            if (session.solo) {
              session.submitSoloRoast(_answerController.text);
            } else {
              session.submit(player, _answerController.text);
            }
            _answerController.clear();
          }),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (session.submissions.isNotEmpty)
          Text(
            '${session.submissions.length} of ${session.expectedSubmissions} answers submitted. Pass the device to the next player.',
          ),
      ],
    );
  }

  int _nextSubmitter(GameSession session) {
    for (var i = 0; i < session.players.length; i++) {
      if (!session.submissions.containsKey(i)) return i;
    }
    return 0;
  }

  Widget _judge(BuildContext context, GameSession session) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _prompt(session),
      const SizedBox(height: AppSpacing.md),
      Text(
        '${session.players[session.judgeIndex].name}, break the vote tie:',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: AppSpacing.md),
      for (final author in session.decisionCandidates) ...[
        AppButton(
          label:
              '${session.players[author].name}: ${session.submissions[author]}',
          onPressed: () => _act(() => session.chooseJudgeWinner(author)),
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    ],
  );

  Widget _vote(BuildContext context, GameSession session) {
    var voter = 0;
    while (session.votes.containsKey(voter)) {
      voter++;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _prompt(session),
        const SizedBox(height: AppSpacing.md),
        Text(
          '${session.players[voter].name}, pick your favorite',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        const Text(
          'Answers are shown without names. Pass the device between turns.',
        ),
        const SizedBox(height: AppSpacing.md),
        if (session.reports.hasPending) ...[
          const Text(
            'Host review · reported entries are hidden for this round.',
          ),
          for (final author in session.submissions.keys.where(
            (author) =>
                session.reports.isHidden(session.reportIdForAuthor(author)),
          ))
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Reported entry from ${session.players[author].name}',
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      _act(() => session.reviewReport(author, remove: false)),
                  child: const Text('Dismiss'),
                ),
                TextButton(
                  onPressed: () =>
                      _act(() => session.reviewReport(author, remove: true)),
                  child: const Text('Remove'),
                ),
              ],
            ),
        ],
        for (final author
            in session.answerAuthors
                .where((author) => author != voter)
                .where(
                  (author) => !session.hiddenAuthors.contains(author),
                )) ...[
          Row(
            children: [
              Expanded(
                child: AppButton(
                  label: session.submissions[author]!,
                  onPressed: () => _act(() => session.castVote(voter, author)),
                ),
              ),
              IconButton(
                tooltip: 'Report entry',
                icon: const Icon(Icons.flag_outlined),
                onPressed: () => _report(session, author),
              ),
            ],
          ),
        ],
        if (session.answerAuthors
            .where(
              (author) =>
                  author != voter && !session.hiddenAuthors.contains(author),
            )
            .isEmpty)
          OutlinedButton(
            onPressed: () => _act(() => session.skipVote(voter)),
            child: const Text('Skip this vote'),
          ),
      ],
    );
  }

  Future<void> _report(GameSession session, int author) async {
    final category = await showDialog<ReportCategory>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Report this entry'),
        content: const Text(
          'Reports are stored only for this session on this device. They are not sent to a moderation team.',
        ),
        actions: [
          for (final category in ReportCategory.values)
            TextButton(
              onPressed: () => Navigator.pop(context, category),
              child: Text(category.name),
            ),
        ],
      ),
    );
    if (category == null || !mounted) return;
    final added = session.reportSubmission(author, category);
    setState(
      () => _error = added
          ? 'Entry reported and hidden pending host review.'
          : 'This entry was already reported.',
    );
  }

  Widget _roundResult(BuildContext context, GameSession session) {
    final winner = session.roundWinner;
    final headline = session.isSlang
        ? (session.slangAnswerWasCorrect == true
              ? 'That is right!'
              : 'Not quite this time.')
        : winner == null
        ? 'Round complete'
        : '${session.players[winner].name} wins this round!';
    final detail = session.isSlang
        ? '“${session.prompt.choices[session.prompt.answerIndex!]}” is the intended meaning. ${_explanation(session.prompt.text)}'
        : 'Scores: ${_scoreLine(session)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            children: [
              Text(
                headline,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(detail, textAlign: TextAlign.center),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: session.roundNumber == session.roundCount
              ? 'See final results'
              : 'Next round',
          onPressed: () => _act(session.nextRound),
        ),
      ],
    );
  }

  String _explanation(String prompt) => switch (prompt) {
    'In casual online chat, what does “spill the tea” usually mean?' =>
      'It is an informal expression for sharing gossip or interesting news.',
    'If something is “under the weather,” how is someone likely feeling?' =>
      'This common idiom usually means feeling a little unwell.',
    'What does “break the ice” mean when meeting people?' =>
      'It means helping people feel more comfortable at the start of a conversation.',
    'If a plan is “up in the air,” what does that mean?' =>
      'It means the plan is not settled yet.',
    _ => 'This idiom usually means something is easy to do.',
  };

  String _scoreLine(GameSession session) => [
    for (var i = 0; i < session.players.length; i++)
      '${session.players[i].name}: ${session.scores[i]}',
  ].join(' · ');

  Widget _results(BuildContext context, GameSession session) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      AppCard(
        child: Column(
          children: [
            Text(
              session.overallWinners.length == 1
                  ? '${session.players[session.overallWinners.first].name} wins!'
                  : 'It is a tie!',
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < session.players.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(session.players[i].name),
                trailing: Text('${session.scores[i]} pts'),
              ),
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      AppButton(
        label: 'Play again',
        icon: Icons.replay,
        onPressed: () => setState(() {
          _session = null;
          _showSetup = true;
          _error = null;
        }),
      ),
      const SizedBox(height: AppSpacing.sm),
      OutlinedButton.icon(
        onPressed: () =>
            Navigator.of(context).popUntil((route) => route.isFirst),
        icon: const Icon(Icons.home_outlined),
        label: const Text('Return home'),
      ),
    ],
  );
}
