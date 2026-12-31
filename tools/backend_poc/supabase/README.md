# Supabase local evaluation (not initialized)

> **Update, 2026-12-31.** The SQL draft has now run on a throwaway local PostgreSQL 18 with small stand-ins for Supabase's roles and `auth.uid()`: 12 of 12 scenarios passed (`node tools/backend_poc/supabase/local_pg/run_scenarios.mjs`). Supabase Auth, Realtime, its HTTP API and a Flutter adapter were **not** run, because Docker's engine is stopped and the CLI is absent. Statements below that the SQL has never been executed are out of date. Firebase was chosen for local development; this draft is kept as the alternative.

**Current environment blocker:** Docker's Linux engine is unavailable and `supabase` is not installed. No Docker/Windows settings were modified and no software was installed for Supabase. The SQL files below are prepared artifacts only; no database/RLS/RPC behavior has been executed or verified.

The SQL migration and database test checklist here are prepared artifacts only. At the Phase 3C inspection, Docker Desktop was installed but its Linux engine was stopped and its named pipe did not exist; the Supabase CLI was not on `PATH`. No `supabase init`, container startup, migration, database test, or remote project was run. Do not treat this directory as an initialized/validated Supabase project.

## Safe local setup after the Docker engine is available

1. Start Docker Desktop from the Windows Start menu. In Docker Desktop settings, confirm the WSL 2 engine and Linux containers are enabled. Do not enable Windows features or change Docker settings without the machine owner's authorization.
2. Confirm `docker info` reports a server version and `OSType: linux`. If it still fails, record the exact message and stop. Do not switch contexts or change daemon settings as an automated workaround.
3. Install the Supabase CLI using the official Supabase installation instructions, after authorization. Verify `supabase --version`.
4. From the repository root, initialize a local-only project or copy these artifacts into a fresh Supabase project. Keep generated secrets local and ignored by Git. Configure local Auth anonymous sign-in only for the evaluation.
5. Apply `migrations/20261207000000_backend_foundation.sql`, inspect the resulting grants, RLS policies, functions and Realtime publication, turn the checklist in `tests/room_backend_test.sql` into executable database tests, then run `supabase test db`.
6. Add equivalent trusted command handlers and tests to the Firebase POC before comparing command semantics; the current Firebase rules POC does not have a trusted command service.

All keys/configuration for this exercise must be local development credentials. Never place a `service_role` key in Flutter or commit it. The migration has not been executed and requires SQL/security review before use. Room-code lookup rate limiting, production moderator roles, deletion/retention, guest cleanup, and full game-specific command semantics are deliberately open.

## Prepared files

- `migrations/20261207000000_backend_foundation.sql`: initial profile/room/membership/round/submission/vote/block/report/moderation/receipt tables, member-scoped RLS, transaction-scoped room RPCs, report insertion/read, and a Realtime publication entry.
- `tests/room_backend_test.sql`: 12-case database integration test checklist scaffold. It is not executable SQL yet and remains unrun until a local Supabase stack is available.
