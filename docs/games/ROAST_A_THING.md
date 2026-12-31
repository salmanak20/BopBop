# Roast-a-Thing

**Tagline:** “Your stuff has opinions. Unfortunately.”

Generate a short playful roast of an ordinary inanimate object. Never roast people, animals, bodies or identity. User selects photo, receives clear consent notice, client resizes and strips metadata, then server-side image moderation rejects any person/face, child, animal, document, screen containing private content, or uncertain input. Only eligible image goes to AI gateway; validate schema, length and tone; moderate output before display. No API key in client. No unrestricted image uploads or public AI-generated content. Default to transient image handling and document deletion proof, provider retention and incident procedures. Rate-limit by account/device and monitor abuse. Failure fallback: explain rejection/temporary failure without showing unsafe output. Sharing is explicit and previewed. Detailed cost, quota, timeout and vendor controls are open pending provider choice.

## Phase 2 local implementation
To keep Phase 2 offline and avoid unapproved AI/image processing, the app does not select or upload photos. It uses three fictional bundled inanimate-object scenarios. Local pass-and-play supports 2–8 nicknames; everyone writes a short roast, then votes once excluding their own entry. Top-vote ties share a point. Solo writes a short roast for each fictional object and receives a completion point and round feedback; this is a simple authored challenge, not an AI or human quality judgment. User text has heuristic local checks, which cannot ensure safety. Photo selection, consent, metadata stripping, screening, AI generation and output moderation remain deferred and gated.

## Authoritative-domain rule status (Phase 3F)

**Confirmed:** multiplayer is limited to fictional inanimate-object prompts, one bounded/safety-checked roast per player, one vote for another visible entry, no self-voting, and one point for every tied top-vote author. Solo awards one completion point for a valid roast; it is not a quality judgment.

The Dart engine reuses the existing voting/scoring rules and validates identity, phase, duplicate actions, versions and idempotency. Unresolved: moderation/removal during a live round, skip/disconnect behavior, image consent/retention if photos are added, and solo points in multiplayer score tables.

## Online play (Phase 4)

Playable in private online rooms on the local emulators; not deployed. The [online multiplayer rules](MULTIPLAYER_RULES.md) cover the skip, disconnect, removal and completion questions listed above. The owner approved playing on after someone leaves; the others still await product approval.
