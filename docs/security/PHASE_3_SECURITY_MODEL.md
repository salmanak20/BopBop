# Phase 3 security model (proposed)

## Control status after Phase 4

| Control below | Status |
|---|---|
| 1. Default deny | Emulator-tested for outsider, former member, blocked player, guest and host |
| 2. Verified identity, payload, phase, membership, idempotency, version | Emulator-tested |
| 3. Unique submissions and votes, no self-vote, scored once | Emulator-tested |
| 4. Rate limits | Emulator-tested per player ID. Guest creation and recovery limits: planned |
| 5. No administrator credentials in the app | Implemented; no such credential exists yet |
| 6. Restricted reports, no player text in logs, audit records | Emulator-tested, except log content, which was reviewed in code only |
| 7. Retention and deletion | Deletion is emulator-tested. Retention periods: blocked on decisions |
| 8. Threat model for linking, takeover, collusion and moderator compromise | Planned. An independent review is needed. |

Known weaknesses: a suspended guest can start again with a new identity; per-player limits have the same gap; App Check is configured but has never run.

## Trust boundaries

- Flutter client, local storage, client clock and client-supplied role/state are untrusted.
- Identity provider authenticates principals; BopBop authorization still checks room membership and action permissions.
- Room API/transaction layer is the sole authority for phases, votes, scores and host-only actions.
- Realtime layer is a transport for scoped views. It cannot grant membership by channel name or room code alone.
- Moderator console is a separate trusted surface with MFA and server-side roles. Never ship a moderator secret or grant from a profile field editable by a client.

## Required controls before production integration

1. Default deny for database/API/realtime access; test all policy rules for outsider, former member, blocked user, guest and host roles.
2. Authenticate every command, bind to current identity, validate payload/phase and membership server-side, and use idempotency plus optimistic version checks.
3. Use transactional constraints for unique membership, submissions and votes; prevent self-votes and duplicate score awards.
4. Rate limit account creation, room-code lookup, joins, commands, reports and recovery. Use expiring random codes and anti-enumeration responses.
5. Keep provider admin/service-role credentials in server secret storage, rotate them and audit access.
6. Restrict report/moderation data and avoid content in logs. Audit moderator actions without granting ordinary clients queue access.
7. Define retention/deletion across primary DB, backups, analytics, logs and processors; document any safety/legal hold exceptions.
8. Threat-model account linking, guest takeover, room hijack, replay, vote collusion, report spam, moderator compromise and data export/deletion.

## Privacy and retention decisions still needed

Choose the minimum identity method, email verification/recovery rules, region, data processors, room/content TTLs, report evidence retention, backup expiry, legal basis/consent and worldwide transfer safeguards. Do not collect birthdate by default. Establish account deletion in-app and on a public web route if accounts become available. Evaluate child-directed requirements before choosing any SDK or analytics package.

No production security controls have been deployed or penetration-tested. See [Phase 3 schema/API](../architecture/PHASE_3_SCHEMA_API.md) and the [Phase 3 implementation status](../phases/phase-3/README.md).
