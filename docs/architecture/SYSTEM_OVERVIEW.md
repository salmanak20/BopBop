# System overview (proposed)

```text
Flutter app (presentation, game modules, local cache)
        │ HTTPS / authenticated room channel
API and realtime gateway ── identity, room/game services, persistence
        │                                  │
AI gateway (Roast only)              moderation/report operations
        │
image safety → approved AI provider → output safety
```

Trust boundaries: device is untrusted; APIs validate every command; room membership is private and scoped; AI provider sees only approved transient inputs; operational console access is least privilege and audited. Platform/provider selection is unresolved. This diagram is a proposal, not deployed infrastructure.

Principles: guest-first; server-authoritative competitive state; modular games; no public feed; no public chat; explicit consent before image transfer or third-party AI processing; data minimization and deletion; observability without content logging.
