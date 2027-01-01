# BopBop

**Play. Laugh. Repeat.**

BopBop is an Android-first comedy arcade for solo play and private play with friends and family. The Flutter app includes four offline solo game loops and local pass-and-play modes. Player text uses a limited local heuristic and session-only report/host controls; these are prototypes, not production moderation. Private online rooms exist in the code but are off by default and run only against local emulators; see the [Phase 5 report](docs/phases/phase-5/README.md). Account screens, staffed moderation and AI photo processing are not implemented.

## Product vision

Make shared laughter easy across generations through short, approachable games with distinct comedic identities and strong privacy and safety defaults.

## Platforms and technology direction

- First release: Android on Google Play, intended for worldwide availability.
- Intended audience: mixed audience including children, teenagers and adults. On Google Play this will be declared as ages 9–12 and older. The content rating is unresolved, and the app has not yet been tested with children.
- Client: Flutter and Dart shared codebase; iOS is a future platform where practical.
- Backend: Firebase, for [local development](backend/firebase/README.md) only; no cloud project. AI provider: not selected; see [technology evaluation](docs/research/TECHNOLOGY_EVALUATION.md) and [AI evaluation](docs/research/AI_PROVIDER_EVALUATION.md).
- Flutter 3.41.9 and Dart 3.11.5 are installed. The Android toolchain is configured; `flutter doctor -v` still requests Android SDK license acceptance.

## Initial game library

| Game | Premise |
|---|---|
| Judge-a-Lot | Ridiculous everyday cases, arguments, votes and unserious verdicts. |
| Wrongos | Funny incorrect answers to ordinary questions. |
| Slang Clash | Inclusive teams interpret slang and expressions across eras and cultures. |
| Roast-a-Thing | Players write playful one-liners about fictional inanimate objects and vote locally. |

See the [game catalog](docs/product/GAME_CATALOG.md), [Phase 2 implementation report](docs/phases/phase-2/README.md), and individual specifications in `docs/games/`.

## Architecture at a glance

The app shell, theme, onboarding, home, catalog, guest settings and local game sessions are implemented. Local session state is in memory and is not synchronized or persisted. Online rooms use a separate trusted backend, described in the [online backend reference](docs/architecture/ONLINE_BACKEND.md). The Roast-a-Thing photo/AI gateway remains a proposal. See [mobile architecture](docs/architecture/MOBILE_ARCHITECTURE.md) and [game module architecture](docs/architecture/GAME_MODULE_ARCHITECTURE.md).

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
backend/firebase/   Trusted online backend and its tests (local emulators)
online/             The app with online play, for local testing. Holds all Firebase code.
assets/             Mascot and game characters, drawn by tools/branding/
tools/              Brand artwork, signing, release bundle check, provider experiments
docs/releases/      Offline release: report, store listing, signing, privacy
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

To make and check a release bundle, see [signing](docs/releases/ANDROID_SIGNING.md). Without the owner's key the bundle is unsigned.

To try the release version on a phone, run `node tools/qa_apk.mjs` and follow the [phone procedure](docs/releases/DEVICE_TEST_PROCEDURE.md). That file is for testing only; Google Play refuses it.

See the [Phase 1 report](docs/phases/phase-1/README.md) for historical verification results. The current `flutter doctor -v` check reports all Android SDK licenses accepted; verify the application ID and release requirements before store work.

## Documentation

Start at [documentation index](docs/README.md), then read [PRD](docs/product/PRD.md), [MVP scope](docs/product/MVP_SCOPE.md), [brand guidelines](docs/product/BRAND_GUIDELINES.md), [policy research](docs/research/APP_STORE_POLICY_RESEARCH.md), [privacy inventory](docs/security/PRIVACY_DATA_INVENTORY.md), and [decisions log](docs/decisions/DECISIONS_LOG.md).

## Release strategy

Android-first staged release plan and Play Console prerequisites are in [release strategy](docs/research/RELEASE_STRATEGY.md). Worldwide availability is an intention, not a legal-compliance claim or an automatic all-country rollout.

## Phase status

- Current phase: **Phase 10 — Google Play internal testing preparation** (partial: no upload key, no signed bundle, no phone test, no Play Console app). See the [Phase 10 report](docs/releases/PHASE_10_REPORT.md) and the [owner's next steps](docs/releases/PHASE_10_OWNER_ACTIONS.md). Before it: [Phase 9](docs/releases/PHASE_9_REPORT.md), [Phase 8](docs/releases/PHASE_8_REPORT.md), [Phase 7](docs/releases/PHASE_7_REPORT.md) and [Phase 6](docs/releases/PHASE_6_REPORT.md).
- Online multiplayer: see the [Phase 4](docs/phases/phase-4/README.md) and [Phase 5](docs/phases/phase-5/README.md) reports. Not deployed, and not part of the Play Store app.
- Phase 1 validation was recorded as partial; the current environment now reports all Android SDK licenses accepted. Package ID ownership and release decisions remain open.
- See the [Phase 2 report](docs/phases/phase-2/README.md) for implementation and validation status.
