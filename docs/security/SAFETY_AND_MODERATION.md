# Safety and moderation requirements

## Product rules
- Humor punches at situations and fictional objects, never protected identities or vulnerable individuals.
- No public feed, open chat, anonymous matching or voice/video in MVP.
- Private room access is unguessable, scoped, revocable and rate limited.
- Provide filtering, report, block and prompt response operations for user content, consistent with platform policies.
- No unrestricted public profiles, public feed or public messaging. Private rooms are invite/code based with safe limits and host removal; no contact-book import.
- Child-facing experiences use age-appropriate content, privacy-preserving defaults, minimal personal data, no targeted advertising and no unnecessary persistent identifiers.

## Roasting pipeline
User selection → on-device resize and metadata removal → informed confirmation → secure upload → image moderation → server-side AI gateway → structured response validation → output moderation → result → transient deletion. Reject people/faces, minors, animals, documents, private screens and uncertain cases. Never send rejected image to generation provider.

## Operations
Maintain abuse categories, review queue, escalation and appeal path, incident owner, audit trail without retaining unnecessary content, vendor outage and kill switch. Set measurable response targets, retention durations and reviewer access controls before launch. For false positives, explain rejection and allow safe retry; do not expose moderation internals that enable bypass.

## Game-specific risk controls
- **Judge-a-Lot:** curated prompts first; sanitize submissions, prohibit identifying details, threats and discriminatory targeting; report and host-removal controls; prevent vote brigading.
- **Wrongos:** prompt allowlist and submission filter before reveal; block unsafe advice themes and insults; one eligible vote; detect spam/repeated abuse.
- **Slang Clash:** editorial review by locale; explain context and avoid stereotypes/slurs; player reporting; do not infer teams from age.
- **Roast-a-Thing:** reject uncertain/unsafe images before provider call; do not permit public uploads/results; moderate AI output; transient storage and deletion verification.

## Online play
Reports, blocks and moderator actions for online rooms are described in the [moderation status](../architecture/PHASE_3_MODERATION.md#status-after-phase-5). They are not an operating moderation service. The [child safety and privacy assessment](CHILD_SAFETY_AND_PRIVACY_ASSESSMENT.md) covers what is still missing. The section below covers offline play only.

## Phase 2 local build status
The Phase 2 prototype uses only authored, fictional prompts and volatile local player aliases/submissions. No submission, image, or identifier is sent or saved by the game session. Nicknames are length-checked and answers are capped at 140 characters. Roast-a-Thing currently uses fictional objects and has no photo picker or AI output.

Phase 2 now applies a shared local heuristic validator to player free text (empty/length bounds and a limited set of obvious abuse, slur, threat and personal-data patterns). It is not comprehensive: context, coded language, multilingual content and new bypasses can evade it, and benign text may be rejected. During local voting, players can flag a submission with a category; it is hidden pending host review, and the host can dismiss or remove it. If removal leaves no eligible choice, players may skip voting. Reports and actions exist only in the in-memory session on this device; no server or moderation team receives them. This is not production moderation. There is no persistent report history, user block, appeal path or operational review queue. Do not treat the build as approved for child-facing release or online play. Photo/AI roasting remains gated on separately approved consent, privacy, safety, provider and retention design.
