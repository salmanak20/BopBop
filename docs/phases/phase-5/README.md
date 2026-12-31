# Phase 5: Multiplayer hardening and launch readiness

## Status: PARTIAL

Online play is stricter, better tested and more accessible, and the owner's leaving rule is in place. It is still **off by default, undeployed, and never run on an Android phone**. Several rules, safety and legal decisions are open, so it must not be released.

Why not complete: no phone was connected; the rules in [Needs product approval](../../games/MULTIPLAYER_RULES.md#needs-product-approval) are undecided; there is no moderation service, finished privacy policy or legal review; and nothing has run in a real cloud project.

## What changed

| Change | Why |
|---|---|
| Games go on when a player leaves | Owner's decision, 2026-12-31. A departure used to cancel the game for everyone. |
| The Play Store app contains no Firebase code and has no internet access | Owner's decision, 2026-12-31. Children are in the audience, and Google restricts which SDKs such apps may contain. |
| The host can skip a disconnected player for one round | Owner's decision, 2026-12-31. One missing player used to hold up everyone. |
| The app notices when live updates never start, says Reconnecting and fetches the room itself | One SDK check stalled on an old room. The app watched only for updates that stopped, not for ones that never began. |
| Answers stay reportable after their author leaves | Leaving could otherwise be used to avoid a report |
| A deleted account's old sign-in token is refused when creating or joining | Tokens stay valid for up to an hour |
| Deletion also erases answers in games the player had already left | They were missed before |
| Expired rooms are not revived, and do not take back a reused code | Two rooms could have claimed one code |
| Online text refuses links, @handles, disguised contact details and invisible characters | Contact details could get through |
| Ordinary phrases such as "grapes" and "finish it" are accepted | The filter refused them, offline too |
| Nicknames cannot be invisible, look like another player's, or suggest staff | Impersonation |
| Moderators can replace a nickname | Only answers could be removed |
| A looser limit that also counts refused calls; heartbeats at most every 10 seconds | Refused calls cost money too |
| Safety reminder before entering a room | Google's Families policy asks for one |
| Confirmation before ending a game or removing a player; spoken notices; long answers shown in full | Accessibility and mistakes |
| Android backups off; optional upload key for release builds | Guest identity stays on the phone; no key belongs in Git |

Offline play is affected in two ways only: the filter fix and the taller voting buttons.

## Test results

Run on 2026-12-31. Emulator results show the logic is correct. They say nothing about cloud speed, capacity or cost.

| Check | Command | Result |
|---|---|---|
| Static analysis | `flutter analyze`, here and in `online` | Passed, no issues |
| Flutter unit, widget and accessibility tests | `flutter test --reporter expanded` | Passed, 94 of 94, including two that keep Firebase and network access out of this app |
| Firebase adapter tests | `flutter test` in `online` | Passed, 6 of 6 |
| Room, game and text rules | `npm test --prefix backend/firebase/functions` | Passed, 34 of 34 |
| Backend against emulators | [Full backend command](../../../backend/firebase/README.md#tests) | Passed, 89 of 89: 55 over HTTP plus the 34 above |
| Real Flutter SDK in Chrome | `node tools/online_check/run.mjs` | Passed, 11 of 11. One earlier run failed a check, which led to the live-update fix above. It has passed twice since. |
| Supabase draft on PostgreSQL | `node tools/backend_poc/supabase/local_pg/run_scenarios.mjs` | Passed, 12 of 12 |
| Offline release bundle, online debug APK | See [Android](#android) | Both built |
| Whitespace | `git diff --check` | Passed |
| Formatting | `dart format --output=none lib test online` | Three older files differ from the current formatter. Left alone, because this phase did not touch them. |
| Secrets in changed files | Pattern search | None found |
| Links between documents | Script over all Markdown files | None broken |
| Android device, two-player device play | [Device test plan](DEVICE_TEST_PLAN.md) | **Blocked:** no phone connected |
| App Check, moderator second factor, scheduled clean-up trigger | Need a real project | **Not run** |
| Screen reader | Needs a device | **Not run** |

**One test was changed.** "disconnect: keeps retrying" failed once on a busy computer because it gave real timers 32 milliseconds. It now waits up to two seconds for the same result, and its assertions are unchanged.

**The stalled live update.** One check failed because a client stayed on an old room for 12 seconds. A temporary page that opened many three-player rooms reproduced this: some listeners opened and never delivered anything, probably because the browser limits connections. After the fix, clients whose listeners delivered nothing still reached the current room. A unit test covers it and failed before the fix.

### Local load check

`node backend/firebase/load/local_load.mjs`, 87 seconds. Every player joined, no command failed, and results matched for all players. Slow times come from the emulator starting a process for each simultaneous call, so they are **not** a forecast.

| Players | Rooms | Commands | Conflicts retried | Average | 95th percentile |
|---:|---:|---:|---:|---:|---:|
| 2 | 1 | 7 | 0 | 53 ms | 115 ms |
| 5 | 1 | 16 | 12 | 1,361 ms | 3,490 ms |
| 10 | 2 | 32 | 33 | 1,574 ms | 5,494 ms |
| 20 | 3 | 63 | 77 | 1,713 ms | 10,164 ms |

When everyone acts at once, conflicts are common and retried automatically. Measure this in a staging project before launch.

## Android

Since 2026-12-31 there are two apps in the project. The Play Store app is offline and contains no Firebase code. The online app, in `online/`, is for local testing.

| Check | Offline release bundle | Online debug APK |
|---|---|---|
| Command | `flutter build appbundle --release` | `node tools/online_android.mjs build apk --debug --dart-define=BOPBOP_BACKEND=emulator` |
| Result | Built 2026-12-31 15:45, 42 MB. This was before the privacy policy screen; rebuild it before use. | Built 2026-12-31 15:46, 155 MB |
| File | `build/app/outputs/bundle/release/app-release.aab` | `online/build/app/outputs/flutter-apk/app-debug.apk` |
| Firebase and Google Play services code | **None found** in its files, Android code or Dart code | Present |
| Permissions | None, apart from an internal one | Internet, network state, wake lock, Google services settings, push messages |
| Application ID and version | `com.salmanak20.bopbop`, 0.1.0 (1) | Same, so one replaces the other when installed |
| Android versions | Minimum API 24, target API 36 | Same |
| Plain HTTP | Not allowed | Allowed, for the emulators |
| Backups | Off | Off |
| Signed with | **Debug key, so Google Play will refuse it** | Debug key |

**Neither was installed or opened on a device.** Without the internet permission, Android itself stops the offline app from connecting to anything. The internal permission, `DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`, comes from an Android support library and is private to the app.

## Known limitations

- An absent host holds up the next round, and nobody can skip a missing player for them. The owner chose to keep this on 2026-12-31.
- A player who is connected but does nothing holds up the round until the host removes them.
- In a two-player round the host cannot skip, only wait, remove the player or end the game.
- A suspended guest can return with a new guest identity.
- The text filter covers a few English patterns and makes mistakes: "I beat you at chess" is refused.
- There is no screen for moderators, appeals or undoing a block.
- The character counter and the server count some emoji differently, so a very long answer full of emoji can be refused at the end.
- A person who had voted for a leaver must vote again, and others can see who that is.
- Accessibility was checked by automated tests and by reading the code. No screen reader was used.

## Environment

- **Java and spaces in the user name.** Android builds and the Firestore emulator need the setting in [backend setup](../../../backend/firebase/README.md#setup).
- **The Android SDK is borrowed.** `android/local.properties`, which is not in Git, points to the SDK inside the separate Planify project. If that project moves or is deleted, BopBop stops building. The SDK in the user folder has only platform tools.
- **Memory.** This computer has 8 GB, while `android/gradle.properties` lets Gradle use 8 GB. Run Android builds and the emulators one at a time.

## Decisions needed

Rules are in [Needs product approval](../../games/MULTIPLAYER_RULES.md#needs-product-approval) (D1 and D3–D6). The audience is [all ages](../../security/CHILD_SAFETY_AND_PRIVACY_ASSESSMENT.md#audience-all-ages); retention and moderation are in the [assessment](../../security/CHILD_SAFETY_AND_PRIVACY_ASSESSMENT.md#5-product-decisions-required). Store items marked Owner are in the [Play checklist](PLAY_STORE_CHECKLIST.md).

## Only possible with a real project or device

App Check, a moderator's second factor, the scheduled clean-up trigger, region delay, real load and cost, backups and restore, alerts, and the [device test plan](DEVICE_TEST_PLAN.md).

## Next steps

1. Run the device test plan on two or three phones.
2. Try the app with children aged 9–12, since that age group will be declared, then get legal and policy review.
3. Release the offline app first, once the store items are ready.
4. Only then consider a staging project with a budget limit.
