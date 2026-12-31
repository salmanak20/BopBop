# Decisions log

| Decision | Status | Reference |
|---|---|---|
| Product name BopBop; tagline Play. Laugh. Repeat. | Accepted by brief | [ADR-0001](ADR-0001-BOPBOP-BRAND.md) |
| Google Play first; Android initial release | CONFIRMED | [Release strategy](../research/RELEASE_STRATEGY.md) |
| Worldwide availability intended | CONFIRMED intent; per-country readiness open | [Release strategy](../research/RELEASE_STRATEGY.md) |
| Mixed audience including children, teens and adults | CONFIRMED; all ages chosen for the first release, 2026-12-31 | [ADR-0002](ADR-0002-TARGET-AUDIENCE.md) |
| Flutter/Dart shared codebase; iOS future platform | CONFIRMED direction | [ADR-0003](ADR-0003-MOBILE-ARCHITECTURE.md) |
| Guest-first, optional accounts; preserve eligible progress | Product requirement | [ADR-0002](ADR-0002-TARGET-AUDIENCE.md) |
| Play Console age groups: 9–12, 13–15, 16–17, 18 and over | ACCEPTED 2026-12-31 by the project owner; not yet tested with children | [Assessment](../security/CHILD_SAFETY_AND_PRIVACY_ASSESSMENT.md#audience-all-ages) |
| Final content rating | UNRESOLVED | [Policy research](../research/APP_STORE_POLICY_RESEARCH.md) |
| Formal Families Policy checklist and jurisdiction legal review | UNRESOLVED | [Policy research](../research/APP_STORE_POLICY_RESEARCH.md) |
| Data residency, processor/transfer decisions | UNRESOLVED | [Backend evaluation](../architecture/BACKEND_ARCHITECTURE.md) |
| Brand/trademark clearance | UNRESOLVED | [Brand guidelines](../product/BRAND_GUIDELINES.md) |
| Firebase as the online backend for local development | ACCEPTED 2026-12-31 by the project owner; no cloud project, billing or deployment approved | [ADR-0004](ADR-0004-BACKEND-AND-AI.md) |
| The offline release contains no Firebase code; online play is a separate project | ACCEPTED 2026-12-31 by the project owner | [Online backend](../architecture/ONLINE_BACKEND.md#shape) |
| Production cloud project, region and budget | UNRESOLVED | [Launch readiness](../security/ONLINE_LAUNCH_READINESS.md) |
| Online games go on when a player leaves | ACCEPTED 2026-12-31 by the project owner; details to confirm | [Multiplayer rules](../games/MULTIPLAYER_RULES.md#leaving-disconnecting-and-removal) |
| Host may skip a disconnected player for one round | ACCEPTED 2026-12-31 by the project owner; two details to confirm | [Multiplayer rules](../games/MULTIPLAYER_RULES.md#skipping-an-absent-player) |
| The host role is never passed on; the room closes when the host leaves | ACCEPTED 2026-12-31 by the project owner | [Multiplayer rules](../games/MULTIPLAYER_RULES.md#d2-absent-host) |
| Online time limits, vote skipping, suspended players, judge's own answer | TECHNICAL DEFAULTS; product approval needed | [Multiplayer rules](../games/MULTIPLAYER_RULES.md#needs-product-approval) |
| AI provider | UNRESOLVED | [ADR-0004](ADR-0004-BACKEND-AND-AI.md) |
