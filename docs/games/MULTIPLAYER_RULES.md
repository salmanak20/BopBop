# Online multiplayer rules

The rules the trusted backend enforces. They come from the four game specifications and the existing Dart engine (`GameSession`, `AuthoritativeGameEngine`). Where the specifications were silent, the entry says so and the choice is listed under [Needs product approval](#needs-product-approval).

The server implementation is [game_rules.js](../../backend/firebase/functions/src/game_rules.js) and [room.js](../../backend/firebase/functions/src/room.js). `test/backend_parity_test.dart` records games played by the Dart engine, and the backend unit tests replay them and compare every score, so the two rule sets cannot drift apart unnoticed.

## Shared rules

| Topic | Rule | Source |
|---|---|---|
| Players | 2–8, everyone in the room when the game starts. The host needs every member ready. | Game specs |
| Rounds | 3 | Phase 2 implementation |
| Submission | One per player per round, 1–140 characters, passes the text filter, cannot be changed | Game specs |
| Moving to voting | Automatic when the last player has submitted | Existing engine |
| Answer visibility | Hidden while anyone is still writing. Shown without names during voting. Names appear once voting ends. | Matches pass-and-play |
| Voting | One vote each, never for your own answer, cannot be changed | Game specs |
| Scoring | Automatic on the last vote. Clients cannot send or trigger scores. | Security requirement |
| Next round | Host only, after results | Existing engine |
| Final result | Highest total wins; equal totals share the win | Existing engine |

## Per game

| Game | Online | Tie for most votes |
|---|---|---|
| Judge-a-Lot | Yes | The judge picks one tied answer, which earns 1 point. The judge rotates each round in **join order**. |
| Wrongos | Yes | Every tied answer earns 1 point |
| Roast-a-Thing | Yes, with the bundled fictional objects only (no photos or AI) | Every tied answer earns 1 point |
| Slang Clash | **Blocked** (`game_not_available_online`) | Not defined |

Slang Clash stays solo and pass-and-play. Its specification does not define simultaneous answers, round completion, teams, ties or regional alternate meanings.

## Blocked commands

| Command | Response | Reason |
|---|---|---|
| `skipVote` | `rule_unresolved` | Pass-and-play allows skipping, but no online rule says how a skip affects completion or ties |
| `finalizeScores` | `server_only_operation` | Scoring is automatic |
| `selectGame` with Slang Clash | `game_not_available_online` | See above |

## Checked per game (Phase 5)

| Rule | Judge-a-Lot | Wrongos | Roast-a-Thing |
|---|---|---|---|
| One answer per player per round | Tested | Tested | Same code |
| Voting only by players in the game, once each | Tested | Tested | Same code |
| Names hidden while voting | Tested | Tested | Same code |
| Self-votes refused | Same code | Tested | Same code |
| Ties | Judge decides, tested | All tied answers score, tested | All tied answers score, tested |
| Judge rotation in join order | Tested, including departures | — | — |
| A player leaves | Tested | Tested | Same code |

"Same code" means the rule does not depend on the game and the recorded offline games cover it for all three. Slang Clash is refused by the server, tested.

## Leaving, disconnecting and removal

**Approved by the owner on 2026-12-31: the others play on without someone who leaves.** Before this, any departure cancelled the game.

| When they leave or are removed | What happens |
|---|---|
| While answers are being written | Their answer, if any, is discarded unseen. If everyone else has submitted, voting opens. |
| During voting | Their answer disappears, with every vote by or for them. Those voters vote again. If everyone else has already voted, the round is scored. |
| During a tie-break | Votes stand. Their answer can no longer win. If one tied answer is left, it wins. |
| They were the judge | The next player in join order takes over, and rotation continues from there. |
| After a round is scored | That result stands. |
| At any point | Their points leave the scoreboard, so they cannot win the game. They may rejoin from the lobby, unless the host removed them. |
| Fewer than two players remain | The game is cancelled and the unfinished round is not scored, because nobody could vote. |
| The host leaves | The room closes. There is no host transfer. |

The voting row copies the offline game, where removing an entry deletes the votes by and for its author (`GameSession.reviewReport`). The tie-break, judge and scoreboard rows are the smallest completion of "play on without them" and are [listed for confirmation](#needs-product-approval). Two side effects: when an answer disappears during voting, players can tell whose it was; and others can see who has to vote again.

Answers that were already shown stay reportable after their author leaves, until the room data expires.

## Skipping an absent player

**Approved by the owner on 2026-12-31: the host may skip a disconnected player for the rest of the round.** There is still no time limit, and nothing is skipped automatically.

The server allows it only when all of these are true:

- The host asks, about someone else in the room.
- The server has had no heartbeat from that player for 75 seconds. This is what the app shows as Disconnected, and neither side can fake it.
- The round is waiting for that player's answer, vote or judge's decision.
- At least two players who are not skipped would be left in the round.

| When they are skipped | What happens |
|---|---|
| While answers are being written | They have no answer or vote this round. Voting opens if everyone else has submitted. |
| During voting | They have no vote. The answer they already sent stays, and can win. |
| They are the judge, at any point | The next player in join order who is not skipped judges, and rotation continues from there. |
| They come back during the round | They can watch, and are told why they cannot act. |
| The next round starts | They are back in, with their points. The round waits for them again, so the host may need to skip them again. |
| Someone else then leaves, with fewer than two players still taking part in answering or voting | The game is cancelled, as when a player leaves. |

Two details complete the decision and are [listed for confirmation](#needs-product-approval): the answer already sent stays in play, and a two-player round cannot skip anyone, because the one player left could not vote. In that case the host can wait, remove the player or end the game.

Not covered: a player who stays connected but does nothing cannot be skipped. The host can remove them.

## Every absence case

The server decides every outcome below. Clients only display it. "Waits" means until the player returns, the host acts, or the room expires two hours after its last change.

| Case | Behavior today | Playable? | Scores valid? | Host can act? | Open decision |
|---|---|---|---|---|---|
| Player leaves | Others play on (above) | Yes, with 2 or more left | Yes | Not needed | None |
| Player loses connection | Keeps their place. Shown as Disconnected after about 75 seconds. The round waits. | Yes | Yes | [Skip them](#skipping-an-absent-player), remove them, or end the game | None |
| Player closes the app | Same as losing connection | Yes | Yes | Same | None |
| Player reconnects | Gets the current state. Answers and votes already sent still count. | Yes | Yes | Not needed | None |
| Player returns after the round ended | Joins the current round. They missed only rounds in which the host skipped them. | Yes | Yes | Not needed | None |
| Player removed by host | Same as leaving, and they cannot rejoin | Yes, with 2 or more left | Yes | It is the host's action | None |
| Player suspended by a moderator | Cannot act, but can leave. Still holds a place, so the round waits. | Yes | Yes | Remove them | [D4](#d4-suspended-players) |
| Player reported during a round | Nothing changes in the game. The entry is hidden on the reporter's device. | Yes | Yes | May remove them | None |
| No answer, or no vote, while connected | The round waits | Yes | Yes | Remove them, or end the game | [D1](#d1-time-limit) |
| Judge disconnects during a tie-break | The round waits | Yes | Yes | Skip or remove them; the next judge decides | None |
| Host disconnects | Answers and votes continue. Next round, skipping, removal and ending wait for the host. | Until the next host action | Yes | No one else can | None: [decided](#d2-absent-host) |
| Host leaves | Room closes for everyone. The game is not scored. | No | Unfinished game is lost | — | None: [decided](#d2-absent-host) |

## Needs product approval

Nothing here changes until the owner decides. Recommendations are not approved rules.

**Confirm:** the tie-break, judge and scoreboard rows of the leaving rule, and the two details named in the skipping rule.

### D1. Time limit

**Partly decided.** The host can now skip a disconnected player. Still open: whether a player who is connected but does nothing should ever run out of time. Today the host can only remove them.

| | No limit (today) | Automatic time limit |
|---|---|---|
| Player experience | No pressure, but a round can drag | Always moves on, with pressure |
| Fairness | Nobody loses a turn | Hard on slow readers, slow typists and poor connections |
| Abuse | Someone can stall on purpose until removed | Stalling is limited |
| Work | None | Medium: needs scheduled server work |
| Scores | Unchanged | Late players get no answer or vote that round |
| Reconnecting | Never penalized | Back in at the next round |

**Recommendation:** no limit until real playtests show a need.

### D2. Absent host

**Decided by the owner on 2026-12-31: keep it as it is.** The role is never passed on. If the host leaves, the room closes. If the host only disconnects, the room waits for them. The other players can still answer and vote, and can leave whenever they like. The room expires two hours after its last change.

The comparison the decision was based on:

| | Room depends on the host (today) | Pass to the next player in join order |
|---|---|---|
| Player experience | A game ends when the host leaves | The game survives |
| Fairness | Everyone loses their progress | Points are kept |
| Abuse | A losing host can end the room | A new host gains the power to remove people. In a private room this is a small risk. |
| Work | None | Medium |
| Scores | Unfinished game lost | Kept |
| Reconnecting | A disconnected host resumes | Must decide whether they get the role back |

### D3. Skipping a vote

Offline players can skip; online they cannot (`rule_unresolved`). Allowing it is fair and small to build, but needs a rule for a round where nobody votes. Offline, that round has no winner. **Recommendation:** allow it with the offline rule.

### D4. Suspended players

A suspended player keeps their place until the host removes them, and can still read the room. **Recommendation:** remove them from their rooms at once, using the leaving rules above. It protects the others, and there is no abuse risk because only moderators suspend.

### D5. Judge's own answer

In a tie that includes the judge's own answer, the judge may pick it. In a two-player Judge-a-Lot game every round ties, so the judge decides every round. This matches the offline game. **Recommendation:** require three players for online Judge-a-Lot, and let the next player judge when the current judge's own answer is tied.

### D6. Online Slang Clash

Blocked. It needs rules for simultaneous answers, round completion, teams, ties and regional meanings. **Recommendation:** keep it offline until those are written and reviewed by regional reviewers.
