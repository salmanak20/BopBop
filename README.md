# BopBop

**Play. Laugh. Repeat.**

BopBop is an Android-first comedy arcade for solo play and private play with friends and family. This repository contains the Flutter UI foundation and Phase 0 planning documentation. Game mechanics and backend services are not implemented.

## Product vision

Make shared laughter easy across generations through short, approachable games with distinct comedic identities and strong privacy and safety defaults.

## Platforms and technology direction

- First release: Android on Google Play, intended for worldwide availability.
- Intended audience: mixed audience including children, teenagers and adults. Exact Play Console age groups and final content rating remain unresolved and must reflect the users the product is genuinely designed and tested for.
- Client: Flutter and Dart shared codebase; iOS is a future platform where practical.
- Backend and AI provider: not selected; see [technology evaluation](docs/research/TECHNOLOGY_EVALUATION.md) and [AI evaluation](docs/research/AI_PROVIDER_EVALUATION.md).
- Flutter 3.41.9 and Dart 3.11.5 are installed. The Android toolchain is configured; `flutter doctor -v` still requests Android SDK license acceptance.

## Initial game library

| Game | Premise |
|---|---|
| Judge-a-Lot | Ridiculous everyday cases, arguments, votes and unserious verdicts. |
| Wrongos | Funny incorrect answers to ordinary questions. |
| Slang Clash | Inclusive teams interpret slang and expressions across eras and cultures. |
| Roast-a-Thing | A safety-gated AI roast of an inanimate object photo. |

See the [game catalog](docs/product/GAME_CATALOG.md) and individual specifications in `docs/games/`.

## Architecture at a glance

The app shell, theme, onboarding, home, catalog placeholders and guest settings are implemented. Modular game features, backend identity/rooms, authoritative game state and the AI gateway remain proposals; they are not implemented. Details: [system overview](docs/architecture/SYSTEM_OVERVIEW.md), [mobile architecture](docs/architecture/MOBILE_ARCHITECTURE.md), [backend evaluation](docs/research/TECHNOLOGY_EVALUATION.md).

## Repository structure

```text
docs/product/       Product requirements, brand, scope, journeys, catalog
docs/architecture/  System, mobile, backend and data model proposals
docs/design/        Navigation and screen specifications
docs/games/         Four initial game specifications
docs/security/      Data inventory, safety and threat model
docs/research/      Platform, technology and AI research
docs/decisions/     ADRs and unresolved decisions
docs/phases/        Phase completion records
docs/templates/     Reusable phase README template
```

## Development

Requirements: Flutter 3.41 or later (Dart 3.10+), Android SDK platform/build-tools, and Java 17 or later. The authoring machine has Flutter 3.41.9, Dart 3.11.5 and Java 21. Flutter tools were run with approved SDK-cache access; no system permissions or PATH configuration were changed.

Android host files are generated with Flutter 3.41.9. The Android application ID is `com.salmanak20.bopbop`; verify package availability and ownership before Play submission. Android compile/target API is 36, aligned with [Google Play's current new-app target requirement](https://support.google.com/googleplay/android-developer/answer/11926878). Run `flutter doctor --android-licenses` interactively and review/accept SDK terms before SDK doctor can report a clean Android toolchain.

Run:

```powershell
flutter pub get
flutter run
flutter analyze
flutter test
flutter build apk --debug
```

See [Phase 1 report](docs/phases/phase-1/README.md) for actual verification results and the remaining Android SDK license action.

## Documentation

Start at [documentation index](docs/README.md), then read [PRD](docs/product/PRD.md), [MVP scope](docs/product/MVP_SCOPE.md), [brand guidelines](docs/product/BRAND_GUIDELINES.md), [policy research](docs/research/APP_STORE_POLICY_RESEARCH.md), [privacy inventory](docs/security/PRIVACY_DATA_INVENTORY.md), and [decisions log](docs/decisions/DECISIONS_LOG.md).

## Release strategy

Android-first staged release plan and Play Console prerequisites are in [release strategy](docs/research/RELEASE_STRATEGY.md). Worldwide availability is an intention, not a legal-compliance claim or an automatic all-country rollout.

## Phase status

- Current phase: **Phase 1 — Flutter foundation and design system**.
- Completed: Phase 0 foundation and Phase 1 Flutter UI foundation (Phase 1 validation is partial; see [phase report](docs/phases/phase-1/README.md)).
- Upcoming: Phase 2 only after the SDK license action and remaining Phase 1 prerequisites are resolved. No game mechanics have started.
