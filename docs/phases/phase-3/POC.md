# Phase 3 provider proof of concept

> **Historical record.** This page describes the project before the combined Phase 3G + Phase 4 work. For what exists now, see the [Phase 4 report](../phase-4/README.md). Statements below such as "not implemented" or "not selected" were true when written.

> Firebase was chosen for local development on 2026-12-31; the [decision and evidence](../../decisions/ADR-0004-BACKEND-AND-AI.md) are recorded separately. The proof of concept in `tools/backend_poc/firebase` is unchanged and is **not** the current backend. Defects found in it and fixed in `backend/firebase`:
>
> - Its room codes are ten hexadecimal characters, which the app's `RoomCode` rejects.
> - The judge rotates in database key order instead of join order.
> - Author IDs are sent to every member during voting.
> - Nothing checked its rules against the Dart engine.

## Status

**Phase 3G PARTIAL.** The Firebase Auth/Firestore/Functions local POC now includes authenticated transactional room/game commands and emulator checks. No cloud Firebase project, real credentials, billing account, or deployment was used. Supabase local integration could not be started: Docker's Linux engine pipe is absent and the Supabase CLI is not installed. Its local-only SQL migration and test checklist were reviewed statically, not executed. No system settings or Docker configuration was changed. The Dart in-memory simulator remains a separate test layer and is not a provider emulator.

The Firebase check uses Node's built-in `fetch` against local emulators, not the Flutter Firebase SDK. The rules now deny all client room updates and subcollection writes. This verifies a narrow deny-by-default policy and Auth behavior, not trusted command functionality or a production security review.

## Reproduction

Prerequisites: Node, Java, Firebase CLI 15.18.0. From repository root:

```powershell
firebase emulators:exec --only "auth,firestore" --project demo-bopbop --config tools/backend_poc/firebase/firebase.json "node tools/backend_poc/firebase/poc.mjs"
```

This uses the reserved demo project ID `demo-bopbop`, local ports 9198 and 8188, and makes no non-emulator Firebase calls. Port 8080 was already occupied during the first launch; the emulator shut down cleanly and the POC was rerun on free ports. The successful rerun verified:

- Two anonymous guest identities are distinct.
- Authenticated host creates a room document bound to their UID.
- A room member can read its room.
- Anonymous and nonmember reads are denied by Firestore rules.
- A client cannot forge another user's host identity.
- Host may advance a whitelisted room state/version field.
- Nonmember room updates are denied.

The rule file is intentionally minimal and emulator-only. It denies direct joins. Production room-code lookup and membership creation must use a trusted server command with rate limiting, idempotency, expiry and membership checks; never weaken rules to allow arbitrary clients to query by room code.

## Phase 3C environment diagnostics (2026-12-07)

| Component | Observed result |
|---|---|
| Git | Branch `master`, HEAD `28774f9` (`docs(phase-1): finalize remediation report`), aligned with `origin/master` at inspection. Existing Phase 1–3 working-tree edits were present and preserved. |
| Docker Desktop | Installed at `C:\Program Files\Docker\Docker\Docker Desktop.exe` (file present). Docker CLI 29.8.1 available. |
| Docker engine/daemon | `desktop-linux` context selected; `docker info --format ...` failed with `failed to connect ... npipe:////./pipe/dockerDesktopLinuxEngine ... The system cannot find the file specified.` Windows service `com.docker.service`: `Stopped`, startup `Manual`. |
| WSL | Default distribution Ubuntu, default version 2. This does not mean Docker's WSL engine is running. |
| Supabase CLI | Not installed/on `PATH`; `supabase --version` reports command not found. |
| Flutter / Dart | Flutter 3.41.9 stable (revision `00b0c91f06`, 2026-04-29); Dart 3.11.5. |
| Node / npm | Node v26.13.0; npm 11.20.0. |
| Firebase CLI / Java | Firebase CLI 15.18.0; OpenJDK Temurin 21.0.11. |
| Firebase emulator | Auth/Firestore emulators started on configured loopback ports 9198/8188 and the existing Node POC passed. |
| Postman CLI | 1.67.0 present; no Postman collection was needed for this database/emulator test. |

