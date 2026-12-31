# Phase 3 moderation architecture proposal

## Status after Phase 5

| Part | Status |
|---|---|
| Report an answer or nickname; duplicates merged; server copies the reported text | Emulator-tested |
| Reported answer hidden for the reporter | Emulator-tested |
| Block, enforced on later joins in both directions | Emulator-tested |
| Host removes a member, who cannot return | Emulator-tested |
| Moderator queue; dismiss, remove an answer, replace a nickname, suspend up to 30 days | Emulator-tested, no screen |
| Report an answer whose author has left the game | Emulator-tested |
| Moderator access from an administrator-set claim only, never a stored role | Emulator-tested |
| Moderator second factor | Implemented; unit-checked only, no real second-factor sign-in |
| Append-only decision record | Emulator-tested |
| Automatic hiding for everyone after a report | Planned |
| Appeals, staffing, response targets, retention | Blocked: needs decisions. See [launch readiness](../security/ONLINE_LAUNCH_READINESS.md) |

The rest of this page is the original proposal. Its closing statements that no queue or endpoints exist are out of date.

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

## Online moderation implementation status

Firebase rules deny client writes to report/moderation documents. The local Functions POC currently provides no report, block, member-removal, moderator-decision, or audit RPC. No role is sourced from a client profile, but that is because moderator operations do not exist. Do not represent the moderation foundation as operational; server-owned moderator identity/MFA, report deduplication, retention, escalation, privacy controls and audit tests remain required.
