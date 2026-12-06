# Screen specifications

| Screen | Required content and behavior |
|---|---|
| Welcome/guest | Product promise, continue as guest, optional sign-in clearly secondary, privacy link |
| Audience/age flow | Only if required by approved legal/store strategy; neutral, accessible, non-coercive and minimal-data; final groups and implementation unresolved |
| Home | Resume/featured games, clear game descriptions, settings access |
| Game catalog/detail | Mode support, players/time guidance, rules and content expectations |
| Room create/join | Game selection, private code/link, expiry, host controls, accessible errors |
| Session | Prompt, phase/deadline, participant state, submit/vote controls, help/exit |
| Results | Score explanation, rematch/home, report and explicit share preview |
| Profile/progress | Alias and minimal progression; account linking and deletion controls |
| Settings | Accessibility, sound/haptics, privacy, support, account actions |
| Roast consent/picker | Object-only rules, third-party processing disclosure, metadata behavior, cancel |
| Roast status/result | Safe processing status, rejection reason, result moderation, retry rules |
| Report/block | Report reason, confirmation, block/hide control and support path |
| Help/support | Public support contact, safety/reporting route, privacy policy and localized guidance where supported |

## Phase 1 implementation notes
Implemented: splash, onboarding, responsive home, four game-selection cards with explicit placeholder destinations, guest profile, appearance setting (system/light/dark), about and privacy-information dialogs. Privacy policy and support are clearly identified as pre-release requirements. Game details, gameplay, account linking, actual privacy URL, support contact, persisted preferences and age-assurance flow are not implemented.

All screens need scalable text, screen-reader names/order, visible focus, sufficient contrast, reduced motion, touch targets and non-color status. Numeric dimensions and finalized visual comps are deferred to design implementation.
