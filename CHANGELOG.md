# Changelog

All notable project changes are recorded here. This project has not released software.

## [Unreleased]

### Added
- Phase 2 offline pass-and-play loops for Judge-a-Lot, Wrongos and Roast-a-Thing, plus solo/pass-and-play Slang Clash, with setup validation, rounds, voting or quiz scoring, results and replay.
- Phase 2 solo challenges, shared heuristic text validation, in-session local report/review controls and Google Play readiness notes; moderation remains prototype-only.
- Phase 3 provider-neutral auth, multiplayer and safety gateway contracts with room validation models; no online provider or cloud service is connected.
- Phase 3 backend comparison, proposed schema/API, security and moderation designs, and provider/emulator test plan.
- Shared in-memory game session rules and four-game domain/widget test coverage.
- Phase 2 implementation and limitations report.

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
