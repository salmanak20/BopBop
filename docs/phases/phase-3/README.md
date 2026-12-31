# Phase 3 — Backend and Online Multiplayer Foundation

## Status: SUPERSEDED BY THE PHASE 4 REPORT — PRODUCTION STILL BLOCKED

> **Historical record.** This page describes the project before the combined Phase 3G + Phase 4 work. For what exists now, see the [Phase 4 report](../phase-4/README.md). Statements below such as "not implemented" or "not selected" were true when written.

No provider SDK, credentials, cloud project, database, API service, or online multiplayer was added. Existing offline game sessions remain local and unchanged. `lib/features/backend/backend_contracts.dart` defines provider-neutral client interfaces and immutable validation models; they do not connect to a service or provide security by themselves.

Phase 3 includes a test-only in-memory gateway simulator and a local Firebase Auth/Firestore Emulator Suite check. Phase 3C confirmed Docker Desktop is installed but its Linux engine is stopped (engine pipe absent), and the Supabase CLI is unavailable. A local-only Supabase migration and a shared provider test matrix were prepared, but neither was executed. See [POC results and reproduction](POC.md) and the [Supabase local setup notes](../../../tools/backend_poc/supabase/README.md). The Firebase check uses Node REST calls against emulators, not Flutter Firebase SDK integration. No provider is approved for production.

## Architecture recommendation

**Preferred first implementation spike: Supabase (PostgreSQL, Auth, Realtime, Edge Functions), subject to a privacy/region/cost and threat-model review before any project is created.** Room state, memberships, rounds, votes, reports and moderation decisions are relational and need transaction boundaries, constraints and auditable history. Supabase supplies a managed Postgres database, Flutter client, Auth, Realtime and Row Level Security. Keep every game command behind server-owned functions/transactions; do not let clients write scores or arbitrary room state. Realtime carries authorized snapshots/events, not the source of truth.

Firebase is a strong alternative if implementation speed and Firebase's Flutter integration are more valuable than relational constraints: Auth supports anonymous sign-in and account linking; Firestore offers real-time listeners and offline support. To keep commands authoritative, use callable/HTTPS Cloud Functions and narrowly scoped Security Rules. Document read/write/listener billing and document-model query costs. A hybrid Firestore + Realtime Database introduces additional operational complexity for presence.

Do a short proof-of-concept comparing concurrent room commands, reconnect behavior, row-level authorization tests, data export/deletion, regional latency, abuse controls and projected bill before committing. Costs vary with selected region, workload and plan; free tiers are not a production estimate.

| Option | Strengths for BopBop | Main tradeoffs / controls |
|---|---|---|
| Firebase | Flutter SDK ecosystem; Auth guest-to-permanent credential linking; Firestore real-time listeners and offline client cache; managed scaling | Firestore is document-oriented; model/index carefully; listeners and document reads/writes drive spend; Security Rules are not business logic, so privileged commands still need trusted Functions; provider coupling |
| Supabase | PostgreSQL transactions, foreign keys and constraints; integrated Auth; Realtime; RLS policies; direct Flutter/Dart integration | Single project region means distant players may see higher latency; RLS and SQL functions need expert review; Realtime fanout and egress cost must be load-tested; paid plan and backups add baseline cost |
| Custom API + PostgreSQL + WebSocket gateway | Full control of protocol, placement, consistency, queueing and moderation operations; strongest portability | Highest engineering/security/on-call burden; must build auth integration, realtime scaling, abuse defenses, observability, backups and deletion processes; not appropriate to operate before staffing exists |

