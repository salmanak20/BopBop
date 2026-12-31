import '../backend/backend_contracts.dart';

/// Player-facing text for a failure. Falls back to a generic line, so an
/// unknown server code is never shown.
String describeFailure(BackendFailure failure) => switch (failure.kind) {
  BackendFailureKind.unreachable =>
    'We could not reach the room. Checking whether that went through…',
  BackendFailureKind.rateLimited =>
    'That was a lot of tries. Wait a little, then try again.',
  BackendFailureKind.signedOut =>
    'Your online session ended. Go back and join again.',
  BackendFailureKind.conflict =>
    'The room changed before that arrived. Check it and try again.',
  _ => _reasons[failure.reason] ?? 'That did not work. Please try again.',
};

const _reasons = {
  'not_sent': 'That was not sent before the connection dropped. Try again.',
  'room_unavailable':
      'That room is not open. Check the code, or ask for a new one.',
  'room_full': 'That room already has 8 players.',
  'room_closed': 'This room has closed.',
  'alias_taken': 'Someone in the room already uses that nickname.',
  'invalid_alias': 'Nicknames need 1–20 characters.',
  'alias_not_allowed': 'Please choose a different nickname.',
  'player_suspended':
      'A moderator has paused your online play. Solo and pass-and-play still work.',
  'players_not_ready': 'Everyone needs to be ready first.',
  'not_enough_players': 'You need at least 2 players.',
  'host_required': 'Only the host can do that.',
  'wrong_phase': 'The game has already moved on.',
  'duplicate_submission': 'Your answer is already in.',
  'duplicate_vote': 'Your vote is already in.',
  'player_connected': 'They are connected again, so they cannot be skipped.',
  'not_waiting_for_player': 'The round is not waiting for that player.',
  'too_few_to_skip': 'At least 2 players must be left in the round.',
  'skipped_this_round':
      'You were skipped for this round. You are back in the next one.',
  'self_vote': 'You cannot vote for your own answer.',
  'empty_text': 'Please enter a short answer.',
  'text_too_long': 'Keep your answer to 140 characters or fewer.',
  'personal_info': 'Leave out contact details and other personal information.',
  'link_not_allowed': 'Links are not allowed here.',
  'invalid_text': 'That text cannot be shown. Try plain letters.',
  'threat': 'Threats are not allowed, even as a joke.',
  'harassment': 'Keep it kind: no insults aimed at people.',
  'blocked_language': 'That language is not allowed here.',
  'recent_login_required': 'Sign in again before deleting your account.',
};

String describeNotice(String notice) => switch (notice) {
  'game_cancelled_player_left' =>
    'A player left, and a game needs at least 2 players, so it was cancelled. Ready up to play again.',
  'player_left' => 'A player left. The game goes on without them.',
  'player_left_vote_again' =>
    'A player left, so their answer is gone. If you voted for it, vote again.',
  'player_skipped' =>
    'The host skipped a disconnected player. They are back next round.',
  'host_left' => 'The host left, so the room has closed.',
  'closed_by_host' => 'The host closed this room.',
  _ => 'The room changed.',
};

String gameName(OnlineGame game) => switch (game) {
  OnlineGame.judgeALot => 'Judge-a-Lot',
  OnlineGame.wrongos => 'Wrongos',
  OnlineGame.slangClash => 'Slang Clash',
  OnlineGame.roastAThing => 'Roast-a-Thing',
};

/// Games with approved shared rules. The server enforces the same list.
const onlineGames = [
  OnlineGame.judgeALot,
  OnlineGame.wrongos,
  OnlineGame.roastAThing,
];

String reasonLabel(ReportReason reason) => switch (reason) {
  ReportReason.harassment => 'Harassment or bullying',
  ReportReason.hate => 'Hate or discrimination',
  ReportReason.threat => 'Threat or violence',
  ReportReason.sexual => 'Sexual content',
  ReportReason.personalInfo => 'Personal information',
  ReportReason.other => 'Something else',
};
