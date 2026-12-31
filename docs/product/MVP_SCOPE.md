# MVP scope

## In scope
- Four games: Judge-a-Lot, Wrongos, Slang Clash, Roast-a-Thing.
- Solo play; private multiplayer for games with defined group mechanics.
- Guest-first access; optional account registration/linking with eligible progress migration.
- Lightweight profile and progression, private invite rooms, scoreboard/results, user-initiated sharing, settings.
- Family-friendly content rules, reports and moderation controls.
- Android initial release on Google Play from a Flutter/Dart shared codebase; worldwide availability intended subject to regional review and readiness. iOS is future scope using shared code where practical.
- Mixed intended audience including children, teens and adults; the Play Console age groups are 9–12 and older (decided 2026-12-31). The content rating remains open and must be evidence-based.

## Explicit exclusions
Public social feed, open direct messages, random/anonymous matchmaking, voice/video chat, contact-book upload, location tracking, ads, paid power-ups, user-downloadable executable games, public accounts/creator marketplace, and production monetization.

## Acceptance outline
- Guest can enter and finish a supported game without providing email or phone.
- Account linking does not silently discard or overwrite eligible guest progress.
- Room access is private, revocable and rate-limited; server validates phase and votes.
- Result sharing requires an explicit user action and preview.
- No unrestricted public messaging, profiles or public content feed; private profiles and rooms use safe defaults.
- Unsafe content is blocked or held for review; report/block flows are reachable.
- Roast images and outputs pass documented moderation gates; provider credentials remain server-side.
- Accessibility, privacy, retention and deletion behaviors are specified before release.

## Deferred
Age classification, launch markets, account provider, retention values, moderation vendors, backend vendor, analytics provider and launch readiness require decisions before implementation/release.
