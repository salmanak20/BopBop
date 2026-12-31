import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_card.dart';
import '../../theme/app_spacing.dart';
import '../backend/backend_contracts.dart';
import 'online_messages.dart';
import 'online_room_controller.dart';
import 'online_widgets.dart';

/// Renders the server's current room state and turns taps into commands. It
/// holds no rules: what is allowed is decided by the server.
class OnlineRoomView extends StatefulWidget {
  const OnlineRoomView({required this.controller, super.key});
  final OnlineRoomController controller;

  @override
  State<OnlineRoomView> createState() => _OnlineRoomViewState();
}

class _OnlineRoomViewState extends State<OnlineRoomView> {
  final _answer = TextEditingController();
  String? _answerRound;

  OnlineRoomController get _c => widget.controller;
  RoomSnapshot get _room => _c.room!;
  OnlineRound get _round => _room.round!;
  TextTheme get _text => Theme.of(context).textTheme;

  @override
  void dispose() {
    _answer.dispose();
    super.dispose();
  }

  String _alias(String? userId) {
    for (final member in _room.members) {
      if (member.userId == userId) return member.alias;
    }
    return 'A player who left';
  }

  String _aliases(Iterable<String> ids) => ids.map(_alias).join(', ');

  void _say(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  VoidCallback? _when(bool allowed, RoomCommandType type, {String? value}) =>
      allowed && _c.canAct ? () => _c.send(type, value: value) : null;

  Future<void> _leave() async {
    final playing = _room.round != null;
    final confirmed = await confirmAction(
      context,
      title: 'Leave this room?',
      message: _c.isHost
          ? 'You are the host, so the room will close for everyone.'
          : playing
          ? _room.members.length > 2
                ? 'The others will play on without you. Your answer and points will not count.'
                : 'This cancels the game, because it needs at least 2 players.'
          : 'You can come back with the room code while it is open.',
      action: 'Leave',
    );
    if (confirmed) await _c.leave();
  }

  Future<void> _endGame() async {
    final confirmed = await confirmAction(
      context,
      title: 'End this game?',
      message:
          'Everyone goes to the final results. The unfinished round does not count.',
      action: 'End game',
    );
    if (confirmed) await _c.send(RoomCommandType.endGame);
  }

  Future<void> _remove(RoomMember member) async {
    final confirmed = await confirmAction(
      context,
      title: 'Remove ${member.alias}?',
      message: 'They leave now and cannot come back to this room.',
      action: 'Remove',
    );
    if (confirmed) {
      await _c.send(RoomCommandType.removeMember, value: member.userId);
    }
  }

  /// Players the round cannot go on without. The server checks this again.
  Iterable<RoomMember> get _absentAndNeeded => _room.members.where(
    (member) =>
        !member.connected &&
        member.userId != _c.userId &&
        !_round.skippedIds.contains(member.userId) &&
        switch (_room.phase) {
          RoomPhase.answer => !_round.submittedIds.contains(member.userId),
          RoomPhase.vote => !_round.votedIds.contains(member.userId),
          RoomPhase.judgeDecision => member.userId == _round.judgeId,
          _ => false,
        },
  );

  Widget _absent(RoomMember member) {
    final canSkip = _room.members.length - _round.skippedIds.length > 2;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          Text(
            canSkip
                ? '${member.alias} is disconnected, and the round is waiting for them. If you skip them, they are back next round.'
                : '${member.alias} is disconnected, and the round is waiting for them. A round needs 2 players, so you can wait, remove them or end the game.',
          ),
          if (canSkip)
            AppButton(
              label: 'Skip ${member.alias} this round',
              onPressed: _when(
                true,
                RoomCommandType.skipPlayer,
                value: member.userId,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _report(Future<bool> Function(ReportReason) send) async {
    final reason = await showDialog<ReportReason>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Why are you reporting this?'),
        children: [
          for (final reason in ReportReason.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, reason),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Text(reasonLabel(reason)),
              ),
            ),
        ],
      ),
    );
    if (reason == null) return;
    if (await send(reason) && mounted) {
      _say('Report saved. The other player is not told who sent it.');
    }
  }

