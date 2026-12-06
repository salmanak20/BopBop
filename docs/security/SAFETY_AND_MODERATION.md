# Safety and moderation requirements

## Product rules
- Humor punches at situations and fictional objects, never protected identities or vulnerable individuals.
- No public feed, open chat, anonymous matching or voice/video in MVP.
- Private room access is unguessable, scoped, revocable and rate limited.
- Provide filtering, report, block and prompt response operations for user content, consistent with platform policies.

## Roasting pipeline
User selection → on-device resize and metadata removal → informed confirmation → secure upload → image moderation → server-side AI gateway → structured response validation → output moderation → result → transient deletion. Reject people/faces, minors, animals, documents, private screens and uncertain cases. Never send rejected image to generation provider.

## Operations
Maintain abuse categories, review queue, escalation and appeal path, incident owner, audit trail without retaining unnecessary content, vendor outage and kill switch. Set measurable response targets, retention durations and reviewer access controls before launch. For false positives, explain rejection and allow safe retry; do not expose moderation internals that enable bypass.
