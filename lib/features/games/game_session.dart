import 'dart:math';

import 'content_safety.dart';

enum GameKind { judgeALot, wrongos, slangClash, roastAThing }

enum GameStage {
  intro,
  setup,
  answer,
  judgeDecision,
  vote,
  roundResult,
  complete,
}

class GamePlayer {
  const GamePlayer(this.name);
  final String name;
}

class GamePrompt {
  const GamePrompt(this.text, {this.choices = const [], this.answerIndex});
  final String text;
  final List<String> choices;
  final int? answerIndex;

  /// The same question with its choices in another order.
  GamePrompt _shuffled(Random random) {
    if (choices.isEmpty) return this;
    final order = List.generate(choices.length, (i) => i)..shuffle(random);
    return GamePrompt(
      text,
      choices: [for (final i in order) choices[i]],
      answerIndex: order.indexOf(answerIndex!),
    );
  }
}

class GameSession {
  GameSession._(
    this.kind,
    this.players,
    this.roundCount,
    this.solo,
    this._prompts,
  );

  final GameKind kind;
  final List<GamePlayer> players;
  final int roundCount;
  final List<int> scores = [];
  final Map<int, String> submissions = {};
  final Map<int, int> votes = {};
  final List<int> decisionCandidates = [];
  final LocalReportManager reports = LocalReportManager();
  final Set<int> hiddenAuthors = {};
  int roundIndex = 0;
  GameStage stage = GameStage.answer;
  int? roundWinner;
  bool? slangAnswerWasCorrect;
  final bool solo;

  /// This game's questions, in the order of its rounds.
  final List<GamePrompt> _prompts;

  int get roundNumber => roundIndex + 1;
  int get judgeIndex => roundIndex % players.length;
  GamePrompt get prompt => _prompts[roundIndex % _prompts.length];
  List<int> get answerAuthors => submissions.keys.toList()..sort();
  bool get isSlang => kind == GameKind.slangClash;
  int get expectedSubmissions => isSlang ? 1 : players.length;

  /// With [random], questions are drawn from the whole set in a random order, and
  /// their choices are mixed. Without it both stay as written, which the online
  /// rules rely on.
  static GameSession create(
    GameKind kind,
    List<String> names, {
    int rounds = 3,
    bool solo = false,
    Random? random,
  }) {
    final cleaned = names.map((name) => name.trim()).toList();
    final minimum = solo || kind == GameKind.slangClash ? 1 : 2;
    if (cleaned.length < minimum || cleaned.length > 8) {
      throw ArgumentError('Choose $minimum to 8 players for this game.');
    }
    if (cleaned.any((name) => name.isEmpty || name.length > 20)) {
      throw ArgumentError('Names must be between 1 and 20 characters.');
    }
    if (cleaned.toSet().length != cleaned.length) {
      throw ArgumentError('Each player needs a distinct name.');
    }
    if (rounds < 1 || rounds > 10) throw ArgumentError.value(rounds, 'rounds');
    var prompts = _allPrompts[kind]!;
    if (random != null) {
      prompts = [for (final prompt in prompts) prompt._shuffled(random)]
        ..shuffle(random);
    }
    final session = GameSession._(
      kind,
      cleaned.map(GamePlayer.new).toList(),
      rounds,
      solo,
      prompts,
    );
    session.scores.addAll(List<int>.filled(cleaned.length, 0));
    return session;
  }

  void submit(int playerIndex, String text) {
    _requireStage(GameStage.answer);
    _requirePlayer(playerIndex);
    final value = text.trim();
    final validation = ContentSafetyService.validate(value);
    if (!validation.accepted) throw ArgumentError(validation.reason);
    if (isSlang || solo) throw StateError('Use the solo challenge control.');
    if (submissions.containsKey(playerIndex))
      throw StateError('Already submitted.');
    submissions[playerIndex] = value;
    if (submissions.length == expectedSubmissions) {
      stage = GameStage.vote;
    }
  }

  void answerSolo(int choiceIndex) {
    _requireStage(GameStage.answer);
    if (!solo || kind == GameKind.roastAThing) {
      throw StateError('No choice challenge is active.');
    }
    if (choiceIndex < 0 || choiceIndex >= prompt.choices.length) {
      throw ArgumentError.value(choiceIndex, 'choiceIndex');
    }
    final correct = choiceIndex == prompt.answerIndex;
    slangAnswerWasCorrect = correct;
    if (correct) scores[0]++;
    roundWinner = correct ? 0 : null;
    stage = GameStage.roundResult;
  }

