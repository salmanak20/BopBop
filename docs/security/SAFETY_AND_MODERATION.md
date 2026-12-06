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
