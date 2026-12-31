# Online backend reference (Firebase)

What is built in [backend/firebase](../../backend/firebase/README.md) , `lib/features/online` and the separate [online](../../online) project. For what has and has not been verified, see the [Phase 5 report](../phases/phase-5/README.md). Nothing here is deployed.

## Shape

```mermaid
flowchart LR
  UI[Online screens] --> C[OnlineRoomController]
  C --> I[Provider-neutral gateways]
  I --> A[Firebase adapters]
  A -->|commands| F[Callable Functions]
  F -->|transaction| P[(Private room state)]
  F -->|same transaction| V[(Sanitized room view)]
  V -->|live listener, members only| A
```

- Functions are the only writers of game state. Screens never touch the database.
- `rooms/{id}` holds secrets such as hidden answers and who wrote what. No client can read it. `roomViews/{id}` holds what every member may see.
- The Firebase adapters live in `online/`, a small Flutter project that depends on the main app. The main app never refers back to it, so the Play Store build contains no Firebase code. `test/offline_app_test.dart` guards this.
- Offline games do not use any of this. Without build configuration the app has no online entry and never contacts Firebase.

## Commands

| Callable | Who | Notes |
|---|---|---|
| `createRoom` | Signed-in player whose account still exists | Idempotent. Six-character random code. |
| `joinRoom` | Signed-in player whose account still exists | Failed attempts count toward the limit. An unknown, expired, blocked or in-progress room all look the same. |
| `applyRoomCommand` | Member | `setReady`, `submitAnswer`, `castVote`, `judgeDecision`, `leave`; host only: `selectGame`, `start`, `startRound`, `skipPlayer`, `endGame`, `removeMember`, `closeRoom` |
| `getRoomSnapshot` | Member | Current authoritative state |
| `getCommandStatus` | Caller's own key | Whether a command whose response was lost took effect |
| `submitReport`, `blockPlayer`, `unblockPlayer` | Signed-in player | The server looks up the reported text itself |
| `listReports`, `moderateReport` | Moderator claim, plus second factor outside the emulator | Dismiss, remove an answer, replace a nickname, or suspend. No screen exists. |
| `deleteAccount` | The account holder | Registered accounts need a recent sign-in |
| `purgeExpiredData` | Scheduler | Hourly |

Every room command runs in this order: verified identity → payload shape → earlier receipt → membership → not suspended → room open → expected version → rate limit → host, phase and rule checks → state, view and receipt written in one transaction.

A command carries `roomId`, `type`, `value`, `expectedVersion` and `idempotencyKey`. It has no field for a player ID, role or score.

### Errors

Each error has a stable `reason`. The main ones: `authentication_required`, `account_missing`, `not_a_member`, `host_required`, `wrong_phase`, `version_conflict`, `duplicate_submission`, `duplicate_vote`, `self_vote`, `player_connected`, `not_waiting_for_player`, `too_few_to_skip`, `skipped_this_round`, `link_not_allowed`, `personal_info`, `idempotency_key_reused`, `rotating_judge_required`, `rate_limited`, `room_unavailable`, `room_full`, `room_closed`, `alias_taken`, `player_suspended`, `rule_unresolved`, `game_not_available_online`. `not_a_member` is also the answer for a room that does not exist, so room IDs cannot be probed.

## Data

| Collection | Contents | Client access | Expiry |
|---|---|---|---|
| `rooms` | Full state, including hidden answers | None | 2 h after the last change |
| `roomViews` | Sanitized state | Members: read one | With the room |
| `roomViews/*/presence` | Last heartbeat | Members read; a player may only update their own time, at most every 10 seconds | With membership |
| `roomCodes` | Code → room | None | With the room |
| `rounds` | Rounds whose answers were shown: scored, voided, or still open after someone left. Answers, votes, scores. | None | 2 h |
| `commandReceipts` | Key hash, request fingerprint, resulting version | None | 24 h |
| `rateLimits` | Attempt counters | None | End of window |
| `players` | Opaque ID, last activity, suspension | None | **Not set** |
| `players/*/blocks` | Who this player blocked | Owner reads | With the player |
| `reports` | Reporter, target, copied text, reason, status | None | **Not set** |
| `moderationActions` | Append-only decisions | None | **Not set** |
| `auditEvents` | Room created/closed, game started/ended, member left/removed/skipped, with opaque IDs | None | **Not set** |

