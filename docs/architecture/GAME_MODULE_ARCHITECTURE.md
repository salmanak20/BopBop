# Game module architecture

Phase 2 currently uses a shared `GameSession` domain object and one `GamePlayScreen` renderer. The rules object owns player validation, turns, vote eligibility, round transitions, scoring and reset-by-new-instance. Game-specific prompts and scoring paths are local constants; no content is fetched. Unit tests exercise the shared transitions and all four rules paths.

The proposed production module contract remains future work: shared manifest, room identity/lifecycle, moderation, reporting, telemetry and result sharing belong in later phases. Server rules will own competitive room deadlines, eligibility and scoring. Client-only validation is not a safety boundary. Module versions and schema migration become relevant when persistent or server-synchronized sessions are introduced.

Phase 3's provider-neutral `MultiplayerGateway` contract accepts versioned, idempotent commands and server snapshots while retaining the existing local `GameSession`. The contract does not synchronize sessions; the backend must validate game stage, room membership, eligibility and scoring for all four game kinds.