  Future<void> _block(RoomMember member) async {
    final confirmed = await confirmAction(
      context,
      title: 'Block ${member.alias}?',
      message:
          'You will not be able to join each other’s rooms. They are not told. You both stay in this room until someone leaves.',
      action: 'Block',
    );
    if (confirmed && await _c.block(member.userId) && mounted) {
      _say('${member.alias} is blocked.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final room = _room;
    final round = room.round;
    if (round?.roundId != _answerRound) {
      _answerRound = round?.roundId;
      _answer.clear();
    }
    final failure = _c.failure;
    final closed = room.phase == RoomPhase.closed;
    return Scaffold(
      appBar: AppBar(
        title: Text(room.game == null ? 'Online room' : gameName(room.game!)),
        actions: [
          if (_c.isHost && round != null)
            TextButton(
              onPressed: _c.canAct ? _endGame : null,
              child: const Text('End game'),
            ),
          if (!closed)
            IconButton(
              tooltip: 'Leave room',
              onPressed: _c.busy ? null : _leave,
              icon: const Icon(Icons.logout_rounded),
            ),
        ],
      ),
      body: OnlineBody(
        children: [
          if (_c.reconnecting)
            Semantics(
              liveRegion: true,
              child: const AppCard(
                child: Row(
                  children: [
                    SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text('Reconnecting… Your room is saved online.'),
                    ),
                  ],
                ),
              ),
            ),
          if (room.notice != null)
            Semantics(
              liveRegion: true,
              child: AppCard(child: Text(describeNotice(room.notice!))),
            ),
          if (failure != null) OnlineError(describeFailure(failure)),
          if (round != null) ...[
            Text(
              'Round ${round.number} of ${round.count}',
              style: _text.titleMedium,
            ),
            LinearProgressIndicator(value: round.number / round.count),
            AppCard(child: Text(round.prompt, style: _text.titleMedium)),
            if (_c.isHost)
              for (final member in _absentAndNeeded) _absent(member),
          ],
          ...switch (room.phase) {
            RoomPhase.lobby => _lobby(),
            RoomPhase.answer => _answering(),
            RoomPhase.vote => _voting(),
            RoomPhase.judgeDecision => _judging(),
            RoomPhase.roundResult => _result(),
            RoomPhase.complete => _final(),
            RoomPhase.closed => [
              AppButton(
                label: 'Back to online play',
                onPressed: _c.dismissEndedRoom,
              ),
            ],
          },
          if (!closed) ...[
            Text('Players', style: _text.titleMedium),
            for (final member in room.members) _member(member),
          ],
        ],
      ),
    );
  }

  Widget _member(RoomMember member) {
    final me = member.userId == _c.userId;
    final round = _room.round;
    final skipped =
        round?.skippedIds.contains(member.userId) == true &&
        _room.phase != RoomPhase.roundResult;
    final status = !member.connected
        ? skipped
              ? 'Disconnected · skipped this round'
              : 'Disconnected'
        : skipped
        ? 'Back next round'
        : switch (_room.phase) {
            RoomPhase.lobby => member.ready ? 'Ready' : 'Not ready',
            RoomPhase.answer =>
              round!.submittedIds.contains(member.userId)
                  ? 'Answer in'
                  : 'Writing…',
            RoomPhase.vote =>
              round!.votedIds.contains(member.userId) ? 'Voted' : 'Voting…',
            _ => switch (_room.scores[member.userId] ?? 0) {
              1 => '1 pt',
              final points => '$points pts',
            },
          };
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        member.connected ? Icons.person_rounded : Icons.person_off_outlined,
      ),
      title: Text(me ? '${member.alias} (you)' : member.alias),
      subtitle: Text(member.role == RoomRole.host ? 'Host · $status' : status),
      trailing: me
          ? null
          : PopupMenuButton<void>(
              tooltip: 'Options for ${member.alias}',
              itemBuilder: (_) => [
                if (_c.isHost)
                  PopupMenuItem(
                    enabled: _c.canAct,
                    onTap: () => _remove(member),
                    child: const Text('Remove from room'),
                  ),
                PopupMenuItem(
                  onTap: () =>
                      _report((reason) => _c.reportMemberName(member, reason)),
                  child: const Text('Report nickname'),
                ),
                PopupMenuItem(
                  onTap: () => _block(member),
                  child: const Text('Block'),
                ),
              ],
            ),
    );
  }

  List<Widget> _lobby() {
    final room = _room;
    final me = room.members.where((m) => m.userId == _c.userId).firstOrNull;
    final everyoneReady = room.members.every((member) => member.ready);
    final waiting = room.game == null
        ? 'Choose a game to start.'
        : room.members.length < 2
        ? 'Share the code: you need at least 2 players.'
        : everyoneReady
        ? null
        : 'Waiting for everyone to be ready.';
    return [
      AppCard(
        child: Column(
          children: [
            const Text('Room code'),
            SelectableText(
              room.code.value,
              // Read out letter by letter, not as a word.
              semanticsLabel: room.code.value.split('').join(' '),
              style: _text.displaySmall?.copyWith(letterSpacing: 6),
            ),
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(
                  ClipboardData(
                    text:
                        'Join my BopBop room! Open Play online and enter ${room.code}.',
                  ),
                );
                if (mounted) _say('Invite copied. Paste it to a friend.');
              },
              icon: const Icon(Icons.copy_rounded),
              label: const Text('Copy invite'),
            ),
          ],
        ),
      ),
      if (_c.isHost) ...[
        GamePicker(
          selected: room.game,
          onSelected: _c.canAct
              ? (game) => _c.send(RoomCommandType.selectGame, value: game.name)
              : null,
        ),
        if (waiting != null) Text(waiting),
        AppButton(
          label: 'Start game',
          icon: Icons.play_arrow_rounded,
          onPressed: _when(waiting == null, RoomCommandType.start),
        ),
      ] else ...[
        Text(
          room.game == null
              ? 'The host is choosing a game.'
              : 'Next up: ${gameName(room.game!)}',
        ),
        AppButton(
          label: me?.ready == true ? 'Not ready after all' : 'I’m ready',
          onPressed: _when(
            true,
            RoomCommandType.setReady,
            value: me?.ready == true ? 'false' : 'true',
          ),
        ),
      ],
    ];
  }

  bool get _skipped => _round.skippedIds.contains(_c.userId);

  /// What someone who was skipped sees when they come back.
  Widget get _skippedMessage => Text(
    'You were disconnected, so the host skipped you. You are back in the next round.',
    style: _text.titleMedium,
  );

  List<Widget> _answering() {
    if (_skipped) return [_skippedMessage];
    if (_round.submittedIds.contains(_c.userId)) {
      return [
        Text(
          'Your answer is in. ${_round.submittedIds.length} of ${_room.members.length - _round.skippedIds.length} submitted.',
          style: _text.titleMedium,
        ),
      ];
    }
    return [
      if (_round.judgeId != null)
        Text('If the vote ties, ${_alias(_round.judgeId)} decides.'),
      TextField(
        controller: _answer,
        maxLength: 140,
        maxLines: 3,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          labelText: 'Your short answer',
          hintText: 'Keep it playful and kind.',
        ),
      ),
      AppButton(
        label: 'Submit answer',
        // The text stays in the field unless the server confirms it.
        onPressed: _c.canAct
            ? () => _c.send(RoomCommandType.submitAnswer, value: _answer.text)
            : null,
      ),
    ];
  }

  Widget _entry(RoundEntry entry, {RoomCommandType? choose}) {
    final mine = entry.entryId == _room.viewerEntryId;
    if (_c.isHidden(entry.entryId)) {
      return ListTile(
        title: const Text('Hidden because you reported it'),
        trailing: TextButton(
          onPressed: () => _c.showHidden(entry.entryId),
          child: const Text('Show'),
        ),
      );
    }
    final label = entry.authorId == null
        ? entry.text
        : '${_alias(entry.authorId)}: ${entry.text}';
    return Row(
      children: [
        Expanded(
          child: choose == null || mine && choose == RoomCommandType.castVote
              ? AppCard(child: Text(mine ? '$label (yours)' : label))
              : AppButton(
                  label: label,
                  onPressed: _when(true, choose, value: entry.entryId),
                ),
        ),
        if (!mine)
          IconButton(
            tooltip: 'Report entry',
            onPressed: () => _report((reason) => _c.reportEntry(entry, reason)),
            icon: const Icon(Icons.flag_outlined),
          ),
      ],
    );
  }

  List<Widget> _voting() {
    final voted = _round.votedIds.contains(_c.userId);
    return [
      if (_skipped)
        _skippedMessage
      else
        Text(
          voted
              ? 'Your vote is in. Waiting for the others.'
              : 'Pick your favorite',
          style: _text.titleLarge,
        ),
      const Text('Answers are shown without names.'),
      for (final entry in _round.entries)
        _entry(
          entry,
          choose: voted || _skipped ? null : RoomCommandType.castVote,
        ),
    ];
  }

  List<Widget> _judging() {
    final judging = _round.judgeId == _c.userId;
    return [
      Text(
        judging
            ? 'It is a tie. You are the judge: pick the winner.'
            : 'It is a tie. ${_alias(_round.judgeId)} is deciding.',
        style: _text.titleLarge,
      ),
      for (final entry in _round.entries)
        if (_round.candidateEntryIds.contains(entry.entryId))
          _entry(entry, choose: judging ? RoomCommandType.judgeDecision : null),
    ];
  }

  List<Widget> _result() {
    final winners = _round.winnerIds;
    return [
      Text(
        '${_aliases(winners)} ${winners.length == 1 ? 'wins' : 'share'} this round!',
        style: _text.headlineSmall,
      ),
      for (final entry in _round.entries) _entry(entry),
      _c.isHost
          ? AppButton(
              label: _round.number == _round.count
                  ? 'See final results'
                  : 'Next round',
              onPressed: _when(true, RoomCommandType.startRound),
            )
          : const Text('Waiting for the host to continue.'),
    ];
  }

  List<Widget> _final() {
    final winners = _room.finalWinnerIds;
    return [
      Text(
        winners.length == 1 ? '${_aliases(winners)} wins!' : 'It is a tie!',
        style: _text.headlineMedium,
        textAlign: TextAlign.center,
      ),
      if (_c.isHost) ...[
        const Text('Play again? Choose the next game:'),
        GamePicker(
          selected: null,
          onSelected: _c.canAct
              ? (game) => _c.send(RoomCommandType.selectGame, value: game.name)
              : null,
        ),
      ] else
        const Text('The host can choose another game.'),
    ];
  }
}
