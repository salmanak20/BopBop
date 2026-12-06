# Product requirements — BopBop

## Vision and problem
BopBop makes it easy for people with different ages, backgrounds and senses of humor to enjoy short shared comedy games. Many party games require setup, niche knowledge, or public posting. BopBop should make the first laugh quick, with guest access and private rooms.

## Audience and personas
Confirmed intended audience: mixed, including children, teenagers and adults. This describes product intent, not the Play Console age groups, an age rating, or legal classification. Select only the target age groups for whom the eventual product is genuinely designed, tested and compliant; do not assume every available age group applies. Personas: (1) a solo player seeking a short laugh; (2) a host inviting family/friends; (3) a returning guest who wants progress preserved; (4) a parent evaluating safety and privacy. Do not infer team generation or identity from age or profiling.

## Platforms and release intent
Google Play is the primary launch platform and Android is the initial release. Worldwide distribution is intended, subject to country availability, legal review, localization, support readiness and service coverage. iOS is a future platform using the shared Flutter codebase where practical.

## Goals
- Reach a playable activity with low friction; guests can start without registration.
- Offer four distinct game formats, solo and supported private group play.
- Protect participants from harassment, unsafe imagery and unexpected disclosure.
- Permit optional account linking while preserving eligible guest progress.
- Keep game modules extensible and shared client code maintainable.

## MVP functional requirements
1. Guest start; optional account creation/linking with conflict resolution and consent.
2. Home/game catalog, profiles, basic progression, settings and accessible navigation.
3. Solo mode in four games; private room invite flow where specified in each game.
4. Room lifecycle, host controls, join code/link, participant list, turn/vote/round state, scoreboard and results.
5. User-initiated result sharing, with preview and removal of personal details.
6. Safety rules, report path, moderation, block controls wherever user content/users are exposed.
7. Roast-a-Thing image screening, server-side generation and output moderation before display.

## Non-functional requirements
- Server-authoritative multiplayer state; retry-safe commands and versioned game events.
- Least-privilege access, encrypted transport/storage, secrets only server-side.
- No image retention beyond processing by default; explicit, documented deletion if transient storage is used.
- Responsive UI; support screen readers, scalable text, contrast, reduced motion and non-color cues.
- Instrument only minimal, consented analytics; no ad/monetization SDK in initial MVP.
- Localize UI and moderation rules before expanding markets; locale-aware language and slang content.
- Define SLO, cost ceilings, recovery and retention after provider/scale choices.

## Content and safety
Family-friendly by policy, but no age rating implied. Humor targets fictional scenarios, objects or ideas; prohibit hateful, sexual, threatening or targeted personal attacks. See [safety requirements](../security/SAFETY_AND_MODERATION.md).

## Success measures (proposed)
Activation to first completed round, invited-player join completion, round completion, voluntary repeat play, crash-free sessions, moderation action rate and appeal/false-positive review. Define thresholds and lawful analytics basis before implementation.

## Expansion
New games register metadata and capability requirements through a stable game-module contract; game code cannot bypass shared identity, room, safety, telemetry or accessibility services.