Docker Desktop's presence is not the blocker: the engine process/service is stopped, so the `desktop-linux` named pipe does not exist. Start Docker Desktop interactively and confirm `docker info` returns a server before attempting local Supabase. Manual steps and the no-install/no-settings-change boundary are in [the Supabase setup guide](../../../tools/backend_poc/supabase/README.md). No attempt was made to start the service or alter Docker/Windows configuration.

## Equivalent test scenarios and results

The same 12 logical cases and what each layer can prove are listed in [TEST_PLAN.md](TEST_PLAN.md). Firebase's passing emulator script covers guest identity, room creation, member read, outsider/anonymous denial, forged host denial, a limited host update and outsider update denial. It does **not** prove a trusted server command path: current emulator rules allow a host to set whitelisted state fields directly. It does not test joins, duplicate commands, transactions, reconnect, reports or realtime. The Supabase test checklist and migration are prepared but **no Supabase case has run**. The Dart simulator covers selected command behavior in memory only.

## Evidence maturity scorecard

Scores describe evidence maturity for this evaluation only: **0** = no provider-specific evidence; **1** = documentation/design or prepared artifact; **2** = relevant local emulator check executed. Scores are not product quality ratings and must not be summed into a winner.

| Criterion | Firebase | Supabase | Evidence boundary |
|---|---:|---:|---|
| Security and authorization | 2 | 1 | Firebase narrow Auth/Firestore rules emulator cases ran; Supabase proposed RLS/RPC SQL is unexecuted. Neither has production review. |
| Transactional consistency | 1 | 1 | Provider transaction capabilities documented; no provider transaction/conflict test executed. Supabase migration proposes row locks/version checks. |
| Flutter integration | 1 | 1 | Official SDK paths documented; this app has no provider SDK or adapter. |
| Guest account lifecycle | 2 | 1 | Firebase anonymous identities exercised; Supabase anonymous sign-in documented but not run. Linking/deletion remain untested. |
| Realtime performance/behavior | 1 | 1 | Provider capabilities documented; no provider subscription/reconnect or latency test. Supabase publication entry is only drafted. |
| Scalability | 1 | 1 | Managed capacity is documented; no load/capacity test or workload forecast. |
| Worldwide hosting | 1 | 1 | Region configuration concepts documented; no region selected, residency review or cross-region measurement. |
| Operational complexity | 2 | 0 | Firebase local emulators ran; Supabase could not start because Docker engine and CLI are missing. Neither production operations model was tested. |
| Pricing | 1 | 1 | Published pricing pages were consulted; no workload-based estimate or budget decision. |
| Moderation support | 0 | 1 | No provider moderation workflow tested. Supabase migration drafts report persistence only; queue, moderator role, audit and retention are absent. |

This scorecard is not sufficient to select either provider. Local emulator readiness is a development convenience, not production evidence.

### Security findings and prepared SQL boundary

- Firebase's emulator rule denies outsider/anonymous reads and forged host creation, but it allows the host client to directly change `phase`, `gameId` and `version`. That is a narrow emulator rule experiment, not the required trusted command model; game transitions must move behind a trusted Functions command transaction before provider parity.
- The [prepared Supabase migration](../../../tools/backend_poc/supabase/migrations/20261207000000_backend_foundation.sql) keeps join-code hashes in a table with no client grants, enables RLS, scopes room reads to active members, routes room create/join/commands/reports through `SECURITY DEFINER` functions, uses row locks/expected versions/receipts, and grants clients no report update/delete permission. These are design intentions pending execution and review, not verified enforcement.
- The draft has no SQL-level rate limiter, production moderator authorization/console, report deduplication or retention job. Game-specific submission/vote transitions and self-vote constraints need trusted command functions. Restricted submission/vote tables have no client grants or policies, so they are not exposed through room snapshots.
- The SQL has not been parsed or applied by PostgreSQL here. Review function ownership/search paths, grants, RLS behavior, anonymous-user policies, Realtime publication behavior, code-guessing controls and deletion semantics during the local spike. Do not apply it to a hosted project as-is.

