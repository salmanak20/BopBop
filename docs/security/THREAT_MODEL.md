# Preliminary threat model

| Threat | Mitigation direction |
|---|---|
| Room-code guessing/replay | High entropy tokens, hashed at rest, throttling, expiry, revocation |
| Forged votes/state | Server-authoritative state machine, authorization and idempotency |
| Harassment through prompts/aliases | Input filters, report/block, limits, room host controls |
| Unsafe image sent to AI | Pre-provider image moderation; fail closed; no client provider keys |
| Secret extraction | Server-side secret manager, rotation, no secrets in binary/logs |
| Account-link takeover/progress loss | Re-authentication, explicit merge preview, audit and recovery design |
| PII in telemetry/content | Schema allowlists, redaction, short retention, access control |
| Cost abuse/AI spam | Quotas, per-account/device rate limits, spend alerts and kill switch |
| Child privacy exposure | Audience decision, minimal collection, age-appropriate controls, legal review |

This is a preliminary model. Perform architecture-specific threat modeling and security review before implementation and launch.