  void submitSoloRoast(String text) {
    _requireStage(GameStage.answer);
    if (!solo || kind != GameKind.roastAThing) {
      throw StateError('Solo roast is not active.');
    }
    final validation = ContentSafetyService.validate(text);
    if (!validation.accepted) throw ArgumentError(validation.reason);
    submissions[0] = text.trim();
    scores[0]++;
    roundWinner = 0;
    stage = GameStage.roundResult;
  }

  void answerSlang(int playerIndex, int choiceIndex) {
    _requireStage(GameStage.answer);
    _requirePlayer(playerIndex);
    if (!isSlang) throw StateError('This is not Slang Clash.');
    if (choiceIndex < 0 || choiceIndex >= prompt.choices.length) {
      throw ArgumentError.value(choiceIndex, 'choiceIndex');
    }
    final correct = choiceIndex == prompt.answerIndex;
    slangAnswerWasCorrect = correct;
    if (correct) scores[playerIndex]++;
    roundWinner = correct ? playerIndex : null;
    stage = GameStage.roundResult;
  }

  void chooseJudgeWinner(int playerIndex) {
    _requireStage(GameStage.judgeDecision);
    _requirePlayer(playerIndex);
    if (!decisionCandidates.contains(playerIndex))
      throw ArgumentError('No argument from this player.');
    scores[playerIndex]++;
    roundWinner = playerIndex;
    decisionCandidates.clear();
    stage = GameStage.roundResult;
  }

  void castVote(int voterIndex, int authorIndex) {
    _requireStage(GameStage.vote);
    _requirePlayer(voterIndex);
    _requirePlayer(authorIndex);
    if (hiddenAuthors.contains(authorIndex))
      throw StateError('This entry is hidden pending host review.');
    if (voterIndex == authorIndex)
      throw StateError('Players cannot vote for their own answer.');
    if (votes.containsKey(voterIndex))
      throw StateError('This player has already voted.');
    votes[voterIndex] = authorIndex;
    if (votes.length == players.length) _finishVoting();
  }

  void skipVote(int voterIndex) {
    _requireStage(GameStage.vote);
    _requirePlayer(voterIndex);
    if (votes.containsKey(voterIndex))
      throw StateError('This player already voted.');
    votes[voterIndex] = -1;
    if (votes.length == players.length) _finishVoting();
  }

  bool reportSubmission(int authorIndex, ReportCategory category) {
    if (!submissions.containsKey(authorIndex)) return false;
    final added = reports.report(_reportId(authorIndex), category);
    if (added) hiddenAuthors.add(authorIndex);
    return added;
  }

  void reviewReport(int authorIndex, {required bool remove}) {
    final reportId = _reportId(authorIndex);
    if (remove) {
      submissions.remove(authorIndex);
      votes.removeWhere(
        (voter, author) => voter == authorIndex || author == authorIndex,
      );
      reports.remove(reportId);
    } else {
      reports.dismiss(reportId);
    }
    hiddenAuthors.remove(authorIndex);
  }

  int _reportId(int authorIndex) => roundIndex * 8 + authorIndex;
  int reportIdForAuthor(int authorIndex) => _reportId(authorIndex);

  /// Everyone with the most votes, or nobody when there were no votes.
  List<int> _voteLeaders() {
    final tally = <int, int>{};
    for (final author in votes.values.where((author) => author >= 0)) {
      tally.update(author, (value) => value + 1, ifAbsent: () => 1);
    }
    if (tally.isEmpty) return const [];
    final highScore = tally.values.reduce((a, b) => a > b ? a : b);
    return tally.entries
        .where((entry) => entry.value == highScore)
        .map((e) => e.key)
        .toList();
  }

  /// Everyone who scored this round. [roundWinner] is only the first of them.
  List<int> get roundWinners {
    final winner = roundWinner;
    if (winner == null) return const [];
    final leaders = _voteLeaders();
    return leaders.isEmpty || kind == GameKind.judgeALot
        ? [winner]
        : (leaders..sort());
  }

