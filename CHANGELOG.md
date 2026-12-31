# Changelog

All notable project changes are recorded here. This project has not released software.

## [Unreleased]

### Added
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
- Online games go on when a player leaves, instead of being cancelled. A game still ends when fewer than two players remain.
- The main app no longer contains any Firebase code or asks for internet access. Online play is a separate project in `online/`, built with `tools/online_android.mjs`.
- Release builds use an upload key from `android/key.properties` when present. Android backups are off.
- Kotlin 2.4.10 for the current Firebase libraries; Kotlin incremental compilation is off to support projects and package caches on different Windows drives.
- The privacy screen describes online play instead when a build enables it.

### Fixed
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
