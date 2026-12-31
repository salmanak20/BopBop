# Online launch readiness

**Online play must not be launched yet.** This lists what the code does today and the decisions people still have to make. It is an engineering checklist, not legal advice. Children's safety, privacy and Google Play requirements, with sources, are in the [child safety and privacy assessment](CHILD_SAFETY_AND_PRIVACY_ASSESSMENT.md).

## Launch blockers

| # | Blocker | Needs |
|---:|---|---|
| 1 | No cloud project, billing plan or region | Owner approval. Cloud Functions require Firebase's pay-as-you-go plan. |
| 2 | Children are in the audience (all ages, decided 2026-12-31), and online play lets players exchange text | Legal review of children's privacy law and Google Play Families policy; age groups; possibly parental consent |
| 3 | No moderation team, tool, response times or escalation path | Staffing and an operations plan |
| 4 | Text filter is a short English pattern list | A reviewed multilingual moderation approach |
| 5 | No retention period for reports, moderation actions, audit events or inactive players | Legal and product decision |
| 6 | No published privacy policy or web page for account deletion requests | Legal and web work |
| 7 | App Check, moderator second factor, scheduled cleanup and quotas never run in a real project | Staging project |
| 8 | Not tested on an Android device, on mobile networks or under load | Test devices and staging |
| 9 | No independent security review | Reviewer |
| 10 | No terms of use, and players are not asked to accept any. Google Play requires this before users create content. | Owner and legal text |
| 11 | No way for adults to manage online play for children. Google Play requires one, because children are in the audience. | Product decision |

## Data handled when online play is enabled

| Data | Why | Kept |
|---|---|---|
| Opaque player ID | Membership and authorization | Until account deletion; inactive guests are **not** cleaned up |
| Nickname | Shown in the room | 2 h after the room's last change |
| Answers, votes, scores | The game | 2 h |
| Last heartbeat | "Disconnected" label | While in the room |
| Blocks | Safety | Until account deletion |
| Audit trail of a round after someone leaves (their shown answer) | So it can still be reported | 2 h |
| Reports, with a copy of the reported text | Safety review | **Undecided**, currently indefinite |
| Moderation decisions and audit events (opaque IDs, no text) | Accountability | **Undecided**, currently indefinite |
| Email | Only with account linking, which has no screen | Until account deletion |

The app does not ask for real names, birthdates, contacts, location or photos, and includes no analytics or advertising SDK. Firebase itself processes IP addresses and device attestation data, which the privacy policy and Play Data safety form must cover.

## Region and international transfers

No region is chosen. The database location cannot be changed after creation, and one location serves every player, so distant players will see more delay. Before choosing: decide where most players are, review data residency and transfer rules for launch countries, review Google's data processing terms, and measure delay from target countries. The Functions region must be set to match; the code currently uses the `us-central1` default. Whatever region is chosen, [Firebase Authentication runs only from US data centers](https://firebase.google.com/support/privacy).

## Account deletion

Implemented and emulator-tested: leaves rooms, deletes shared finished rounds, receipts, counters, blocks and the player record, removes the player from reports they filed, then deletes the sign-in identity.

Known gaps:
- Reports **about** a deleted player, moderation decisions and audit events keep that player's opaque ID.
- Deleting an account also removes an active suspension. Any new guest identity avoids one too.
- Other players' block lists keep the deleted player's opaque ID.
- Google removes deleted sign-in data from its own systems [within 180 days](https://firebase.google.com/support/privacy).
- Backups would keep deleted data until they expire.

Phase 5 closed two gaps: an old sign-in token can no longer create or join rooms after deletion, and answers left in games the player had already quit are erased.

## Data export

Not implemented. If launch countries require it, it needs an authenticated export of the player record, blocks and filed reports.

## Guest cleanup

Not implemented. `players.lastActiveAt` is recorded so inactive guests can be removed once a period is approved. Firebase can also [delete anonymous accounts after 30 days](https://firebase.google.com/docs/auth/flutter/anonymous-auth) in projects upgraded to Identity Platform; it goes by account age, so it would remove active guests too.

## Abuse prevention

In place: attempt limits, a per-player flood guard, random expiring codes, private rooms, host removal, blocks, reports, text filter. Missing: working App Check, limits on creating guest identities, device-level signals, and alerts on unusual activity. Suspension is weak until guest creation is limited.

## Monitoring and cost

Functions log error types without player text. Still needed: error and latency alerts, a budget alert, a spending cut-off plan, and an estimate built from real usage. Each command writes several documents and each live member reads every update, so cost grows with both actions and room size.

## Backup and recovery

None configured. Rooms are short-lived and may not need backup; reports and moderation records do. Decide recovery targets, test a restore, and make deletions apply to restored data.

## Incident response

Needed before launch: an owner and contact, a way to switch online play off quickly, steps for leaked credentials, abuse of a child, or a data breach, notification deadlines by country, and a post-incident review.

## Moderation operations

The server supports dismissing a report, removing an answer, replacing a nickname and suspending for up to 30 days. A moderator needs a claim set by an administrator and a second factor, and cannot decide reports they are involved in. Needed before launch: trained reviewers, coverage hours, response targets by severity, escalation for threats and child safety, appeals, and a separate moderator tool.
