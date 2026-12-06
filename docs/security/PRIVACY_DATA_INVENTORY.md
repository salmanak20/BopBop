# Privacy data inventory (proposed)

| Data | Purpose | Minimize/retention proposal | Main risk |
|---|---|---|---|
| Guest/account identifier | Save progress and access rooms | Opaque IDs; account deletion flow | Linkability |
| Alias/progress | Personalization and scoring | User-chosen alias; retain while account active | PII in alias |
| Room submissions/votes | Game operation | Delete/aggregate after defined period | Harassment or sensitive disclosure |
| Image bytes | Object roast | Process transiently; delete immediately after result/failure, enforce TTL backup behavior | Faces, children, documents, metadata |
| Moderation/report records | Abuse handling | Restricted, purpose-bound retention | Sensitive allegations |
| Diagnostics | Reliability | Minimized, consent/legal review, no content or image payloads | Persistent identifiers |

No data is currently collected because no app exists. Before launch, publish privacy notice, map SDK/provider access, lawful basis/consent, user rights, deletion and backup timelines, regions/transfers, incident response, child-data handling, and store privacy declarations. Photos shared to third-party AI require clear disclosure and applicable permission. Avoid birthdate collection absent a validated necessity.

Worldwide intended availability requires a country-by-country data protection review. Assess applicable child-consent/age rules, cross-border transfers, localization/hosting requirements, consumer rights and breach reporting. Do not imply one global legal basis or residency arrangement covers all markets. Google Play's Data safety answers must reflect the app and all included SDKs, including collection/sharing, security practices and deletion pathways.
