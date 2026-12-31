# Google Play checklist

> **Phase 5 record.** For the offline app, the current version is the [store listing draft](../../releases/STORE_LISTING_DRAFT.md) and [Phase 6 report](../../releases/PHASE_6_REPORT.md).

**Status: not ready to submit.** Nothing has been uploaded and no Play Console app exists. "Owner" marks what only the project owner can supply; nothing has been invented to fill a gap. Policy sources are in the [child safety and privacy assessment](../../security/CHILD_SAFETY_AND_PRIVACY_ASSESSMENT.md). Pages were read on 2026-12-31.

## Release configuration

| Item | Now | Before release |
|---|---|---|
| Application ID | `com.salmanak20.bopbop` | Confirm it. It can never change after the first upload. |
| Version | `0.1.0`, code `1`, from `pubspec.yaml` | Raise the code for every upload |
| Minimum Android | 7.0 (API 24), Flutter's default | Confirm |
| Target Android | API 36 | Meets Google's [current requirement](https://support.google.com/googleplay/android-developer/answer/11926878) for new apps |
| Signing | Debug key, because no upload key exists. Google Play refuses it. | **Owner:** create an upload key, keep a backup, fill in `android/key.properties` |
| Debug and release | Plain HTTP is allowed in debug builds only | — |
| Firebase settings | Not in this app. The online project takes them at build time. No `google-services.json` and no project values are in the repository. | Separate staging and production projects |
| Backups | Off, so a guest identity is not copied to the cloud | — |
| Ads and purchases | None in the app | **Owner:** confirm |
| Permissions | None that a user would notice; no internet access. See the [phase report](README.md#android). | — |
| App size and crash checks | Not measured on a device | Play pre-launch report |

`android/key.properties` is ignored by Git. It needs four lines, `storeFile`, `storePassword`, `keyAlias` and `keyPassword`. Never commit it or the key.

## Recommended first listing

Submit the offline app first, with online play left out of the build. It sends no data, so the data and content declarations are far simpler. Since 2026-12-31 it also contains no Firebase code: online play is a separate project. That matters because children are in the audience, and Google allows only SDKs approved for child-directed services. Adding online play later brings the question back.

## Store listing

| Item | Google's format | State |
|---|---|---|
| App name | Up to 30 characters | "BopBop", pending a trademark check (**Owner**) |
| Short description | Up to 80 characters | Draft below |
| Full description | Up to 4,000 characters | Draft below |
| App icon | 512 × 512 PNG | **Missing.** The app still uses Flutter's default icon. |
| Feature graphic | 1,024 × 500 | **Missing** |
| Phone screenshots | At least 2 | **Missing.** Take them on a real phone. |
| Privacy policy URL | Public web page, and shown in the app | [Draft written](../../legal/PRIVACY_POLICY_DRAFT.md) and shown in the app, marked as a draft. **Owner:** fill the blanks, legal review, publish it. Do not submit while the app still shows the draft notice. |
| Support email | Shown publicly | **Missing (Owner)** |
| Developer name and address | As Google requires for the account | **Missing (Owner)** |

**Draft short description:** Silly offline party games to play alone or by passing one phone around.

**Draft full description:**

> BopBop is a set of quick comedy games for friends and family.
>
> - Judge-a-Lot: argue ridiculous everyday cases and pick the best verdict.
> - Wrongos: give the funniest wrong answer.
> - Slang Clash: guess what expressions from different eras mean.
> - Roast-a-Thing: tease objects that cannot be offended.
>
> Play alone or pass one phone around. No account and no internet needed.

The draft describes the offline app only. Do not mention online play, safety or suitability for children until those are reviewed.

## Declarations

| Declaration | State |
|---|---|
| Target audience and age groups | Decided: 9–12, 13–15, 16–17, and 18 and over; see the [comparison](../../security/CHILD_SAFETY_AND_PRIVACY_ASSESSMENT.md#audience-all-ages). Try the app with children aged 9–12 first, then legal review. |
| Families policy | Applies, because children are in the audience. Needs a privacy policy, suitable content and approved SDKs. |
| Content rating questionnaire | Not started. Answer from the real content, including text that players write. Do not guess a rating. |
| Data safety | Not started. Offline: the app sends nothing. Online: player ID, nickname, answers, reports, and the IP address Firebase processes. |
| Ads | No ads in the code |
| User-generated content | Online play is user-generated content: terms, moderation, reporting and blocking are required |
| Account deletion | In the app for online play. A **web page is missing**. |
| Child safety standards | Check whether it applies to online play |
| Reviewer access | No sign-in for offline play |

## Testing before release

1. Run the [device test plan](DEVICE_TEST_PLAN.md) on real phones.
2. Use Play's internal testing track.
3. Personal developer accounts created after November 13, 2023 need [at least 12 testers for 14 days in a row](https://support.google.com/googleplay/android-developer/answer/14151465) in closed testing.
4. Release gradually, in reviewed countries only.