Rules deny everything not listed. The four unset retention periods are a [launch blocker](../security/ONLINE_LAUNCH_READINESS.md).

## Authentication lifecycle

| Step | Behavior |
|---|---|
| Offline play | No account, no network |
| First online action | Anonymous guest identity |
| Restart | The SDK restores the session and the app returns to the last room if it still exists |
| Linking email | Keeps the same player ID. If the email is already used, it stops with an error and merges nothing. **Adapter only: no screen.** |
| Sign in, recovery, sign out | Adapter only: no screen. Recovery gives the same answer whether or not the email exists. |
| Deletion | "Delete online data" on the Play online screen |

A guest who reinstalls, clears app data or changes phone gets a new identity. There is no recovery without linking.

An ID token stays valid for up to an hour after its account is deleted or disabled, so creating and joining also check that the account exists. If the server says `account_missing`, the app starts again as a new guest, once.

## When a player leaves

The game goes on without them; the exact rules are in [multiplayer rules](../games/MULTIPLAYER_RULES.md#leaving-disconnecting-and-removal). One transaction removes them from the room, the game and presence, and settles the round if they were the last one missing. An answer that was already shown moves to a private `withdrawn` field and into the `rounds` record, so it can still be reported and moderated. Account deletion erases it from both.

## When the host skips a player

`skipPlayer` carries the player's ID, and follows the [skipping rule](../games/MULTIPLAYER_RULES.md#skipping-an-absent-player). Inside the transaction the server reads that player's heartbeat, which can only hold server time, and refuses unless it is at least 75 seconds old. The app uses the same number to show Disconnected, and a test keeps the two equal. If the player acts at the same moment, only one of the two succeeds. `round.skippedUids` tells everyone who is skipped, and empties when the next round starts.

## Synchronization

1. A command returns the new snapshot. Other members receive the same version through the listener.
2. Snapshots older than the one on screen are ignored.
3. On a version conflict the client fetches the current state. It resends only if the player's action still makes sense there.
4. If a response is lost, the client **does not resend**. It asks `getCommandStatus`, fetches a snapshot, and tells the player if the action did not go through.
5. While live updates are down, or have not started within about two seconds, the room shows as reconnecting and the client recovers with increasing delays. If commands work but live updates do not, it polls.
6. Heartbeats go out every 30 seconds, in documents that commands never lock while a player stays in the room.

| Word | Exact meaning |
|---|---|
| Connected | A heartbeat arrived within 75 seconds of the newest one in the room. It can be up to about 105 seconds out of date, because a new heartbeat must arrive for the comparison. |
| Disconnected | No heartbeat for longer than that. The player keeps their place. Nothing in the game changes unless the host skips them. |
| Reconnecting | About **this** device: live updates or a command response stopped, so the room on screen may be old. Game buttons are off until it recovers. |

An app in the background stops sending heartbeats, so its player soon shows as Disconnected. Until the first presence update arrives, the room shows no connection problem for anyone.

Commands for one room are queued within a server instance to avoid transaction back-off. Correctness across instances comes from the transaction and version check, not the queue. The tests run three separate server processes against one database, and stop a server right after it commits.

## Ending and expiry

A room expires two hours after its last change. Leaving, moderating or deleting an account in a closed or expired room does not extend it, and never takes back a code that a newer room may be using.

## Limits

Per player: create 10 per hour, join 20 per 10 minutes, commands 90 per minute, reports 20 per day, block 60 per hour. These count accepted commands and every attempt to create, join, report or block. A looser guard of 300 calls a minute per player and server instance also counts refused calls; it limits cost and is not exact. Limits follow the player ID, so new guest identities start fresh. App Check and [sign-up quotas](https://firebase.google.com/docs/auth/limits) (100 new accounts per hour per IP address) are the intended defense and are untested here.
