# Changelog

All notable project changes are recorded here. This project has not released software.

## [Unreleased]

### Added
- Phase 10 documents: report, owner actions, release checklist and device test report.
- The owner's contact email, `support.bopbop@gmail.com`, in Settings and in the privacy policy draft.
- `tools/verify_release.test.mjs`: automated tests of the bundle check, with changed copies of a built bundle.
- Phase 9 documents: report, owner actions and device test report. The Play Console checklist separates what Google always asks from what depends on the app or account.
- `tools/qa_apk.mjs`, which builds the release version for testing on a phone. It is signed with the computer's debug key, so Google Play refuses it.
- Tests that every page fits split screens, foldables and tablets, also with large text, and that a double tap opens a page only once.
- Phase 8 documents: starting audit, device test report, owner actions and report. The phone procedure covers updates, TalkBack and connecting a phone; the Play Console checklist has an invitation and a feedback form for testers.
- `tools/signing/build_release.ps1`, which asks for the upload key password, builds the Play Store bundle and checks it, without writing the password anywhere.
- Phase 7 documents: owner decisions, Play Console checklist, data safety worksheet, bundle check and store graphics list.
- BopBop's own artwork: a mascot, a character for each game, an adaptive and themed launcher icon, and a matching splash screen. `tools/branding/generate.py` draws all of it.
- A question before leaving a game in progress, readable report reasons with a Cancel button, and an open-source licenses page.
- `tools/verify_release.mjs`, which inspects a built release bundle.
- Phase 6 documents for the offline release: store listing draft, privacy facts, signing guide and phone test procedure.
- Privacy policy screen, opened from Settings and Profile and readable offline. It is marked as a draft until the owner's details are filled in.
- In online games, the host can skip a disconnected player for one round.
- Online safety reminder before entering a room, confirmation before ending a game or removing a player, and accessibility tests for the main and online screens.
- Moderators can replace a reported nickname. Online text now refuses links, @handles and disguised contact details.
- Tests with several separate server processes, and a local load check.
- Phase 4 private online rooms for Judge-a-Lot, Wrongos and Roast-a-Thing, with lobby, voting, results, reconnection, reports, blocks and online data deletion. Off by default and tested only against local Firebase emulators; nothing is deployed.
- Trusted Firebase backend in `backend/firebase`: transactional commands, sanitized live room views, rate limits, moderation foundation and tests, including recorded games that keep its rules equal to the Dart engine.
- Phase 2 offline pass-and-play loops for Judge-a-Lot, Wrongos and Roast-a-Thing, plus solo/pass-and-play Slang Clash, with setup validation, rounds, voting or quiz scoring, results and replay.
- Phase 2 solo challenges, shared heuristic text validation, in-session local report/review controls and Google Play readiness notes; moderation remains prototype-only.
- Phase 3 provider-neutral auth, multiplayer and safety gateway contracts with room validation models; no online provider or cloud service is connected.
- Phase 3 backend comparison, proposed schema/API, security and moderation designs, and provider/emulator test plan.
- Shared in-memory game session rules and four-game domain/widget test coverage.
- Phase 2 implementation and limitations report.

### Changed
- The signing script opens the key before it builds, and checks that exactly this key signed the finished bundle.
- Git also ignores Firebase and Google Cloud settings, copied bundles and APKs, and Java crash dumps.
- Release builds open and check the upload key first: wrong password, wrong name, debug key, weak or short-lived key, or a key inside the project stops the build at once.
- Android's autofill service no longer reads nicknames and answers.
- The privacy policy draft and screen mention Android's own Copy and Share choices for selected text.
- The bundle check also records size and SHA-256, and compares libraries and pictures.
- The privacy policy draft moved to `docs/releases/`, and the store graphics to `docs/releases/store-assets/`.
- Release builds are left unsigned without the owner's upload key. They used to fall back to the debug key. The key can also come from environment variables.
- Nothing reachable from the Play Store app imports online code any more. The online test app has its own name and application ID.
- Gradle uses at most 2 GB of memory, so Android builds fit a computer with 8 GB.
- Settings and Profile no longer show placeholder text or a switch that did nothing.
- Online games go on when a player leaves, instead of being cancelled. A game still ends when fewer than two players remain.
- The main app no longer contains any Firebase code or asks for internet access. Online play is a separate project in `online/`, built with `tools/online_android.mjs`.
- Release builds use an upload key from `android/key.properties` when present. Android backups are off.
- Kotlin 2.4.10 for the current Firebase libraries; Kotlin incremental compilation is off to support projects and package caches on different Windows drives.
- The privacy screen describes online play instead when a build enables it.

