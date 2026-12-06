# Phase 0 — Product and Risk Foundation

## Overview and objectives
Establish the product, visual identity, game concepts, architecture direction, UX baseline and risk research for BopBop before implementation.

## Scope and non-goals
Documentation, comparison and planning only. No Flutter app, game functionality, backend deployment, AI integration, service purchase or public feature was created.

## Architecture and decisions
Confirmed: Google Play first, Android initial release, worldwide availability intended, mixed audience including children/teens/adults, Flutter/Dart shared-codebase direction, iOS future where practical. These are product decisions, not proof of legal or store compliance. Exact target age groups/rating remain open. Backend and AI provider remain open. Game modules use a proposed shared contract; server authority and server-side AI gateway are requirements.

## Work performed
Created product requirements and scope, brand proposal, catalog and four game specs, user journeys, screen/navigation specifications, architecture/data proposals, privacy/threat/moderation requirements, store policy research, backend and AI evaluation, Android-first worldwide release strategy, ADRs and this record.

## Files
See the [documentation index](../../README.md). Root README and changelog were added. No prior user files were overwritten.

## Dependencies and configuration
None added. Flutter/Dart launchers were found, but version output did not complete. No Flutter project exists.

## Setup, project commands and tests
No app setup/build/run/test commands apply. Verification used file/link structure checks and `git diff --check` before commit; record actual results in the completion report.

## Acceptance criteria
- [x] Repository and Git baseline inspected; intended path confirmed.
- [x] Product identity, four games, MVP, UX and architecture documented.
- [x] Privacy, moderation, threat model and platform policy sources documented.
- [x] AI and backend evaluated with vendor decisions left open.
- [x] Root README, docs index, changelog and phase template created.
- [ ] Brand availability and trademark research complete (partial; formal clearance and availability checks remain).
- [ ] All commercial/legal questions resolved (open; requires counsel/product decisions).
- [x] Google Play first/Android first/worldwide intended/mixed audience decisions recorded; exact age groups and rating remain open.
- [x] Documentation reviewed and whitespace checked.
- [ ] Commit and clean-tree verification (complete after this record is committed).

## Security and privacy
Data inventory and threat model are preliminary; no data is collected by this repository. Child audience, retention, jurisdiction, vendor terms and operational controls need resolution before launch.

## Known issues and limitations
No name/domain/social/store availability clearance, quantitative backend benchmark, current AI model/pricing comparison, finalized screen designs, implementation tests or legal opinion. Flutter/Dart exact versions unavailable.

## Unresolved decisions
Exact Play Console age groups and rating, Families checklist, launch-country exclusions, legal basis and consent, backend/region, identity provider, moderation operations/vendors, AI provider and pricing, analytics, retention, accessibility targets, support language coverage and budget.

## Completion status: PARTIAL
The documentation foundation is established, but name clearance, legal classification and provider due diligence remain incomplete. Do not begin Phase 1 until prerequisites are resolved or explicitly accepted as tracked risks.

## Next phase prerequisites
Product owner and counsel decide intended audience/markets; approve privacy and moderation requirements; select backend/auth approach; validate Flutter SDK and package strategy; agree on data retention, service budget and acceptance criteria.
