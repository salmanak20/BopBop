# Phase 3 testing plan

## Current local tests

Phase 3F adds `test/authoritative_game_engine_test.dart` for the pure Dart domain wrapper: identity binding, phase/eligibility via reused game rules, repeated-command replay, duplicate vote denial, server-computed score results, Judge-a-Lot tied vote/rotating judge, and Slang solo scoring. These tests are local domain evidence only. They do not prove Cloud Functions authorization, RLS, SQL transactionality, or database concurrency.

`test/backend_contracts_test.dart` checks room-code parsing, immutable room snapshots, unique member/host invariants and versioned idempotent command shape. These are model/contract tests only; they do not prove authentication, authorization, data persistence or network synchronization.

Validation run on 2026-12-07: `flutter analyze` passed with no issues; `flutter test --reporter expanded` passed all 42 tests; `git diff --check` is run after the Phase 3C documentation/artifact edits; and the Firebase Auth/Firestore emulator script passed. The suite includes existing Phase 2 app/game tests, provider-neutral contract tests and in-memory simulator scenarios. Phase 3B adds a same-version concurrent-command check and idempotency-key payload-mismatch check. These are in-process behavior tests, not database transaction tests.

The Firebase Auth/Firestore emulator script is retained under `tools/backend_poc/firebase` and should be run with the command in [POC.md](POC.md). It only checks the narrow rules/auth cases listed there. The current environment has Docker Desktop installed but its engine is stopped; the Supabase CLI is absent. Therefore the migration and SQL test checklist under `tools/backend_poc/supabase` are prepared but unexecuted. No test in this repository proves cloud persistence, Flutter provider SDK integration, load capacity, cross-region latency, or production security.

## Equivalent provider scenarios

| # | Logical scenario | Firebase emulator evidence | Supabase local evidence | Required layer |
|---:|---|---|---|---|
| 1 | Guest authentication | Pass: two distinct anonymous identities | Not run; auth emulator unavailable | Auth emulator, then Flutter adapter test |
| 2 | Room creation | Partial: host creates a Firestore document directly | Not run; proposed `create_room` RPC | Provider integration; trusted command service required |
| 3 | Room joining | Not tested; no Firebase trusted join endpoint | Not run; proposed `join_room` RPC | Provider integration |
| 4 | Invalid room code rejection | Not tested | Not run; proposed SQL rejects malformed/unavailable codes | Provider integration plus abuse/rate-limit test |
| 5 | Host authorization | Partial: forged host denied; host can update whitelisted fields directly | Not run; proposed command RPC checks host role | Authenticated command integration |
| 6 | Nonmember access denial | Pass for tested Firestore room reads/updates | Not run; proposed RLS/member helper | RLS/rules emulator tests |
| 7 | Duplicate command rejection | Not tested | Not run; proposed idempotency receipt | Provider integration/retry test |
| 8 | Concurrent state updates | Not tested against Firestore | Not run; requires two database sessions | Concurrency integration test |
| 9 | Version conflict handling | Not tested against Firestore | Not run; proposed expected-version check | Provider integration |
| 10 | Reconnection | Not tested | Not run | Realtime SDK integration and event-gap recovery |
| 11 | Report submission | Not tested | Not run; proposed durable report RPC | Provider integration |
| 12 | Unauthorized report modification | Not tested | Not run; SQL proposes select-only client grants and reporter-scoped RLS | RLS/rules emulator test |

“Partial” indicates the scenario was not implemented as the same logical command in both providers. A passing simulator test does not upgrade provider evidence.

## Test layers kept separate

- **Dart unit/widget + in-memory simulator:** pass/fail reported by `flutter test`; checks app regressions and provider-neutral behaviors only.
- **Firebase Auth/Firestore emulator:** pass/fail reported separately by `firebase emulators:exec`; current script checks a narrow auth/rules slice and lacks a trusted Functions command path.
- **Supabase local stack:** not run. Requires Docker Linux engine and Supabase CLI; prepared schema is not evidence of working RLS or RPC behavior.
- **Real cloud/staging:** not run. Requires approved accounts, privacy/region decisions, budget and a separate workload/security test plan. No real credentials or paid services used.

## Provider emulator/test project gates

- **Auth:** guest issuance, credential link, collision/merge preview, login, logout/revocation, recovery anti-enumeration, account deletion and expired tokens.
- **Rooms:** creation idempotency, code entropy/expiry/rate limiting, join capacity, duplicate joins, alias limits, membership visibility and host-only game/start/close.
- **Synchronization:** sequence/version ordering, duplicate/out-of-order events, stale command conflict, reconnect snapshot, disconnect presence expiry and simultaneous join/start/votes.
- **Game correctness:** every one of Judge-a-Lot, Wrongos, Slang Clash and Roast-a-Thing maps to server phase transitions, eligible votes and transactional scores; client-submitted score tampering rejected.
- **Permissions:** outsider, former member, blocked user, guest, player, host and moderator access matrix; direct database/API/realtime reads and writes; denial-by-default tests.
- **Moderation:** persistent report, duplicate suppression, quarantine, block/unblock effects, moderator-only queue/actions, audit event, appeal and deletion/retention constraints.
- **Abuse/security:** rate limits, code guessing, replay/idempotency, payload size, injection, authorization bypass, key leakage, moderator privilege escalation and log redaction.
- **Offline regression:** all Phase 2 local gameplay and app preference tests run without network or backend configuration.

Use provider emulators/local Postgres where they reproduce production authorization semantics. Run staging load and concurrency tests before release; emulator success does not replace provider security review, penetration testing, operational readiness or device testing.

## Current boundary

Firebase Auth and Firestore emulators are configured only under `tools/backend_poc/firebase`; Supabase migration and checklist artifacts are under `tools/backend_poc/supabase`, but there is no initialized/running Supabase local project. Simulator tests are not database-backed. Neither set of tests should be described as remote cloud integration, Flutter adapter, production authorization, or load tests.
