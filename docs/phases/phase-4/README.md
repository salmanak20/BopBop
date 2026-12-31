# Phase 3G + Phase 4 — Trusted backend and online multiplayer

> **Later changes:** [Phase 5](../phase-5/README.md) replaced the rule that cancelled a game when a player left, and tightened several checks. The results below are the Phase 4 record.

## Status: PARTIAL

Private online rooms work end to end against **local Firebase emulators**. Nothing is deployed, no cloud project exists, and online play is off in the default build. Production remains [blocked](../../security/ONLINE_LAUNCH_READINESS.md).

## Feature status

| Feature | Status |
|---|---|
| Create, join, lobby, ready, leave, remove member, close | Emulator-tested |
| Judge-a-Lot, Wrongos and Roast-a-Thing online: rounds, voting, ties, scores, final results | Emulator-tested |
| Slang Clash online | Blocked: multiplayer rules undefined |
| Skipping a vote online | Blocked: rule undefined |
| Transactions, version checks, retry receipts | Emulator-tested |
| Rate limits per player | Emulator-tested |
| Deny-by-default database rules; hidden answers and authors | Emulator-tested |
| Guest sign-in and session restore | Emulator-tested with the Flutter SDK |
| Email linking, collision handling, sign-in, recovery | Emulator-tested with the Flutter SDK; no screen, by design, until a privacy review |
| Live updates and reconnecting | Emulator-tested with the Flutter SDK in Chrome |
| Online screens | Implemented and verified by widget tests, plus one round played by hand in Chrome |
| Reports, blocks, moderator decisions | Emulator-tested; moderator has no screen |
| Moderator second factor, App Check, scheduled cleanup trigger | Implemented but not integration-tested |
| Account deletion | Emulator-tested |
| Android | Debug build works with Firebase included. Implemented but not integration-tested: never run on a device. |
| Inactive guest cleanup, data export, invite links, notifications | Planned |
| Cloud deployment, staffed moderation | Blocked: needs approval and decisions |
| Offline solo and pass-and-play | Implemented and verified; unchanged |

## Test evidence

Run on 2026-12-31. Each category proves only what its row says.

| Category | Result | What it shows |
|---|---|---|
| Unit (Node) | 11 of 11 | Room and game rules, including 42 games recorded from the Dart engine |
| Flutter unit and widget | 84 of 84 | Offline games, contracts, online controller and screens |
| In-memory simulator | Included in the Flutter count | Contract behavior only. **Not** backend evidence. |
| Emulator, over HTTP as an untrusted client | 40 of 40 (51 with the Node unit tests) | Authorization, privacy, races, retries, limits, moderation, deletion |
| Emulator, real Flutter SDK in Chrome | 11 of 11, four runs in a row | Adapters, live updates, reconnecting, restart |
| Local PostgreSQL (Supabase draft) | 12 of 12 | The alternative draft's SQL. Not Supabase itself. |
| Android build | Debug APK (arm64) built | Compiles with Firebase |
| Android device | **Not run** | |
| Real cloud, load, delay by region | **Not run** | |

Commands are in the [backend setup guide](../../../backend/firebase/README.md).

### Observed on the emulators

- A full three-player game took 15–21 seconds with everyone acting at once. Most of that is the emulator starting a process per simultaneous call. It says nothing about production speed.
- Several server instances handling one room at once would still be slowed by transaction back-off. This needs a staging measurement.

### Android build changes

- Kotlin moved from 2.2.20 to 2.4.10, because the current Firebase Auth library needs it.
- `kotlin.incremental=false`, because Kotlin's cache fails when the project and package cache are on different Windows drives.
- Debug builds allow plain HTTP, which the emulators use. Release builds do not get this setting.
- Firebase adds permissions for network state, wake lock, Google services settings and push messages. The app has no push feature, so review these before the Play listing.

## Known limitations

1. Everything in [launch readiness](../../security/ONLINE_LAUNCH_READINESS.md), above all children's privacy, moderation staffing and retention.
2. The [rules that need product approval](../../games/MULTIPLAYER_RULES.md#needs-product-approval). One absent player can stall a round.
3. A suspended or rate-limited guest can return with a new identity.
4. The text filter is a short English pattern list.
5. The backend ran on Node 26 here; its target is Node 22.
6. The Functions region is the `us-central1` default.
7. Hourly cleanup removes at most 200 expired rooms per run.

## Recommended next phase

1. Decide the product rules and the launch blockers that need people: age groups, legal review, moderation, retention.
2. Test on Android devices against the emulators.
3. With approval, create a **staging** project with a budget alert. Test App Check, moderator second factor, cleanup, delay, load and cost there.
4. Get an independent security review before any public release.
