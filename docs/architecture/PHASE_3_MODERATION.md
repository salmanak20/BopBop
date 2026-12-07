# Phase 3 moderation architecture proposal

The Phase 2 report manager is an in-memory local prototype. Production reports must be written to a durable backend; local hiding is a responsiveness affordance only.

## Flow

1. Client submits `ContentReportRequest` with opaque content/round/room reference and reason category.
2. Server authenticates reporter, verifies current/past room membership and reference ownership, applies report rate limits and deduplicates repeated reports for the same reporter/target.
3. Server creates a private report record and applies policy-defined quarantine/hide behavior. Other participants receive updated safe content state.
4. Restricted review queue is available only to designated moderator accounts with MFA and least-privilege roles.
5. Moderator records reason-coded dismiss/remove/warn/suspend action; immutable audit record captures actor, time, target, report reference and policy version without copying excess content.
6. Appeals/escalation, incident procedures, response targets and retention/deletion are handled by an operational team. Block is an independent user action and server-enforced relationship.

## Categories

Harassment/bullying, hate/discrimination, threat/violence, sexual content, personal information, spam/other. Do not tell the reported user who filed a report. Keep report history private and expose only clear receipt/status to the reporter if product/legal review approves.

## Abuse prevention and access

Per-user/device/IP limits, duplicate suppression, suspicious-report detection, bounded optional context, strict room/content reference checks, moderator MFA, audited access, separation of moderator and app identities, alerting and incident escalation. No unmoderated content is exposed through a public feed; rooms remain private. Client-only filter, client role fields, and hiding a row do not satisfy server moderation.

No persistent queue, block endpoint, moderator tools, response operation or service exists yet.