### Fixed
- The right answer is no longer always the top choice in Slang Clash and solo Judge-a-Lot and Wrongos. Questions come in a random order, so all five Slang Clash questions can appear.
- The bundle check accepted a bundle signed by the expected key and also by another one. Without an expected fingerprint it no longer says that all checks passed.
- The bundle check refuses an unsigned bundle with added bytes or missing app code, and explains why it refuses an APK or a file that is not a bundle.
- The bundle check refuses a signed bundle from which a file was removed, or to which bytes were added at the end. It used to accept both.
- The release documents said the contact email and application ID could wait until the first upload. Google asks for both when the app is created.
- The store listing draft no longer promises Slang Clash turns for more than three players.
- The text filter no longer refuses "therapist", "a bit chilly", "this rap is terrible" and similar phrases, online or offline. Phase 5 had meant to fix "therapist".
- A failed release build no longer leaves an older bundle at the upload path, and a bundle that fails its checks is renamed.
- The bundle check refuses a signed bundle to which a file was added afterwards.
- Solo Slang Clash no longer offers to remove the only player.
- A mistake in the player names is always brought into view, also with a long list on a small phone.
- Screen readers no longer read the progress bar as a bare number.
- No green frame around the app when a physical keyboard is used.
- The first turn and a replay start at the top of the screen.
- Pages no longer end under the system buttons, or run under a camera cutout at the side.
- Judge-a-Lot's instructions described different rules from the ones the game uses.
- A tied round names everyone who scored, not only the first player.
- A quick double tap no longer answers or votes for the next player.
- The answer and nickname fields no longer accept emoji text that is then refused as too long.
- A reported entry stays hidden when the judge breaks a tie.
- Each turn starts at the top of the screen, and screen readers are told about new turns and results.
- Dialog buttons have enough contrast, and every report reason can be reached with large text.
- Switching tabs no longer piles up screens behind the Back button.
- The text filter no longer refuses ordinary phrases such as "grapes", "spicy", "this picture" and "finish it", online or offline.
- Long answers are shown in full on voting buttons, online and offline.
- Online rooms no longer sit on old information when live updates never start.
- Leaving an expired room no longer revives it or takes back a room code that a newer room is using.
- A deleted account's old sign-in token can no longer create or join rooms, and answers it left in earlier games are erased.
- Nicknames can no longer be invisible, or look the same as another player's.

### Foundation carried forward
- Flutter application shell, onboarding, home, game catalog, guest profile/settings, light/dark themes, reusable UI components and local onboarding/theme persistence.
- Flutter-generated Android host/Gradle project and Phase 1 implementation report.

### Updated
- Restored Flutter SDK command access through approved execution; generated the Android scaffold without overwriting Dart source or Phase 0 docs.
- Set Android compile/target API 36 and app ID `com.salmanak20.bopbop`; added cached `shared_preferences` for local persistence.

### Verification
- Phase 1 analysis, widget tests and debug APK build passed. At that time, Flutter doctor still reported pending Android SDK licenses; the Phase 2 environment now reports all licenses accepted.

## [Phase 0 strategy update]

### Updated
- Confirmed Google Play first, Android initial release, worldwide availability intended, mixed audience, and Flutter shared-codebase direction.
- Added current Google Play policy review and Android-first release strategy; child-safety and jurisdiction risks remain open.

## [0.0.0] — 2026-12-06

### Added
- Phase 0 product, brand, game, UX, architecture, privacy, moderation, policy and provider-evaluation documentation.
- Phase README and reusable phase template.

### Status
- Documentation foundation only; no application functionality implemented.
