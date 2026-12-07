# Phase 3 schema and API proposal

This is a logical PostgreSQL schema/API proposal, not a migration or deployed service. Exact types, indexing, storage region, retention and provider syntax are pending the approved provider spike.

## Logical schema

| Table | Fields / constraints |
|---|---|
| `profiles` | `user_id` (identity provider subject, PK), `alias`, `created_at`, `deleted_at`; no birthdate or contact data copied from Auth |
| `rooms` | `id` UUID PK, `code_hash` unique, `host_user_id`, `game_id`, `status`, `phase`, `version`, `expires_at`, `created_at`, `closed_at`; code lookup is rate limited |
| `room_members` | `(room_id,user_id)` PK, `alias_snapshot`, `role`, `ready`, `connected_at`, `left_at`; role assignment server-owned |
| `rounds` | `id` UUID PK, `room_id`, `round_number`, `prompt_id`, `phase`, `version`, timestamps; unique `(room_id,round_number)` |
| `submissions` | `id` UUID PK, `round_id`, `author_user_id`, bounded `body`, `state`; unique `(round_id,author_user_id)` |
| `votes` | `id` UUID PK, `round_id`, `voter_user_id`, `submission_id`, `created_at`; unique `(round_id,voter_user_id)`; no self-vote enforced transactionally |
| `reports` | `id` UUID PK, reporter subject, target subject nullable, content/room/round refs, category, status, created/reviewed timestamps; reporter and content access narrowly scoped |
| `blocks` | `(blocker_user_id,blocked_user_id)` PK, created timestamp; no self-block; server enforces effect |
| `moderation_actions` | immutable action ID, report ID, moderator subject, action/reason code, timestamp; content snapshots excluded unless legally necessary |
| `command_receipts` | `(user_id,idempotency_key)` PK, room ID, request hash, result version/status, expiry; prevents replay/duplicate command effects |

Room and round state changes, command receipt, vote finalization and score updates must share database transactions. Scoreboard may be derived or transactionally materialized from accepted votes; client never submits a score. Realtime events publish committed versions only. Index only approved query paths and expire closed rooms/member presence according to an approved retention schedule.

## HTTP command envelope

```json
{
  "idempotencyKey": "client-generated-random-value",
  "expectedVersion": 12,
  "type": "castVote",
  "payload": { "submissionId": "opaque-id" }
}
```

Return a current authoritative room snapshot/version or a typed conflict (`version_conflict`, `wrong_phase`, `not_member`, `not_host`, `duplicate_command`, `invalid_command`). A version conflict returns the fresh snapshot; clients must not blindly retry with an updated version unless the user action remains valid.

## Realtime event envelope

```json
{
  "roomId": "opaque-room-id",
  "version": 13,
  "eventId": "opaque-event-id",
  "type": "roundPhaseChanged",
  "occurredAt": "server timestamp",
  "snapshot": { "...": "authorized view only" }
}
```

Clients deduplicate by `eventId`/version, ignore stale events, and refetch a snapshot after a version gap or reconnect. Avoid transmitting hidden submissions before the reveal phase.

## API paths

See [Phase 3 architecture](../phases/phase-3/README.md#proposed-initial-api-surface) for route-by-route semantics. No endpoint currently exists.
