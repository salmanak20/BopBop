# Phase 7: decisions for the owner

**Status: all open unless marked decided.** Nothing here was decided for you. "Now" is what the app does until you answer. Google's pages were read on 2026-12-31.

Shortest path to internal testing: [A1 to A5](#a-required-before-internal-testing).

## A. Required before internal testing

| # | Question | Now | Why it matters |
|---|---|---|---|
| A1 | May the upload key be created? **You** create it, on your computer. | No key exists. Bundles are unsigned. | Google Play refuses unsigned bundles. Follow the [signing guide](ANDROID_SIGNING.md). |
| A2 | Is `com.salmanak20.bopbop` the permanent application ID? | Used everywhere | It can never change after the first upload. It is public, in the app's web address, and it contains your GitHub user name. |
| A3 | Is `0.1.0 (1)` the first version? | `version: 0.1.0+1` in `pubspec.yaml` | Recommended for the first internal test. Code 1 has never been uploaded. Every later upload needs a higher code. |
| A4 | Personal or organization developer account, and does one exist? | Unknown | It decides which name is shown, and whether the 12-tester rule and the phone check apply; see the [console checklist](PLAY_CONSOLE_CHECKLIST.md#account). |
| A5 | Who are the internal testers? | None named | Up to 100 people, by Google account email. Keep the list out of this project. |
| A6 | Should internal testers see the privacy policy marked as a draft? | The app shows a draft notice and blanks such as `[DEVELOPER NAME]` | Fine for a small private test. It must be gone before B. |

## B. Required before closed testing

| # | Question | Now | Why it matters |
|---|---|---|---|
| B1 | Which developer name? | `[DEVELOPER NAME]` | It appears on Google Play and in the privacy policy. A personal account also shows your legal name and country. |
| B2 | Which support and privacy email? | `[PRIVACY OR SUPPORT EMAIL]` | Public, and Google verifies it with a code. A dedicated address is better than a personal one. |
| B3 | Where will the privacy policy be published? | Not published | Google needs a public web page, not a PDF, for every app, even one that collects nothing. |
| B4 | How long are support emails kept, and is a postal address shown? | `[PERIOD]`, `[POSTAL ADDRESS]` | Both are blanks in the [policy draft](PRIVACY_POLICY_DRAFT.md). |
| B5 | Do you approve the [listing](STORE_LISTING_DRAFT.md), the [graphics](store-assets/README.md) and the category (Casual)? | Drafts | They are your public statements. |
| B6 | Are the age groups 9–12, 13–15, 16–17, and 18 and over still right? | Decided 2026-12-31, not declared | With 9–12 the [Families policy](https://support.google.com/googleplay/android-developer/answer/9893335) applies. Leaving it out avoids part of that, but Google may still see the cartoon artwork as aimed at children. |
| B7 | Does text typed on one shared phone count as [user-generated content](https://support.google.com/googleplay/android-developer/answer/9876937)? | Unanswered. The app has a word filter and reporting, but no terms to accept. | Google's page gives no exception for text that stays on the device. If it counts, players must accept terms before writing. Ask Google Play support or a lawyer. |
| B8 | Who fills in the content rating, data safety, ads and audience forms? | Facts are ready in the [worksheet](GOOGLE_PLAY_DATA_SAFETY_WORKSHEET.md) | Only you can make these declarations. |

## C. Required before production

| # | Question | Now | Why it matters |
|---|---|---|---|
| C1 | Who gives the legal review of the privacy policy and children's privacy law? | Not arranged | See the [questions for the lawyer](PRIVACY_POLICY_DRAFT.md#questions-for-the-lawyer). |
| C2 | Who does the trademark search for the name and mascot? | Not done | A name conflict after launch is costly. |
| C3 | Which countries come first? | "Worldwide" is the goal | Each country's rules need a check. Some US states now have [laws about age and app stores](GOOGLE_PLAY_DATA_SAFETY_WORKSHEET.md#policy-questions-still-open). |
| C4 | When will children aged 9–12 try the app, with their parents' agreement? | Not done | Google expects an app to be designed for every group it declares. |
| C5 | Which phones, and who tests them? | No phone tested | Use the [test procedure](DEVICE_TEST_PROCEDURE.md) with at least two. |
| C6 | Are terms of use needed? | None exist | Depends on B7 and C1. |

## D. Optional future improvements

Game rules stay exactly as they are until you decide.

| # | Question | Now | Suggestion |
|---|---|---|---|
| D1 | Slang Clash with more than three players: more rounds? | Always three rounds, so the fourth to eighth player never gets a turn | The most visible problem. One round per player would fix it. |
| D2 | More content per game? | Three fixed rounds; Slang Clash has five expressions and uses three | Replays repeat. Add prompts before production. |
| D3 | What should a solo game say at the end? | Always "[name] wins!", even with 0 points | Show the score, such as "2 of 3". |
| D4 | Should votes for a reported entry count? | They count unless the entry is removed | Keep |
| D5 | Should nicknames go through the word filter? | No | Yes, since children play |
| D6 | Should an unfinished game survive if Android closes the app? | It is lost, and the policy says games are not saved | Keep for now: saving would change the privacy facts |
| D7 | Other languages? | English only | After launch |

Decisions about online play are separate, in the [multiplayer rules](../games/MULTIPLAYER_RULES.md#needs-product-approval). None affects this release.
