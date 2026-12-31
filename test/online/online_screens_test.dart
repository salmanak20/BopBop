import 'package:bopbop/app/app_preferences.dart';
import 'package:bopbop/app/bop_bop_app.dart';
import 'package:bopbop/features/backend/backend_contracts.dart';
import 'package:bopbop/features/online/online_screen.dart';
import 'package:bopbop/features/online/online_services.dart';
import 'package:bopbop/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_online_backend.dart';

class _Returning implements PreferenceStore {
  @override
  Future<bool> onboardingComplete() async => true;
  @override
  Future<void> setOnboardingComplete() async {}
  @override
  Future<ThemeMode> themeMode() async => ThemeMode.light;
  @override
  Future<void> saveThemeMode(ThemeMode mode) async {}
}

// SIMULATED: screens rendered from scripted server snapshots.
void main() {
  late FakeOnlineBackend backend;
  setUp(() => backend = FakeOnlineBackend());

  Future<void> open(
    WidgetTester tester,
    RoomSnapshot? current, {
    ThemeData? theme,
  }) async {
    backend
      ..serverRoom = current
      ..identity = const AuthIdentity(userId: 'me', kind: AccountKind.guest);
    await tester.pumpWidget(
      OnlineScope(
        loader: () async => backend.services,
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          home: OnlineScreen(sessionStore: MemorySessionStore(current?.roomId)),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('online play is offered only when a backend exists', (
    tester,
  ) async {
    await tester.pumpWidget(BopBopApp(preferences: _Returning()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explore games'));
    await tester.pumpAndSettle();
    expect(find.text('Play online with friends'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      BopBopApp(
        preferences: _Returning(),
        onlineScreen: (_) => OnlineScope(
          loader: () async => throw StateError('offline'),
          child: const OnlineScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Explore games'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play online with friends'));
    await tester.pumpAndSettle();
    expect(find.text('Online play is not available'), findsOneWidget);
  });

  testWidgets('a failed connection explains itself and can be retried', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      OnlineScope(
        loader: () async {
          if (++attempts == 1) throw StateError('offline');
          return backend.services;
        },
        child: MaterialApp(
          home: OnlineScreen(sessionStore: MemorySessionStore()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Online play is not available'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Create private room'), findsOneWidget);
  });

  testWidgets('entry checks the nickname and code before calling', (
    tester,
  ) async {
    await open(tester, null);
    expect(find.text('Slang Clash'), findsNothing);
    // The reminder comes before anything that sends text to other players.
    expect(
      tester.getTopLeft(find.text('Stay safe online')).dy,
      lessThan(tester.getTopLeft(find.byType(TextField).first).dy),
    );
    await tester.ensureVisible(find.text('Create private room'));
    await tester.tap(find.text('Create private room'));
    await tester.pump();
    expect(find.text('Enter a nickname first.'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Sam');
    await tester.enterText(find.byType(TextField).last, 'AB1');
    await tester.ensureVisible(find.text('Join room'));
    await tester.tap(find.text('Join room'));
    await tester.pump();
    expect(find.textContaining('Room codes have 6'), findsOneWidget);
    expect(backend.entryKeys, isEmpty);
  });

  testWidgets('host lobby shows the code and starts when all are ready', (
    tester,
  ) async {
    await open(tester, room(ready: false));
    expect(find.text('ABC234'), findsOneWidget);
    await tester.ensureVisible(find.text('Start game'));
    await tester.tap(find.text('Start game'));
    expect(backend.sent, isEmpty);
    backend.stream.add(room(version: 2));
    await tester.pumpAndSettle();
    backend.onCommand = (_) => room(version: 3, phase: RoomPhase.answer);
    await tester.ensureVisible(find.text('Start game'));
    await tester.tap(find.text('Start game'));
    await tester.pumpAndSettle();
    expect(backend.sent.single.type, RoomCommandType.start);
    expect(find.text('Submit answer'), findsOneWidget);
  });

  testWidgets('a refused answer stays in the field', (tester) async {
    await open(tester, room(phase: RoomPhase.answer));
    backend.commandErrors.add(
      const BackendFailure(BackendFailureKind.rejected, reason: 'threat'),
    );
    await tester.enterText(find.byType(TextField), 'my draft');
    await tester.tap(find.text('Submit answer'));
    await tester.pumpAndSettle();
    expect(find.text('my draft'), findsOneWidget);
    expect(find.textContaining('Threats are not allowed'), findsOneWidget);
  });

  testWidgets('voting hides names and never offers my own answer', (
    tester,
  ) async {
    await open(tester, room(phase: RoomPhase.vote, viewerEntryId: 'e-me'));
    backend.onCommand = (_) =>
        room(version: 2, phase: RoomPhase.vote, voted: {'me'});
    expect(find.text('Old cheese (yours)'), findsOneWidget);
    expect(find.textContaining('Amy:'), findsNothing);
    await tester.tap(find.text('Old cheese (yours)'));
    expect(backend.sent, isEmpty);
    await tester.tap(find.text('Tiny submarines'));
    await tester.pumpAndSettle();
    expect(backend.sent.single.value, 'e-amy');
    expect(find.textContaining('Your vote is in'), findsOneWidget);
  });

  testWidgets('only the judge can break a tie', (tester) async {
    await open(tester, room(phase: RoomPhase.judgeDecision, judge: 'amy'));
    expect(find.textContaining('Amy is deciding'), findsOneWidget);
    await tester.tap(find.textContaining('Tiny submarines'));
    expect(backend.sent, isEmpty);
  });

  testWidgets('results and scores come from the server snapshot', (
    tester,
  ) async {
    await open(tester, room(phase: RoomPhase.roundResult));
    expect(find.text('Sam, Amy share this round!'), findsOneWidget);
    backend.stream.add(room(version: 2, phase: RoomPhase.complete));
    await tester.pumpAndSettle();
    expect(find.text('Sam wins!'), findsOneWidget);
    expect(find.text('Host · 2 pts'), findsOneWidget);
  });

  testWidgets('while reconnecting, game actions are disabled', (tester) async {
    await open(tester, room(phase: RoomPhase.answer));
    backend.fetchErrors.addAll(List.filled(20, unreachable));
    backend.stream.add(room(phase: RoomPhase.answer, stale: true));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(find.textContaining('Reconnecting'), findsOneWidget);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('leaving explains what happens to the game', (tester) async {
    for (final (others, text) in [
      (<String>[], 'needs at least 2 players'),
      (['Bob'], 'play on without you'),
    ]) {
      await open(
        tester,
        room(phase: RoomPhase.vote, host: 'amy', extraPlayers: others),
      );
      await tester.tap(find.byTooltip('Leave room'));
      await tester.pumpAndSettle();
      expect(find.textContaining(text), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('voters of a departed player are asked to vote again', (
    tester,
  ) async {
    await open(tester, room(phase: RoomPhase.vote, voted: {'me'}));
    expect(find.textContaining('Your vote is in'), findsOneWidget);
    backend.stream.add(
      room(version: 2, phase: RoomPhase.vote, notice: 'player_left_vote_again'),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('vote again'), findsOneWidget);
    expect(find.text('Pick your favorite'), findsOneWidget);
  });

  testWidgets('a long answer can be read in full while voting', (tester) async {
    final long =
        'Because the moon asked nicely and nobody had a better idea. ' * 2;
    await open(
      tester,
      room(phase: RoomPhase.vote, viewerEntryId: 'e-me', amyAnswer: long),
    );
    final text = tester.renderObject<RenderParagraph>(find.text(long));
    expect(text.didExceedMaxLines, isFalse);
    expect(
      tester.getSize(find.byType(FilledButton).first).height,
      greaterThan(text.size.height),
    );
  });

  testWidgets('ending the game and removing someone need a second tap', (
    tester,
  ) async {
    await open(tester, room(phase: RoomPhase.vote));
    backend.onCommand = (_) => room(version: 2, phase: RoomPhase.complete);
    await tester.tap(find.text('End game'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(backend.sent, isEmpty);
    await tester.ensureVisible(find.byTooltip('Options for Amy'));
    await tester.tap(find.byTooltip('Options for Amy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove from room'));
    await tester.pumpAndSettle();
    expect(backend.sent, isEmpty);
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(backend.sent.single.type, RoomCommandType.removeMember);
  });

  testWidgets('the host can skip a disconnected player the round needs', (
    tester,
  ) async {
    RoomSnapshot waiting({
      String host = 'me',
      Set<String> skipped = const {},
    }) => room(
      phase: RoomPhase.answer,
      host: host,
      submitted: {'me', 'bo'},
      skipped: skipped,
      extraPlayers: ['Bo'],
      connected: {'amy': false, 'bo': false},
    );
    backend.onCommand = (_) => waiting(skipped: {'amy'});
    await open(tester, waiting());
    // Bo is away too, but has already answered, so nobody waits for Bo.
    expect(find.text('Skip Bo this round'), findsNothing);
    await tester.tap(find.text('Skip Amy this round'));
    await tester.pumpAndSettle();
    expect(backend.sent.single.type, RoomCommandType.skipPlayer);
    expect(backend.sent.single.value, 'amy');
    expect(find.text('Skip Amy this round'), findsNothing);
    expect(find.text('Disconnected · skipped this round'), findsOneWidget);
    expect(find.textContaining('2 of 2 submitted'), findsOneWidget);
  });

  testWidgets('skipping is not offered to guests or in a two-player round', (
    tester,
  ) async {
    await open(
      tester,
      room(
        phase: RoomPhase.vote,
        host: 'bo',
        extraPlayers: ['Bo'],
        connected: {'amy': false},
      ),
    );
    expect(find.textContaining('Skip'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await open(tester, room(phase: RoomPhase.vote, connected: {'amy': false}));
    expect(find.text('Skip Amy this round'), findsNothing);
    expect(find.textContaining('A round needs 2 players'), findsOneWidget);
  });

  testWidgets('a skipped player is told why and cannot act', (tester) async {
    for (final phase in [RoomPhase.answer, RoomPhase.vote]) {
      await tester.pumpWidget(const SizedBox());
      await open(
        tester,
        room(phase: phase, host: 'amy', skipped: {'me'}, extraPlayers: ['Bo']),
      );
      expect(find.textContaining('the host skipped you'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Submit answer'), findsNothing);
      expect(find.byType(FilledButton), findsNothing);
    }
  });

  testWidgets('a reported entry is hidden but can be shown again', (
    tester,
  ) async {
    await open(tester, room(phase: RoomPhase.vote, viewerEntryId: 'e-me'));
    await tester.tap(find.byTooltip('Report entry'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Harassment or bullying'));
    await tester.pumpAndSettle();
    expect(backend.reports.single.contentId, 'e-amy');
    expect(find.text('Tiny submarines'), findsNothing);
    await tester.tap(find.text('Show'));
    await tester.pumpAndSettle();
    expect(find.text('Tiny submarines'), findsOneWidget);
  });

  testWidgets('every phase fits a narrow screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    for (final phase in RoomPhase.values) {
      await open(
        tester,
        phase == RoomPhase.closed
            ? room()
            : room(
                phase: phase,
                judge: 'me',
                notice: 'game_cancelled_player_left',
                extraPlayers: ['Bo'],
                connected: {'amy': false},
              ),
        theme: AppTheme.dark,
      );
      if (phase == RoomPhase.closed) {
        backend.stream.add(room(version: 2, phase: phase, notice: 'host_left'));
        await tester.pumpAndSettle();
        expect(find.textContaining('The host left'), findsOneWidget);
      }
      expect(tester.takeException(), isNull, reason: phase.name);
      await tester.pumpWidget(const SizedBox());
    }
  });
}
