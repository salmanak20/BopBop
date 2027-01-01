# Slang Clash

**Tagline:** “Two generations. Zero shared dictionary.”

Players or mixed teams guess meanings of slang, idioms and cultural expressions. Team identity is chosen by players, never assigned from age or personal data. Include regional context, alternate accepted meanings and a respectful explanation after each round. Avoid presenting one culture or generation as a joke; review terms with regional editors and age-appropriate reviewers, and allow players to report offensive content. Private room or solo quiz; inclusive individual/team scoring. Locale coverage and editorial review remain open.

## Phase 2 local implementation
Solo or pass-and-play supports 1–8 distinct nicknames. Three rounds show authored multiple-choice idiom/slang questions, award one point for the intended answer, and reveal a brief explanation before continuing. Each game draws three of the five questions at random and mixes their choices. Bundled prompts avoid age-based team assignment and note that usage varies by context. The initial pack is English-only and not yet reviewed by regional editors; broader locale claims and expanded slang content are deferred.

## Known limitation: turns are uneven

A game always has three rounds, and one player answers in each. Checked in Phase 9 with the app's own rule code:

| Players | Turns, in the order of the names |
|---|---|
| 1 | 3 |
| 2 | 2, 1 |
| 3 | 1, 1, 1 |
| 4 to 8 | 1, 1, 1, then **none** for everyone else |

With four or more players, the others can never score, though the app lets them join. With two, the first has one more chance to score. The other three games give everyone the same number of turns. Nothing crashes, so it does not block the internal test. The rules were left as they are; changing them is [the owner's decision 21](../releases/PHASE_9_OWNER_ACTIONS.md#needed-later).

## Authoritative-domain rule status (Phase 3F)

**Confirmed:** an authored quiz choice earns one point only when it matches the keyed intended answer; incorrect answers earn none, and an explanation follows. The Dart engine supports solo quiz answers with actor identity, phase, version and idempotency validation.

**Unresolved:** the specification says solo or pass-and-play, not online multiplayer. It does not define simultaneous answers, shared round completion, team aggregation, answer visibility, tie handling or regional alternate meanings. The engine rejects multiplayer Slang Clash sessions instead of inventing those rules. Editorial alternate-answer review remains open.

## Online play (Phase 4)

Slang Clash is **not available online**; the backend refuses it. See [online multiplayer rules](MULTIPLAYER_RULES.md).
