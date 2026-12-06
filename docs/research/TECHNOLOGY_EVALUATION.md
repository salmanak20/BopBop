# Technology evaluation

## Mobile
Flutter/Dart is the confirmed direction: Android/Google Play first, shared codebase, and iOS as a future platform where practical. Validate accessibility, image-picker metadata behavior, Play SDK/policy requirements, app size, AAB/signing/release workflow and plugin maintenance before implementation. Flutter/Dart launchers were found on the inspection machine; exact versions remain unverified; this repository has no app.

## Backend
Compare Firebase, Supabase and custom API using realtime correctness, transactional scoring, guest identity migration, region/data-processing terms, deletion, observability, cost, portability and team skill. Firebase offers integrated managed services and published usage pricing, but usage/region can incur charges; free limits are not a forecast. [Firebase pricing](https://firebase.google.com/pricing), [Firestore billing](https://firebase.google.com/docs/firestore/pricing). No final vendor choice.

## Proposed direction
Managed backend may reduce early operations, provided all game transitions remain server validated and provider-specific code is isolated. Run a prototype and threat/data protection review before decision. Do not activate services in Phase 0.
