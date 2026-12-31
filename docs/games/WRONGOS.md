# Wrongos

**Tagline:** “Being wrong has never felt so right.”

Players answer a neutral prompt with a funny intentionally incorrect response. Solo mode pairs curated prompts with authored alternatives; private group mode collects answers, reveals them safely, and permits one vote per player excluding their own answer. Filter submissions before display; block slurs, sexual content, threats, personal data and targeted insults; report and remove entries and rate-limit submissions/votes. Avoid factual safety/medical/legal prompts. Phases: prompt → submit → moderated reveal → vote → score/result. Round timing and content pack licensing remain open.

## Phase 2 local implementation
Local pass-and-play supports 2–8 distinct nicknames for three rounds. Everyone submits a response of at most 140 characters to an authored neutral prompt. Players then vote once each, excluding their own answer; the top-voted response earns one point (all tied top responses earn a point). Solo presents a curated pair and asks the player to choose the deliberately wrong/funniest answer; the authored silly option earns one point and feedback follows. This offline interpretation operationalizes the documented curated alternatives. Avoid factual safety, medical or legal topics when extending the authored pack.

## Authoritative-domain rule status (Phase 3F)

**Confirmed:** multiplayer uses one bounded answer per player, one vote for another visible answer, no self-vote, and one point for every highest-vote tie. Solo awards a point only for the authored silly answer. The Dart command wrapper reuses existing rules and adds identity, duplicate-action, idempotency and version checks; no client score is accepted.

Unresolved: anonymous/simultaneous reveal, vote skip and disconnect behavior, moderation removals during voting, and completion with absent players. Current local code allows skipping and re-tallies after host removal; production policy needs definition.

## Online play (Phase 4)

Playable in private online rooms on the local emulators; not deployed. The [online multiplayer rules](MULTIPLAYER_RULES.md) cover the skip, disconnect, removal and completion questions listed above. The owner approved playing on after someone leaves; the others still await product approval.
