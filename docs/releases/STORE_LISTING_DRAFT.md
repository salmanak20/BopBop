# Google Play listing and declarations: draft

**Status: draft. Nothing has been entered in Play Console, submitted or published.** It describes the offline app only. "Owner" marks what only the project owner can supply. Google's pages were read on 2026-12-31; read them again before submitting. This replaces the listing part of the [Phase 5 checklist](../phases/phase-5/PLAY_STORE_CHECKLIST.md) for the offline app.

## Listing

| Item | Google's limit | Draft |
|---|---|---|
| App name | 30 characters | BopBop. **Owner:** trademark check. |
| Short description | 80 characters | Silly offline party games to play alone or by passing one phone around. |
| Category | — | Games > Trivia or Word are the closest; Casual fits all four games. Recommended: **Casual**. **Owner:** confirm. |
| Contact email | Required, public | **Owner** |
| Privacy policy | Public web page, not a PDF, open in every country, and also shown in the app | **Owner**; see [requirements](PRIVACY_POLICY_REQUIREMENTS.md) |
| Countries | — | Worldwide is the goal; legal review by country is open. **Owner.** |

### Full description (limit 4,000 characters)

> BopBop is a set of quick comedy games for friends and family. Play alone, or pass one phone around.
>
> JUDGE-A-LOT
> Ridiculous cases, extremely unserious justice. Argue about stolen pizza slices and blanket-fort law, then vote for the best argument. The judge breaks ties.
>
> WRONGOS
> Being wrong has never felt so right. Give the funniest wrong answer to an ordinary question and vote for a favorite.
>
> SLANG CLASH
> Guess what everyday expressions really mean, with a short explanation after every answer.
>
> ROAST-A-THING
> Tease objects that cannot be offended, like a mug that thinks it is a fancy vase.
>
> - Every game can be played solo or by 2 to 8 players on one device
> - Three quick rounds per game
> - Works without internet
> - No account and no ads
> - Light and dark themes

Checked against the app on 2026-12-31. Game text is in English only; say so where the listing is translated. Each game currently has three rounds of fixed content, so replays repeat the same prompts. Do not promise more. Do not mention online play, safety, or suitability for children.

## Graphics

| Item | Google's format | State |
|---|---|---|
| App icon | 512 × 512, 32-bit PNG, up to 1,024 KB | Done: [icon-512.png](store/icon-512.png) |
| Feature graphic | 1,024 × 500, no transparency | Done: [feature-graphic.png](store/feature-graphic.png) |
| Launcher icon | Adaptive, with a themed version | Done, in the app |
| Phone screenshots | 2 to 8, JPEG or PNG without transparency, each side 320 to 3,840 px. At least four of 1,080 × 1,920 or more to be eligible for recommendations. | Done, five at 1,080 × 1,920; see below |
| Tablet screenshots | Optional, at least 4 | Not made |

Screenshots, taken from the release build on an Android 16 emulator with made-up names: [game list](store/screenshot-1-games.png), [Judge-a-Lot vote](store/screenshot-2-judge-a-lot.png), [Wrongos answer](store/screenshot-3-wrongos.png), [Slang Clash answer, dark](store/screenshot-4-slang-clash.png) and [final scores, dark](store/screenshot-5-results.png). The Wrongos picture shows Google's keyboard; replace it if you prefer only BopBop on screen. **Owner:** approve them.

The artwork is original. Google warns that [youthful animation in a listing](https://support.google.com/googleplay/android-developer/answer/9867159) can make an app count as child-directed, so the declared age groups and the pictures must agree.

## Declarations

Suggested answers follow from what the built app does. **The owner makes every declaration and is responsible for it.**

| Declaration | Suggested answer | Reason |
|---|---|---|
| [Data safety](https://support.google.com/googleplay/android-developer/answer/10787469) | No user data collected or shared | Google defines collecting as sending data off the device. The app has no internet permission. The form is required anyway, except for internal testing. |
| Privacy policy | Needed | Required even when an app collects nothing |
| Ads | No | No advertising code in the bundle |
| App access | All of it, without special access | No sign-in |
| [Target audience](https://support.google.com/googleplay/android-developer/answer/9867159) | 9–12, 13–15, 16–17, 18 and over | Decided by the owner on 2026-12-31. Not yet tried with children aged 9–12. |
| [Families policy](https://support.google.com/googleplay/android-developer/answer/9893335) | Applies | Children are in the audience |
| [Content rating](https://support.google.com/googleplay/android-developer/answer/9859655) | **Owner** fills in the questionnaire | Facts: players type free text that others see on the same device; a small word filter; no violence, gambling, purchases, location, or contact between devices. "Slang Clash" uses mild idioms such as "spill the tea". |
| Permissions | None to declare | The only entry is private to the app and added by an Android library |
| User-generated content | **Policy review** | Text is typed, but never leaves the device or the session. Whether Google counts this is not stated on the pages read. |
| Account deletion | Does not apply | No accounts |

## Testing stages

These are different things:

1. **Internal testing:** a small invited group. Needs a signed bundle and a Play Console app.
2. **Closed testing:** needs the declarations above. Personal accounts created after November 13, 2023 need [12 testers for 14 days in a row](https://support.google.com/googleplay/android-developer/answer/14151465) before asking for production.
3. **Production:** needs everything here, plus Google's review.