  void _finishVoting() {
    final winners = _voteLeaders();
    if (winners.isEmpty) {
      roundWinner = null;
      stage = GameStage.roundResult;
      return;
    }
    if (kind == GameKind.judgeALot && winners.length > 1) {
      decisionCandidates
        ..clear()
        ..addAll(winners);
      stage = GameStage.judgeDecision;
      return;
    }
    for (final winner in winners) {
      scores[winner]++;
    }
    roundWinner = winners.first;
    stage = GameStage.roundResult;
  }

  void nextRound() {
    _requireStage(GameStage.roundResult);
    if (roundIndex + 1 == roundCount) {
      stage = GameStage.complete;
      return;
    }
    roundIndex++;
    submissions.clear();
    reports.closePending();
    hiddenAuthors.clear();
    votes.clear();
    decisionCandidates.clear();
    roundWinner = null;
    slangAnswerWasCorrect = null;
    stage = GameStage.answer;
  }

  List<int> get overallWinners {
    final best = scores.reduce((a, b) => a > b ? a : b);
    return [
      for (var i = 0; i < scores.length; i++)
        if (scores[i] == best) i,
    ];
  }

  void _requireStage(GameStage expected) {
    if (stage != expected)
      throw StateError('Action is not available during $stage.');
  }

  void _requirePlayer(int index) {
    if (index < 0 || index >= players.length)
      throw RangeError.index(index, players);
  }
}

const Map<GameKind, List<GamePrompt>> _allPrompts = {
  GameKind.judgeALot: [
    GamePrompt(
      'The last slice of pizza was saved for later, but someone ate it. Who owes the room an apology?',
      choices: [
        'The slice thief: pizza promises are sacred.',
        'The pizza: it should have defended itself.',
      ],
      answerIndex: 0,
    ),
    GamePrompt(
      'A blanket fort has a strict “no grown-ups” sign. Is that fair?',
      choices: ['Yes. Fort law is fort law.', 'No. The blanket must pay rent.'],
      answerIndex: 0,
    ),
    GamePrompt(
      'Someone says “I’m five minutes away” while still at home. What is the verdict?',
      choices: [
        'Guilty of optimistic geography.',
        'Innocent: clocks are just suggestions.',
      ],
      answerIndex: 0,
    ),
  ],
  GameKind.wrongos: [
    GamePrompt(
      'What is the moon made of? Pick the most gloriously wrong answer.',
      choices: [
        'A wheel of extremely aged cheese.',
        'Rock, dust, and old craters.',
      ],
      answerIndex: 0,
    ),
    GamePrompt(
      'What should you bring to a very rainy picnic?',
      choices: [
        'A canoe for the sandwiches.',
        'A raincoat and a picnic blanket.',
      ],
      answerIndex: 0,
    ),
    GamePrompt(
      'What is the most useful thing a penguin could keep in a backpack?',
      choices: ['A portable snowstorm.', 'A map to the nearest beach.'],
      answerIndex: 0,
    ),
  ],
  GameKind.slangClash: [
    GamePrompt(
      'In casual online chat, what does “spill the tea” usually mean?',
      choices: ['Share the gossip', 'Make a cup of tea', 'Clean up a spill'],
      answerIndex: 0,
    ),
    GamePrompt(
      'If something is “under the weather,” how is someone likely feeling?',
      choices: ['A little unwell', 'Excited to travel', 'Very hungry'],
      answerIndex: 0,
    ),
    GamePrompt(
      'What does “break the ice” mean when meeting people?',
      choices: [
        'Make everyone more comfortable',
        'Leave because it is cold',
        'Start a snowball fight',
      ],
      answerIndex: 0,
    ),
    GamePrompt(
      'If a plan is “up in the air,” what does that mean?',
      choices: [
        'It is not decided yet',
        'It is definitely cancelled',
        'It is happening on a plane',
      ],
      answerIndex: 0,
    ),
    GamePrompt(
      'What does “that is a piece of cake” usually mean?',
      choices: ['It is easy', 'It is dessert time', 'It is a surprise'],
      answerIndex: 0,
    ),
  ],
  GameKind.roastAThing: [
    GamePrompt(
      'Roast this fictional object: a very dramatic sock that lost its partner.',
    ),
    GamePrompt(
      'Roast this fictional object: a mug that insists it is a fancy vase.',
    ),
    GamePrompt('Roast this fictional object: a tiny umbrella with a huge ego.'),
  ],
};