## Provider comparison findings (checked 2026-12-07)

| Category | Firebase | Supabase |
|---|---|---|
| Flutter integration | FlutterFire SDKs and Auth/Firestore emulators are documented. This repo's emulator script uses Node REST; no FlutterFire adapter was integrated. [Docs](https://firebase.google.com/docs/flutter/setup) | `supabase_flutter` and Dart client are documented. No SDK dependency or adapter was added here. [Flutter quickstart](https://supabase.com/docs/guides/getting-started/quickstarts/flutter) |
| Guest authentication | Anonymous Auth is available and was exercised against local Auth emulator. [Docs](https://firebase.google.com/docs/auth/flutter/anonymous-auth) | Anonymous Auth is available in Supabase Auth, but was not run locally. [Docs](https://supabase.com/docs/guides/auth/auth-anonymous) |
| Account linking | Firebase documents linking credentials to an anonymous account; emulator POC did not test linking. [Docs](https://firebase.google.com/docs/auth/flutter/anonymous-auth) | Supabase documents converting an anonymous identity to a permanent identity; local linking was not tested. [Docs](https://supabase.com/docs/guides/auth/auth-anonymous/convert) |
| Room management | Firestore document model can represent rooms/members. Emulator test only covered a host-created document and a room-membership read rule; joins/expiry/capacity were not tested. | PostgreSQL tables/constraints can model rooms and membership. A schema/RLS draft is prepared, but no local migration or policy was run. |
| Realtime synchronization | Firestore listeners and local emulator are documented; no realtime listener behavior was tested by the existing REST POC. [Firestore docs](https://firebase.google.com/docs/firestore) | Supabase Realtime and private-channel authorization are documented; not tested because local stack was unavailable. [Docs](https://supabase.com/docs/guides/realtime/authorization) |
| Transaction consistency | Firestore transactions are atomic, retry on contention, and fail offline; not tested by this rules-only POC. [Docs](https://firebase.google.com/docs/firestore/manage-data/transactions) | PostgreSQL transactions provide a relational transaction model, but no Supabase transaction or conflict test was run here. |
| Authorization | Firestore rules emulator verified member read, outsider/unauthenticated denial, forged host identity denial, allowed host state update and nonmember update denial. No production rules review. [Rules](https://firebase.google.com/docs/firestore/security/get-started) | RLS and Postgres policies are documented capabilities; no policy was authored or tested in this phase. [Docs](https://supabase.com/docs/guides/database/postgres/row-level-security) |
| Concurrent commands | Firestore transactions retry conflicting writes by design; no concurrent command test against Firestore was run. | SQL transactions/constraints are a promising fit, but no concurrent local Supabase test was run. |
| Moderation | No persistent report queue, blocking or moderation action was implemented against Firebase. | No persistent report queue, blocking or moderation action was implemented against Supabase. |
| Scalability | Managed service scaling is provider-operated; no load, capacity or latency test was run. | Managed Postgres/Realtime capacity depends on plan and workload; no load, capacity or latency test was run. |
| Pricing | Published plans include no-cost quotas and usage-based charges; actual spend depends on reads/writes, storage, egress and other products. Not modeled. [Pricing](https://firebase.google.com/pricing) | Pricing page lists Free and paid plans with quota/compute/storage limits; actual spend depends on plan, compute, realtime, egress and add-ons. Not modeled. [Pricing](https://supabase.com/pricing) |
| Worldwide availability | Regions and service availability vary by product; no region or cross-region latency was selected/measured. | Project data is hosted in a selected region and Auth architecture is region-bound; no region or cross-region latency was selected/measured. [Auth architecture](https://supabase.com/docs/guides/auth/architecture) |
| Operational complexity | Firebase CLI/emulators were available and run locally. Production operations, indexes, rules deployment, billing alerts and abuse controls remain untested. | Docker engine and Supabase CLI are prerequisites for the intended local stack and were unavailable. Production operations, backups, migrations, RLS review and monitoring remain untested. |

Official docs checked 2026-12-07: [Supabase anonymous sign-ins](https://supabase.com/docs/guides/auth/auth-anonymous), [Supabase identity conversion/linking](https://supabase.com/docs/guides/auth/auth-anonymous/convert), [Supabase Flutter and RLS](https://supabase.com/docs/guides/getting-started/quickstarts/flutter), [Supabase Realtime authorization](https://supabase.com/docs/guides/realtime/authorization), [Supabase Auth architecture](https://supabase.com/docs/guides/auth/architecture), [Supabase pricing](https://supabase.com/pricing), [Firebase anonymous auth and linking](https://firebase.google.com/docs/auth/flutter/anonymous-auth), [Firestore transactions](https://firebase.google.com/docs/firestore/manage-data/transactions), [Firestore rules](https://firebase.google.com/docs/firestore/security/get-started), [Firebase pricing](https://firebase.google.com/pricing).

Guest lifecycle deserves an explicit test before a decision: Supabase documents that an anonymous user cannot recover the same identity after signing out or switching devices unless it is converted/linked; it also documents no automatic cleanup of anonymous users. Firebase documents linking credentials to preserve access to anonymous-account data. Neither provider's linking collision, deletion or recovery flow has been exercised in this app. See the official docs linked above.

## Provider-neutral room simulator

`LocalBackendSimulator` implements the shared contracts in memory for tests. It supports guest identities, simulated registration/link and sign-in, room creation/join by validated code, member-only room reads, host-only game selection/start, readiness, command versions/idempotency, report submission, block-aware joins and disconnect/reconnect snapshots. It never persists credentials, data or state. This is deterministic behavior testing, not provider behavior or a security boundary.

Simulation limitations: generated room codes are predictable, no real command rate limits or expiration clock exists, login only models account presence and does not verify a password, registration does not send verification, room commands do not implement full game voting/scoring, reports are an in-memory list, and the fake stream has no network delay/loss. Idempotency-key reuse with a different command is rejected; same-version concurrent simulator commands serialize in the Dart event loop so only the first can advance the version. These are application-level simulation behaviors, not database-enforced guarantees. Do not ship this class in the app.

## Flutter adapter design investigation

No provider is connected to the game or selected as production. Keep `AuthenticationGateway`, `MultiplayerGateway` and `UserSafetyGateway` as the app-facing seam; adapters should be injected only after a provider spike.

| Concern | Firebase adapter candidate | Supabase adapter candidate |
|---|---|---|
| Authentication | Wrap `FirebaseAuth`; anonymous sign-in; link a credential to the current guest; SDK-managed token refresh/revocation. | Wrap `SupabaseClient.auth`; anonymous sign-in; convert/link guest identity; SDK-managed session refresh. |
| Room create/join | Call trusted HTTPS/callable Functions. Do not permit untrusted direct room-code enumeration or client-written role fields. | Call Postgres RPC or Edge Functions that validate a code, rate limit and create membership transactionally. Do not trust submitted host/member IDs. |
| Commands | Trusted Function transaction/batch with expected version, request hash and idempotency receipt; Firestore listener returns committed snapshots. | Transactional SQL function/RPC or Edge Function plus Postgres transaction/constraints; publish only committed authorized state. |
| Realtime | Subscribe to scoped Firestore document/query listeners; refresh from server after reconnect or version gap. | Subscribe to private Realtime channel authorized by RLS; refresh snapshot after reconnect or version gap. |
| Errors/reconnect | Map permission, unavailable, conflict and expired-session errors to typed gateway failures; refresh auth, resubscribe, fetch authoritative snapshot; never blindly replay votes. | Map Postgres/API/RLS, network and version-conflict errors to typed failures; refresh auth, reauthorize/resubscribe and fetch snapshot. |
| Offline fallback | Keep solo/pass-and-play on `GameSession`; online room commands remain pending/read-only and are not silently run locally. | Same provider-neutral rule; retain offline `GameSession`, do not manufacture online success while disconnected. |

These are design proposals based on provider documentation, not implemented adapters. The simulator's tests cannot substitute for SDK/emulator/database integration tests.

## Performance observations

No meaningful latency, concurrency, reconnect SLA, load, or cost observations can be reported. Emulator calls ran locally and the simulator uses in-process streams. No remote region, real devices, multiple network clients, or production workload were measured.

## Unverified before provider decision

- Supabase local project, RLS policies and database transaction tests.
- Flutter SDK integration for either provider.
- Room join callable/server endpoint, membership sync, private realtime channel and event gap recovery against a provider.
- Simultaneous votes, idempotency under retries, duplicate-key payload mismatch and transaction conflict behavior.
- Cross-region latency, data residency/transfer terms, backups/deletion, quota/cost under expected rooms, and abuse-rate controls.
- Production account recovery/link collision flow, reporting queue, user blocking, moderator permissions and audit lifecycle.

## Phase 3B outcome, recommendation and next steps

Phase 3C is **PARTIAL** because Docker's Linux engine and the Supabase CLI are unavailable. The provider comparison is documentation/design plus narrow Firebase emulator evidence, not an equivalent bake-off. Defer production selection. Once local infrastructure is available, execute the prepared Supabase migration/tests and implement the same trusted command scenarios in the Firebase Functions/Firestore POC. Do not provision a paid project or select a production region until privacy/child-audience review, a workload cost model, operational readiness and explicit approval are complete.

## Phase 3G / Phase 4 callable Functions spike (2026-12-07)

Status: **Firebase local callable POC implemented and emulator-tested; production Phase 4 remains PARTIAL.** Local-only Functions package is `tools/backend_poc/firebase/functions` (Node 22 target, firebase-functions 7.4.0, firebase-admin 14.5.1). Dependencies are pinned by package-lock; `npm audit --omit=dev` reported zero vulnerabilities. The emulator host only had Node 26, so it used Node 26 with a runtime mismatch warning; repeat using Node 22 before production review.

Run from the project root after `npm ci` in `tools/backend_poc/firebase/functions`:

```powershell
firebase emulators:exec --only "auth,firestore,functions" --project demo-bopbop --config tools/backend_poc/firebase/firebase.json "node tools/backend_poc/firebase/poc.mjs"
```

Implemented callable operations: `createRoom`, `joinRoom`, `applyRoomCommand`, and `getRoomSnapshot`. Authenticated UID comes from callable context. Room creation/join and command state/receipt writes execute inside Firestore transactions. Supported commands include setReady, selectGame, start, submit, vote/skip, rotating Judge-a-Lot tie decision, nextRound, leave, and closeRoom. Online game allowlist excludes Slang Clash. Answer submissions stay hidden in snapshots until answer phase ends. Scores are computed in the callable service from stored votes. Firestore client rules deny all direct room reads/writes and subcollection reads/writes; clients use membership-checked callable snapshots. This deliberately means realtime Firestore client subscriptions are not implemented yet.

Executed emulator cases: anonymous callable denied; direct room creation/read/update and score write denied; authenticated idempotent create/join; sanitized member snapshot; outsider snapshot denied; nonhost game selection denied; simultaneous same-version commands serialize (one succeeds, one conflicts); stale version denied; host/game progression; duplicate vote denied; tied Wrongos score finalized server-side; idempotent command retry returns receipt. This is **Firebase emulator evidence only**. The emulator does not establish production IAM, App Check, rate limits, runtime compatibility, provider costs, latency, deployment, or operational security. The callable Functions source currently duplicates supported rules from Dart rather than compiling/reusing the Dart domain engine; parity tests must guard drift.

Not implemented: Firebase Flutter adapter or online UI; real-time subscription/projection; member removal; disconnect policy; reports, blocks or moderator actions; robust server-side content moderation; rate limiting/App Check; end-game audit history; account deletion/retention; Firebase project, region or production cost decision. No credentials, paid resources, cloud project or deployment were used.

Supabase remains blocked/unexecuted. `docker info` fails because the Linux engine pipe is absent; `supabase` CLI is unavailable. The migration still lacks RPC implementations for full round state, report deduplication and moderator actions. No Supabase RLS/transaction result is claimed. Provider selection is deferred until same-scenario provider evidence, region/privacy review and workload cost analysis are available.
