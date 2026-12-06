# Backend architecture evaluation

## Candidate direction
Use managed services for a small team, but isolate game logic and provider SDKs behind service interfaces. Compare Firebase (Auth, Firestore, Functions), Supabase (Postgres/Auth/Realtime/Edge Functions), and a custom service (e.g. Dart/TypeScript API plus PostgreSQL and managed realtime) against data region, child-data terms, access controls, operational burden, realtime consistency, export/deletion and cost observability.

## Recommendation
Run a time-boxed architecture spike before selection. Require server-authoritative room transitions, transactional vote finalization, room expiry, abuse rate limits, audit logs that avoid content, export/deletion workflow, staging/prod separation and spend alerts. Do not base the decision on free-tier claims. For worldwide mixed-audience use, compare regions and subprocessors, transfer mechanisms, data residency options, breach notification, age-appropriate account controls, support coverage and global latency. Keep image storage private, short-lived and inaccessible by client URLs after processing.

## Candidates and tradeoffs
- Firebase: fast mobile integration, managed auth/realtime/functions; document-model query/cost discipline and vendor coupling need review. Official pricing is usage/location dependent [Firebase pricing](https://firebase.google.com/pricing).
- Supabase: relational PostgreSQL and integrated auth/realtime; evaluate realtime scale, operational/region choices and child-data contractual terms.
- Custom backend: maximum control and portability; highest build, security and on-call burden.

No service was activated or purchased. Hosting region, vendor, budget, backup objectives and legal data-processing terms are unresolved.
