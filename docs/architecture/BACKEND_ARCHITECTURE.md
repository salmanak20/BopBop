# Backend architecture evaluation

> **Current state:** Firebase was chosen for local development on 2026-12-31 and is implemented against the emulators. See the [online backend reference](ONLINE_BACKEND.md) and [ADR-0004](../decisions/ADR-0004-BACKEND-AND-AI.md). No cloud project exists. The rest of this page is the earlier evaluation.

See the expanded [Phase 3 architecture, comparison and recommendation](../phases/phase-3/README.md), [logical schema and API proposal](PHASE_3_SCHEMA_API.md), [security model](../security/PHASE_3_SECURITY_MODEL.md), and [moderation architecture](PHASE_3_MODERATION.md).

## Direction

Evaluation candidate: Supabase/PostgreSQL/Auth/Realtime/Edge Functions, pending an equivalent local proof of concept, threat-model, region, privacy terms, latency and cost review. Firebase remains a credible alternative with Flutter SDKs and Auth/Firestore emulator evidence; custom backend provides control but creates the largest on-call/security burden. No provider is selected. See the [Phase 3B comparison and current evidence](../phases/phase-3/POC.md#provider-comparison-findings-checked-2026-12-07). Do not create infrastructure or integrate a provider SDK into gameplay until the evaluation and approval gates are complete.

Production requirements: server-authoritative room transitions; transactional, retry-safe commands; room expiry; abuse rate limits; audited moderation actions that minimize content; export/deletion and backup-expiry workflows; separate staging/production; budget alerts; global region/subprocessor/transfer review; private transient image handling if Roast photos are later added.

No service has been activated, purchased or deployed. Region, budget, backup objectives and legal data-processing terms are unresolved.

## Phase 3F domain command mapping

`lib/features/backend/authoritative_game_engine.dart` is a pure Dart domain boundary intended to execute only inside a trusted server process. It derives the acting player index from the authenticated opaque user ID supplied by its future adapter, checks expected version and per-actor idempotency receipt, then delegates confirmed local game rules to `GameSession`. The returned snapshot includes server-computed scores; command payloads have no score field.

| Domain action | Current Dart rule mapping | Future Firebase Function / Supabase RPC |
|---|---|---|
| Submit answer | `submit` → `GameSession.submit` | Resolve UID from verified token; lock room/version; call engine-equivalent transaction; persist unique submission |
| Cast/skip vote | `vote` / `skipVote` → `castVote` / `skipVote` | Verify member, visible target, one vote and no self-vote; transactionally record vote |
| Judge tie decision | `chooseJudgeWinner` → rotating judge check + existing tally candidates | Verify current round judge and tied candidate; persist decision exactly once |
| Slang answer | `answerSlang` → authored `answerSlang` rule | Verify solo actor and choice; persist keyed correctness, never accept score |
| Round advance | `endRound` → host-only `nextRound` | Verify host, result phase and version; advance atomically |

This adapter mapping is preparatory only. The class itself is mutable process memory and must not be treated as an online authority. Provider implementations need to reproduce rules inside a transaction, authenticate UID from provider-verified context, persist state/receipts atomically, and test replays/races at the database boundary. Multiplayer Slang Clash, content review operations and disconnect policy are unresolved and intentionally unsupported.
