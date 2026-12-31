# Judge-a-Lot

**Tagline:** “Ridiculous cases. Extremely unserious justice.”

Players submit a harmless everyday dispute, make short arguments, vote, and receive a playful verdict. Solo mode uses curated fictional cases; private rooms allow bounded participant submissions. Never present verdicts as legal advice or target real people. Prohibit identifying details, threats, sexual content and protected-class attacks. Filter before reveal; support reporting and host removal, with rate limits. Core phases: case → arguments → vote → verdict → result. Server prevents self-voting and repeat votes; rules and player limits remain to be tuned. Child-safe content review applies to curated cases and user entries.

## Phase 2 local implementation
Local pass-and-play supports 2–8 distinct nicknames for three rounds. Every player submits one argument to each bundled fictional case, then all players cast one vote excluding their own submission. The judge rotates by round and breaks a tied vote; the selected argument earns one point. Solo uses curated two-option verdict challenges on fictional cases; selecting the authored preferred ruling earns one point, with feedback after each round. These offline rules are an implementation decision because the product spec only said “curated fictional cases.” This is never legal advice. Free text receives heuristic local checks; see [safety status](../security/SAFETY_AND_MODERATION.md).

## Authoritative-domain rule status (Phase 3F)

**Confirmed:** multiplayer has 2–8 participants, one bounded/safety-checked argument per participant, one vote for another visible argument, no self-vote, and one point to the top-voted author. Ties go to the rotating judge (`roundIndex % playerCount`), who selects one tied author. Solo authored verdicts award a point only for the keyed preferred choice.

The pure Dart command wrapper reuses `GameSession` for phase, vote and scoring rules while checking player identity, idempotency and expected version. It is not database enforcement. Unresolved: production moderation, skip/disconnect policy, and whether solo challenges belong in online rooms. Current local skip votes do not count in the tally.

## Online play (Phase 4)

Playable in private online rooms on the local emulators; not deployed. The [online multiplayer rules](MULTIPLAYER_RULES.md) cover the skip, disconnect, removal and completion questions listed above. The owner approved playing on after someone leaves; the others still await product approval.
