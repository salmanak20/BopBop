# Preliminary data model

> The collections built for online rooms are in the [online backend reference](ONLINE_BACKEND.md#data). Saved progress and RoastJob below remain planned.

| Entity | Minimum fields | Notes |
|---|---|---|
| GuestProfile | opaque id, createdAt, progress refs | Device-bound credential; recovery limits explained |
| Account | opaque id, auth refs, createdAt | Optional; contact data only if chosen provider requires it |
| Progress | owner id, game id, counters, version | No unnecessary birthdate/real name |
| Room | random id, secret join token hash, game id, host id, state, expiry | Private, rate-limited, TTL cleanup |
| Participant | room id, profile ref, display alias, presence | Minimize retention after room close |
| Session/Round | room id, version, phase, deadlines, rules data | Server authoritative |
| Submission/Vote | room id, round id, participant ref, bounded payload, timestamps | Retention and visibility rules needed |
| Report | reporter ref, target ref, category, status | Restricted access; retention/legal hold policy required |
| RoastJob | job id, consent, object reference, moderation state, provider request ref | Image bytes transient; short TTL and deletion verification |

Never store raw provider secrets in app or client-readable database. Define deletion propagation, account/guest merge, backup expiry, region and legal basis before production. Target age group should not be persisted unless legally and operationally necessary; do not collect birthdate by default. Use age-screen result only as narrowly needed and avoid advertising identifiers for child users. Define processor and transfer inventory for worldwide availability.
