import 'package:flutter_test/flutter_test.dart';
import 'package:bopbop/features/games/game_session.dart';
import 'package:bopbop/features/games/content_safety.dart';

void main() {
  test('the text filter accepts ordinary phrases that hide a blocked word', () {
    for (final text in [
      'My sock needs a therapist.',
      'It was a bit chilly at the picnic.',
      'The moon is a bit cheesy.',
      'This rap is terrible.',
      'The trap is the sandwich.',
    ]) {
      expect(
        ContentSafetyService.validate(text).accepted,
        isTrue,
        reason: text,
      );
    }
    for (final text in ['bitches', 'b i t c h', 'B1TCH', 'bit ch', 'rapists']) {
      expect(
        ContentSafetyService.validate(text).accepted,
        isFalse,
        reason: text,
      );
    }
  });

  test('local safety rejects blank and obvious abusive content', () {
    expect(ContentSafetyService.validate('  ').accepted, isFalse);
    expect(ContentSafetyService.validate('you are a bitch').accepted, isFalse);
    expect(ContentSafetyService.validate('I will kill you').accepted, isFalse);
    expect(
      ContentSafetyService.validate('my email is test@example.com').accepted,
      isFalse,
    );
    expect(
      ContentSafetyService.validate(
        'You can be ridiculous without being unkind.',
      ).accepted,
      isTrue,
    );
    expect(
      ContentSafetyService.validate('The sock is dramatic').accepted,
      isTrue,
    );
    final reports = LocalReportManager();
    expect(reports.report(1, ReportCategory.harassment), isTrue);
    expect(reports.isHidden(1), isTrue);
    expect(reports.history.single.status, LocalReportStatus.pending);
    reports.dismiss(1);
    expect(reports.isHidden(1), isFalse);
    expect(reports.history.single.status, LocalReportStatus.dismissed);
    expect(reports.report(2, ReportCategory.hate), isTrue);
    reports.remove(2);
    expect(reports.getReport(2)?.status, LocalReportStatus.removed);
    reports.reset();
    expect(reports.history, isEmpty);
  });

  test('report history remains in the session after a round ends', () {
    final session = GameSession.create(GameKind.wrongos, ['A', 'B']);
    session.submit(0, 'A gentle answer');
    session.submit(1, 'A silly answer');
    session.castVote(0, 1);
    session.castVote(1, 0);
    session.reportSubmission(0, ReportCategory.other);
    session.nextRound();
    expect(session.reports.history, hasLength(1));
    expect(session.reports.history.single.status, LocalReportStatus.roundEnded);
  });
  group('shared player setup', () {
    test(
      'trims names and rejects duplicate, blank, overlong and invalid counts',
      () {
        expect(
          GameSession.create(GameKind.wrongos, [
            '  A  ',
            'B',
          ]).players.first.name,
          'A',
        );
        expect(
          () => GameSession.create(GameKind.wrongos, ['A']),
          throwsArgumentError,
        );
        expect(
          () => GameSession.create(GameKind.slangClash, []),
          throwsArgumentError,
        );
        expect(
          () => GameSession.create(GameKind.wrongos, ['A', 'A']),
          throwsArgumentError,
        );
        expect(
          () => GameSession.create(GameKind.wrongos, ['A', ' ']),
          throwsArgumentError,
        );
        expect(
          () => GameSession.create(GameKind.wrongos, ['A' * 21, 'B']),
          throwsArgumentError,
        );
        expect(
          () => GameSession.create(
            GameKind.wrongos,
            List.generate(9, (i) => '$i'),
          ),
          throwsArgumentError,
        );
      },
    );

    test('rejects invalid round counts and answer limits', () {
      expect(
        () => GameSession.create(GameKind.slangClash, ['A'], rounds: 0),
        throwsArgumentError,
      );
      final session = GameSession.create(GameKind.wrongos, ['A', 'B']);
      expect(() => session.submit(0, '  '), throwsArgumentError);
      expect(() => session.submit(0, 'x' * 141), throwsArgumentError);
      expect(() => session.submit(2, 'no player'), throwsRangeError);
    });
  });

  test('Judge-a-Lot rotates the judge and awards the selected argument', () {
    final session = GameSession.create(GameKind.judgeALot, [
      'A',
      'B',
      'C',
    ], rounds: 2);
    expect(session.judgeIndex, 0);
    session.submit(0, 'The case for snacks');
    session.submit(1, 'The case for snacks');
    session.submit(2, 'The case for naps');
    expect(session.stage, GameStage.vote);
    session.castVote(0, 1);
    session.castVote(1, 2);
    session.castVote(2, 0);
    expect(session.stage, GameStage.judgeDecision);
    session.chooseJudgeWinner(2);
    expect(session.scores, [0, 0, 1]);
    session.nextRound();
    expect(session.judgeIndex, 1);
    expect(session.submissions, isEmpty);
    session.submit(0, 'A case');
    session.submit(1, 'Another case');
    session.submit(2, 'One more case');
    session.castVote(0, 1);
    session.castVote(1, 0);
    session.castVote(2, 0);
    expect(session.stage, GameStage.roundResult);
    session.nextRound();
    expect(session.stage, GameStage.complete);
    expect(session.overallWinners, [0, 2]);
  });

  test(
    'Wrongos collects answers, forbids self and repeated votes, and scores the winner',
    () {
      final session = GameSession.create(GameKind.wrongos, ['A', 'B', 'C']);
      session.submit(0, 'Moon cheese');
      session.submit(1, 'A tiny submarine');
      session.submit(2, 'Three sandwiches');
      expect(session.stage, GameStage.vote);
      expect(() => session.castVote(0, 0), throwsStateError);
      session.castVote(0, 1);
      expect(() => session.castVote(0, 2), throwsStateError);
      session.castVote(1, 0);
      session.castVote(2, 0);
      expect(session.stage, GameStage.roundResult);
      expect(session.scores, [1, 0, 0]);
      session.nextRound();
      expect(session.votes, isEmpty);
      expect(session.submissions, isEmpty);
      expect(session.stage, GameStage.answer);
    },
  );

  test('Slang Clash checks answers and completes a solo game', () {
    final session = GameSession.create(GameKind.slangClash, ['Solo']);
    session.answerSlang(0, 0);
    expect(session.slangAnswerWasCorrect, isTrue);
    expect(session.scores.single, 1);
    session.nextRound();
    session.answerSlang(0, 1);
    expect(session.slangAnswerWasCorrect, isFalse);
    expect(session.scores.single, 1);
    session.nextRound();
    expect(() => session.answerSlang(0, 99), throwsArgumentError);
    expect(session.stage, GameStage.answer);
    session.answerSlang(0, 0);
    session.nextRound();
    expect(session.stage, GameStage.complete);
    expect(session.overallWinners, [0]);
  });

  for (final kind in [GameKind.judgeALot, GameKind.wrongos]) {
    test('$kind solo challenge scores and completes without extra players', () {
      final session = GameSession.create(kind, ['Solo'], solo: true, rounds: 2);
      expect(session.players, hasLength(1));
      session.answerSolo(0);
      expect(session.scores.single, 1);
      session.nextRound();
      session.answerSolo(1);
      session.nextRound();
      expect(session.stage, GameStage.complete);
    });
  }

  test('Roast solo validates, scores, and completes', () {
    final session = GameSession.create(GameKind.roastAThing, [
      'Solo',
    ], solo: true);
    expect(() => session.submitSoloRoast(' '), throwsArgumentError);
    session.submitSoloRoast('That sock has commitment issues.');
    expect(session.scores.single, 1);
    session.nextRound();
    expect(session.roundIndex, 1);
  });

  test('reported submissions hide, dismiss, and remove locally', () {
    final session = GameSession.create(GameKind.wrongos, ['A', 'B']);
    session.submit(0, 'A tiny moon umbrella');
    expect(session.reportSubmission(0, ReportCategory.other), isTrue);
    expect(session.reportSubmission(0, ReportCategory.other), isFalse);
    expect(() => session.castVote(1, 0), throwsStateError);
    session.reviewReport(0, remove: false);
    expect(session.submissions, contains(0));
  });

  test(
    'Roast-a-Thing keeps a fresh session and scores a voted object roast',
    () {
      final first = GameSession.create(GameKind.roastAThing, ['A', 'B']);
      first.submit(0, 'That sock has lost its sole mate.');
      first.submit(1, 'It is a single-threaded drama.');
      first.castVote(0, 1);
      first.castVote(1, 0);
      expect(first.stage, GameStage.roundResult);
      first.nextRound();
      final restarted = GameSession.create(GameKind.roastAThing, ['A', 'B']);
      expect(restarted.scores, [0, 0]);
      expect(restarted.submissions, isEmpty);
      expect(restarted.roundIndex, 0);
    },
  );
}
