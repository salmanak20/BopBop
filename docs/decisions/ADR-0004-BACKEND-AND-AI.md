# ADR-0004: Backend and AI gateway

**Status:** Backend accepted for **local development only** (project owner, 2026-12-31). Production project, region, budget and provider terms: open. AI gateway: open.

## Decision

Build the online backend on Firebase: Authentication, Firestore, callable Cloud Functions and App Check. The approval covers local emulators. It does not cover creating a cloud project, billing or deployment. The app reaches the backend only through provider-neutral interfaces, so the choice can be reversed at the cost of a new adapter and server.

Since 2026-12-31 the Firebase adapters are a separate Flutter project in `online/`, so the offline release does not contain them (owner's decision, because children are in the audience).

## Evidence

| Concern | Firebase | Supabase |
|---|---|---|
| Run in this environment | Full Auth, Firestore and Functions emulators | SQL draft on plain PostgreSQL only; Docker's engine is stopped and the CLI is absent |
| Trusted commands and transactions | Emulator-tested, including all game rounds | Create, join and lobby commands passed 12 of 12 scenarios; no rounds, votes or moderation |
| Guest sign-in, linking, restoration | Emulator-tested through the Flutter SDK | Documented, not run. Anonymous sign-ins are [limited to 30 per hour per IP address](https://supabase.com/docs/guides/auth/auth-anonymous). |
| Live updates and reconnecting | Emulator-tested through the Flutter SDK | Documented, not run |
| Access control | Deny by default, with one sanitized document per room | Row-level security passed the scenarios run |
| Device attestation | [App Check with Play Integrity](https://firebase.google.com/docs/app-check/cloud-functions) works with callable Functions; not yet run | No built-in equivalent evaluated |
| Relational integrity | Enforced in code inside transactions | **Stronger:** constraints and foreign keys |
| Portability | Weaker: proprietary database and rules | **Stronger:** PostgreSQL |
| Cost entry point | Functions need the [pay-as-you-go plan](https://firebase.google.com/docs/projects/billing/firebase-pricing-plans); [2 million calls a month free](https://firebase.google.com/docs/functions/faq-and-troubleshooting) | [Free projects pause after a week of inactivity](https://supabase.com/pricing); paid plan from $25 a month when checked on 2026-12-07 |
| Cost growth | Per document [read and write](https://cloud.google.com/firestore/pricing) | Per compute size and [peak live connections](https://supabase.com/docs/guides/realtime/pricing) |

**Why Firebase:** it is the only option whose whole path, from the Flutter SDK to transactions and live updates, could be run and tested here. That is partly a fact about this computer, not proof that Supabase is worse. Supabase's relational integrity and portability remain real advantages.

**Learned in Phase 5 (2026-12-31):** Firebase Authentication [processes data only in the United States](https://firebase.google.com/support/privacy), whatever database region is chosen. Whether the Firebase SDKs are approved for child-directed services was not confirmed. Either could reopen this decision for production. Commands stayed correct across three separate server processes sharing one database.

**Not measured for either:** delay by region, load, real cost, residency terms.

## Consequences

- Game rules exist in both Dart and JavaScript. Recorded games keep them equal.
- Uniqueness and foreign-key rules are enforced by our code and need tests, not schema.
- Firestore charges for each live update sent to each player.
- The database location is permanent once chosen.

## AI gateway

For Roast-a-Thing photos, require a server-side gateway and moderation gates. Vendor, model, retention, quota and spending limits are not set. No service is activated.