Sources consulted: [Firebase anonymous auth and account linking](https://firebase.google.com/docs/auth/flutter/anonymous-auth), [Firebase Firestore capabilities](https://firebase.google.com/docs/firestore/standard-edition), [Firebase security checklist](https://firebase.google.com/support/guides/security-checklist), [Firebase usage pricing](https://firebase.google.com/pricing), [Supabase Flutter quickstart and RLS](https://supabase.com/docs/guides/getting-started/quickstarts/flutter), [Supabase Realtime authorization](https://supabase.com/docs/guides/realtime/authorization), [Supabase Auth architecture](https://supabase.com/docs/guides/auth/architecture), [Supabase pricing](https://supabase.com/pricing).

Cost snapshot reviewed 2026-12-07: Firebase publishes no-cost quotas for some services and usage-based billing beyond them; Firestore bills for operations, storage and bandwidth, and Realtime Database for connections/storage/downloads. Supabase's current pricing page lists Free and Pro starting at $25/month; the free tier may pause inactive projects. These are not comparable total-cost estimates: workload, region, backups, egress, functions, email/SMS auth and moderation operations materially change spend. Set budget alerts and model active rooms, player count, event frequency, reads/listeners, retention and global egress before approving a provider.

## Offline compatibility

`GameSession` stays the offline rules engine. A future online application service can translate authoritative backend snapshots into the same game presentation concepts, but must not silently substitute local scoring for server scoring. When disconnected, online rooms become read-only/reconnecting; solo and pass-and-play remain available. Never queue a stale competitive command without its idempotency key and expected room version.

## Authentication lifecycle

1. Local offline play creates no account and remains available before or without sign-in.
2. Online play requests a provider-issued guest identity; guest IDs are opaque and backend scoped.
3. Registration/login runs through a trusted identity provider over TLS. Passwords never enter app preferences/logs or BopBop database tables.
4. Linking authenticates the existing guest and links a credential atomically. If the credential is already attached to another account, stop and show a merge preview; do not overwrite progress silently.
5. Session refresh/revocation is delegated to the identity SDK/provider. The app stores no raw refresh token itself; clear provider-managed session on logout.
6. Recovery is initiated through provider-controlled, rate-limited recovery flows. Avoid revealing whether an email exists.
7. Deletion revokes sessions, removes profile/progress, room membership and personal identifiers, and applies documented report/audit retention exceptions. Provide in-app plus public web request paths if accounts are offered.

## Multiplayer protocol sketch

```mermaid
sequenceDiagram
  participant A as Host client
  participant API as Authenticated command API
  participant DB as Transactional room store
  participant RT as Authorized realtime channel
  participant B as Player clients
  A->>API: create room (idempotency key)
  API->>DB: create room + host membership + expiry
  API-->>A: room code + snapshot version 1
  B->>API: join(code, alias, request key)
  API->>DB: validate code/expiry/capacity; insert member
  DB-->>RT: new versioned snapshot
  RT-->>A: room snapshot
  RT-->>B: scoped room snapshot
  A->>API: start(game, expectedVersion)
  API->>DB: authorize host + validate ready set + transition atomically
  DB-->>RT: phase event + new version
```

Room codes are short-lived join capabilities: rate limit lookup, store a hash or use an opaque random code, expire and revoke them. A code alone must never authorize reading an already joined room. Every command requires authenticated membership, an idempotency key, expected version and validated stage; server transaction decides outcome. Reconnect fetches a fresh snapshot and replays no unconfirmed command until idempotency status is known.

## Proposed initial API surface

| Operation | Authorization / semantics |
|---|---|
| `POST /v1/rooms` | Authenticated host; create room, host membership and expiry atomically; idempotent |
| `POST /v1/rooms:join` | Code + authenticated identity + alias; rate limited; return snapshot only after membership succeeds |
| `GET /v1/rooms/{id}` | Current room members only; no public room discovery |
| `POST /v1/rooms/{id}/commands` | Member-bound command; versioned/idempotent; host-only game selection/start/close enforced server-side |
| `GET /v1/rooms/{id}/events` | Private authorized realtime subscription; events carry sequence/version, not authority |
| `POST /v1/reports` | Authenticated member; category, room/round/content refs; server validates membership and deduplicates |
| `POST /v1/blocks` / `DELETE /v1/blocks/{user}` | User-scoped block list; impacts room invite/join and visibility policy |
| Moderator-only queue/actions | Separate trusted admin surface; MFA, role checks, audit and least-privilege; never shipped as a privileged mobile credential |

Payload schemas and status/error contracts must be finalized with the selected provider and API implementation. Do not expose report body or reporter identity to the reported user.

## Security and privacy baseline

- Deny access by default. Enforce membership and row/document policies on every read and write. Client hiding is not authorization.
- Service-role/admin secrets stay in server secret storage; no privileged key in Flutter assets, remote config or client config.
- Server validates alias/content length and content policy, command stage, player eligibility, host actions, scores and transitions.
- Idempotency keys prevent duplicate joins/submissions/votes; unique constraints enforce one eligible vote per member/round; transactions protect score finalization.
- Random room IDs, expiring join codes, per-identity/device/IP rate limits, abuse quotas, request size limits and anomaly alerts.
- Use TLS, provider encryption at rest, scoped access tokens, session revocation, MFA for moderators, audited moderator actions and segregated dev/staging/prod.
- Minimize identifiers; aliases are not real names. Do not collect birthdate by default. Avoid message bodies in operational logs; define retention, backup expiry, export, correction, deletion, legal-hold and incident workflows before launch.
- User reports, blocks and moderation history require restricted access and a reviewed retention schedule. Keep only the minimum evidence needed to investigate; disclose retention.
- Worldwide launch requires a chosen data region, subprocessor/transfer review, latency tests, localized safety rules/support and legal review. Mixed child/adult audience creates additional privacy and platform obligations.

## Moderation operations design

Online reports are durable server records scoped to content, room/round, category, reporter and status. Client may immediately hide content locally, but server policy determines quarantine/removal for every participant. Block is distinct from report: a user can block a participant and the server enforces effects on future room participation. Review queue uses separate moderator identities/roles, MFA, least privilege, reasoned actions, audit trail and response SLAs. Use rate limiting, duplicate suppression, appeal/escalation and incident playbooks. A role label stored in a client-writable profile must never grant moderator access.

## Phase 3D backend security verification

The Firebase emulator rules were tightened on 2026-12-07. A signed-in user can create only a pristine lobby bound to their own UID; members can read private room documents; clients cannot update room documents or write room subcollections. This denies direct client changes to phase, game identity, room version and score records, including host clients. The Node Auth/Firestore emulator POC passed guest identity, host creation, member read, anonymous/outsider read denial, forged-host creation denial, host update denial for phase/game/version/scores and outsider update denial. There is no Firebase trusted command implementation in this POC, so sensitive room operations currently fail closed. Trusted Cloud Functions remain a future implementation.

Supabase's Linux Docker engine was unavailable (`docker info` could not connect to the `desktop-linux` named pipe), and the Supabase CLI is absent. No system configuration or software was changed. The SQL migration and test scaffold received static review only; no local database, RLS policy, RPC, transaction, concurrency, idempotency, version conflict or moderation test ran. Migration functions are intended as `SECURITY DEFINER` commands and direct room writes have no grants, but deployment behavior and function-owner privilege boundaries remain unverified. Reports have client SELECT only under reporter RLS; no client mutation grant/policy exists. Moderation audit writes intentionally lack a client path, but there is not yet a moderator RPC/role workflow to test.

The cross-provider matrix is in [TEST_PLAN.md](TEST_PLAN.md). Provider emulator/database results are separated from the in-memory simulator: simulator concurrency and idempotency checks are not database-enforced security. Firebase currently supports no join command, command receipt, versioned transition or report flow in the emulator harness.

### Guest identity findings

Firebase anonymous sign-in produced distinct emulator identities. Provider-managed sign-in sessions can be restored by the SDK, and anonymous credentials can be linked to a permanent credential while preserving the UID when linking succeeds. If that credential belongs to another account, the app must stop and offer an explicit recovery/merge path; silently replacing identity risks losing guest data. Sign-out revokes the local session, not the guest account or data. Device changes do not recover an anonymous account by themselves; recovery requires a linked credential. Duplicate guest accounts are expected across reinstalls/devices and need server-side abuse limits, expiry/cleanup and merge policy. None of linking, restoration, sign-out revocation, account recovery, rate limiting or duplicate handling was exercised against a real provider. Supabase anonymous Auth behavior also remains untested here.

### Remaining boundary and recommendation

No production-ready trusted command path exists. Firebase is fail-closed for room writes; Supabase RPCs are unexecuted and not security-reviewed. The SQL report routine does not yet prove round-to-room consistency, deduplicate reports, or enforce a moderator role/audit command. Room-code lookup throttling, former-member policy, realtime authorization, account deletion/retention and real concurrent transactions remain open. Keep online play out of game modes. The provider recommendation remains **deferred** until Supabase can run locally and both providers have equivalent trusted-command, RLS/rules and concurrency tests. The immediate next milestone is a local Supabase run plus a trusted command service and parity test harness, without connecting it to offline games.

## Phase 3 implementation state

## Phase 3E command architecture assessment

The provider-neutral command enum now names the requested lifecycle and round operations. The local simulator validates boolean readiness payloads and supports the existing lobby operations (ready, select game, start, leave) plus host-only room closure. It explicitly rejects start-round, answer, vote, score-finalization and end-round operations with `UnsupportedError`: game-specific authoritative mechanics and scoring rules are not specified in the current contracts, and inventing those rules would risk competitive integrity. These simulator checks are deterministic in-memory behavior only.

At the Phase 3E checkpoint, no Firebase Functions service existed. Phase 3G now adds an emulator-only callable Functions POC described below. The Firestore rules deny client reads/writes; trusted snapshots and commands use callable functions. This POC has no production deployment or Flutter adapter. The SQL migration remains partial and Supabase is unexecuted because Docker's Linux engine and CLI are unavailable. `SECURITY DEFINER` behavior, owner privileges, RLS and transaction outcomes remain unverified.

The immediate next implementation prerequisite is to specify server-owned per-game round state, answer visibility, vote eligibility, tie handling and scoring from the existing game rules, then implement and parity-test those rules in a trusted command service. Until that exists, Phase 3E is partial and not production-ready. Offline gameplay and its game screens remain disconnected from these contracts.

## Phase 3F authoritative game domain

Added [AuthoritativeGameEngine](../../../lib/features/backend/authoritative_game_engine.dart), a pure Dart, provider-neutral command boundary that wraps the existing `GameSession` instead of copying its rules. Its methods map player IDs to game participants, enforce expected versions and idempotency receipts, and return immutable server-computed score snapshots. It supports the confirmed multiplayer submission/voting rules for Judge-a-Lot, Wrongos and Roast-a-Thing, Judge-a-Lot's rotating-judge tie-break, host-controlled round advance, and the existing solo Slang Clash quiz rule. It rejects unsupported multiplayer Slang Clash.

This is domain logic only: the class is in-process mutable memory and can be modified by a client if shipped in an app. It does not authenticate tokens, persist room state, transact across server instances, or integrate with Firebase/Supabase. Host/actor identity must come from a verified backend session in any future adapter. The provider command implementation is still absent. Coverage resides in `test/authoritative_game_engine_test.dart`; database/provider enforcement is not established. Individual game specifications now separate confirmed rules from unresolved online policy. See [backend command mapping](../../architecture/BACKEND_ARCHITECTURE.md#phase-3f-domain-command-mapping).

Slang Clash remains solo/pass-and-play per its specification. Online multi-player answer visibility, simultaneous round completion, team aggregation, ties, and regional alternate answers are unresolved; the engine refuses a multiplayer roster. Across games, online disconnect handling, skip-vote policy, production content moderation, and host removal semantics need decisions before transactional implementation. Phase 3F is **PARTIAL** and production multiplayer remains not ready.

## Phase 3G / Phase 4 local trusted-service spike

Implemented and emulator-tested under `tools/backend_poc/firebase/functions`: callable Functions `createRoom`, `joinRoom`, `applyRoomCommand`, and `getRoomSnapshot`. They require Firebase Auth context, bind actor to `context.auth.uid`, persist rooms and receipts in Firestore transactions, enforce membership/host/phase/version, deny direct Firestore client writes, and calculate the supported vote scores server-side. Wrongos tied top votes award each tied author one point; Judge-a-Lot uses its rotating judge decision; Roast-a-Thing uses shared top-vote rules. Slang Clash is intentionally excluded from multiplayer. Answer text is omitted from snapshots while submissions are open. Functions are a local proof of concept, not yet a production service or a Flutter integration.

**Firebase emulator evidence (2026-12-07):** Auth, Firestore, and Functions emulators ran together. The script verifies guest tokens, callable create/join, room read privacy, denied direct room/score/state writes, nonhost denial, a same-version concurrent command race (one commit and one conflict), stale-version rejection, duplicate vote rejection, answers hidden until voting, tie scoring, and same-key retry replay. The emulator used host Node 26 even though the package targets Node 22; repeat under Node 22 before production review. These results prove only emulator behavior. No rate limiting, App Check enforcement, member removal, reports, blocks, moderator role/audit path, or all-game command parity is implemented.

Supabase remains **not run**: Docker Linux engine cannot connect and the CLI is absent. Provider selection remains deferred; the Firebase emulator result is not a production provider comparison. Firebase Functions local emulator support and callable Auth context are documented by [Firebase](https://firebase.google.com/docs/functions/local-emulator); Supabase SQL functions and RLS remain the relational alternative, but this environment has no execution evidence. Current published provider prices and regional/cost terms require a workload and region review before choosing a production service. Supabase pricing lists a $0 Free plan with pause limits and Pro from $25/month at this review; these are not BopBop estimates ([Supabase pricing](https://supabase.com/pricing)). Firestore usage is billed by document operations, storage and bandwidth; free quotas are limited and some lifecycle features require billing ([Firestore pricing](https://firebase.google.com/docs/firestore/pricing)).

**Phase 4 gaps:** no Flutter Firebase Auth/Functions/Firestore adapter or UI integration, no app-level realtime/reconnect, no persistent moderation workflow, no privacy/region/deletion decision, and no deployment. No paid infrastructure was created and no provider SDK was added to the Flutter app. Keep online play disconnected until these gates and full security/game parity review are complete.

Implemented locally: provider-neutral DTOs/interfaces for auth, rooms, versioned commands, room codes and report/block requests; deterministic in-memory simulator for auth state, room create/join, host checks, version conflicts, idempotency, report authorization, blocks and reconnect snapshots; and a Firebase emulator rules/Auth check for guest identities and Firestore access. These are test/proof-of-concept components. The app itself has no online feature or provider SDK. No persistent production account, room service, online report queue, moderator console or cloud database exists. The Firebase rules and REST script are illustrative, emulator-only and not production reviewed.

Phase 3C is **PARTIAL**: Flutter validation and Firebase emulator checks are available; Supabase schema/RLS/RPC artifacts are prepared but unexecuted because the local engine and CLI are unavailable. The comparison remains insufficient for provider selection. Flutter provider adapters, production persistence, online gameplay and real moderation are not implemented. Provisioning a real project, selecting paid plans, accepting provider terms, choosing a region, or deploying requires explicit approval and privacy decisions.

The adapter design investigation is in [POC.md](POC.md#flutter-adapter-design-investigation). It documents candidate Flutter boundaries without connecting either provider to gameplay.

## Phase 3G/4 status update

The Firebase Functions emulator spike described in [POC.md](POC.md#phase-3g--phase-4-callable-functions-spike-2026-12-07) runs trusted create/join/lobby and the documented shared-vote loop in local transactions. It is isolated under `tools/backend_poc`; no app SDK or online game UI was added. Raw Firestore room reads are denied because current documents include private game state and the project has no sanitized realtime projection. Use the membership-checked callable snapshot for this prototype.

Do not interpret the emulator as production-ready: no production project, region, runtime, IAM, App Check, rate limits, moderation, provider-specific Flutter adapter, privacy review, cost estimate or deployment exists. Supabase could not be initialized locally because Docker's Linux engine and the CLI remain unavailable. Provider choice stays deferred. The next gate is callable/domain rule parity, abuse and moderation design, sanitized realtime snapshot delivery, and local Supabase transaction/RLS execution before any provider decision or UI connection.
