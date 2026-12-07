# Phase 2 — Core Game Experience

## Overall status: PARTIAL

Four offline game loops and solo entry paths are implemented. This phase remains partial: solo choices are locally authored design decisions, reporting is volatile and session-local, and the text filter is a heuristic rather than an operational moderation system. Roast-a-Thing photo screening and AI are deferred. This is not production moderation and does not establish child-facing or online readiness.

## Features implemented

- Shared in-memory `GameSession` rules engine: player/name validation, turn order, round state, one-vote-per-player checks, no self-votes, scoring, ties, completion and fresh-session replay.
- Judge-a-Lot: fictional case prompts, all-player short arguments, anonymous vote options, rotating judge tie-break and round/final scores.
- Wrongos: neutral prompts, bounded answer input, anonymous local voting, no self-vote and score ties.
- Slang Clash: solo or local pass-and-play, bundled multiple-choice questions, one point per intended answer and explanatory feedback.
- Roast-a-Thing: fictional inanimate-object prompts, bounded submissions and local voting. No photo is selected, uploaded or retained.
- Shared instructions, player setup, round progress, validation/error feedback, results, replay and home return, using the current BopBop theme and widgets.
- Solo flows: Judge-a-Lot selects a preferred playful verdict; Wrongos selects the deliberately wrong authored response; Roast-a-Thing writes a roast of a fictional object and receives a completion point; Slang Clash answers the existing authored quiz.
- Shared local checks reject blank/overlong input and a small set of obvious abuse patterns. Report controls hide entries for the round and offer host dismiss/remove actions.
- App-level navigation now opens playable screens. Game sessions and submissions exist only in memory.

## Game-by-game status

| Game | Implemented loop | Main limitation |
|---|---|---|
| Judge-a-Lot | Solo verdict choice or 2–8 player argument/vote/tie-break loop | Solo is a curated choice challenge, not open argument evaluation |
| Wrongos | Solo authored-answer selection or 2–8 player submissions/voting | Solo rewards selecting the authored silly wrong option |
| Slang Clash | Solo/pass-and-play prompt → answer → explanation/score → results | Five English questions; regional review and alternate meanings remain open |
| Roast-a-Thing | Solo authored fictional-object roast or 2–8 player submissions/voting | Solo earns a completion point; no external judge. Photo/AI pipeline deferred |

The concrete local rules are recorded in [Judge-a-Lot](../../games/JUDGE_A_LOT.md), [Wrongos](../../games/WRONGOS.md), [Slang Clash](../../games/SLANG_CLASH.md), and [Roast-a-Thing](../../games/ROAST_A_THING.md).

## Architecture and design decisions

- Kept the existing Flutter routes, preferences, onboarding, home, and themes.
- Added a plain-Dart rules model rather than introducing a state-management dependency.
- Reused one stateful screen for player setup, shared session progress, voting, round feedback, final scores, replay and return navigation.
- Used local authored prompt constants only; no external API, backend, account, tracking or network dependency was added.
- Kept transient submissions in memory and removed all state by creating a new session for replay.
- Limited aliases to 1–20 characters and free-text responses to 140 characters. Shared heuristic checks are best-effort local guardrails, not robust moderation.
- Adapted Roast-a-Thing to fictional objects so it remains playable offline without violating the no-AI Phase 2 boundary. Image safety and provider decisions remain future work.

## Files created and changed

- Added `lib/features/games/game_session.dart` and `lib/features/games/game_play_screen.dart`.
- Updated game routing/catalog description and `lib/shared/widgets/app_button.dart` to wrap long labels on narrow widths.
- Added `test/game_session_test.dart` and `test/game_play_test.dart`; updated `test/app_test.dart` for real gameplay navigation.
- Updated the root README, changelog, documentation index, mobile/game architecture, screen requirements, all four game specifications and safety/moderation status.
- Added this Phase 2 report.
- Added [Google Play readiness checklist](GOOGLE_PLAY_READINESS.md) and [testing record](TESTING.md).

## Validation

- See the current [testing record](TESTING.md) for final command results and widget coverage.
- Widget tests exercise all four solo completion/replay loops, all four pass-and-play loops, reporting/category selection, hiding, host dismissal/removal, and vote skipping.
- Device check: `adb` is not installed/on PATH; `flutter devices` lists Windows, Chrome and Edge only. No Android device/emulator install or on-device gameplay test was possible.
- Production launch gaps are tracked in [Google Play readiness](GOOGLE_PLAY_READINESS.md).
- Narrow-screen widget flows passed at 320×568. No Android emulator or Android device was connected; manual Android play-through was not performed.

## Known limitations and deferred work

- Offline text checks can miss contextual, coded, multilingual, or obfuscated abuse and can produce false positives. They do not guarantee safety.
- Reports are held in memory for the current session on the device; no server receives them and no trained moderation team reviews them. Host remove/dismiss is a local session action.
- Solo challenges are locally authored design decisions, not a backend-driven opponent or human adjudication.
- Roast-a-Thing photo selection, consent, metadata stripping, image rejection, AI generation, output moderation, deletion assurance, provider choice and cost limits are not implemented.
- Slang Clash ships five English idiom/slang entries, with the first three used by the default three-round session. Regional context/editorial validation, alternate accepted meanings, reporting and team play remain open.
- Only automated narrow viewport coverage was performed; no physical Android device/emulator or assistive-technology review was available.
- No account, persistence, online multiplayer, backend, analytics, store release or iOS work is included.

## Git

- Branch at start: `master` (tracking `origin/master`); working tree was clean before Phase 2 edits.
- Commit: none. Per the Phase 2 instructions, incomplete acceptance criteria must not be represented by a completion commit. Changes remain local for review.
- Push: not performed.

## Remaining blockers and decisions

1. Production reporting needs a backend, moderation queue, response/appeal operations, retention policy and abuse monitoring.
2. Review and playtest the authored solo challenge rules with product/editorial reviewers.
3. Complete regional editorial review for the Slang Clash pack.
4. Approve photo processing consent, safety, provider, retention and privacy design before any Roast-a-Thing image/AI work.
5. Perform Android device, accessibility and broader theme review, and complete Play privacy/data-safety/age-rating disclosures before release.

Phase 2 is **PARTIAL**. Do not proceed to Phase 3 based on this report.
