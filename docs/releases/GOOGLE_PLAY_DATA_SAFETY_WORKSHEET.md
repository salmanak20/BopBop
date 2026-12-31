# Google Play data safety worksheet

**Status: prepared, nothing submitted.** For the owner, who makes every declaration and is responsible for it. It covers the offline app only. Google's pages were read on 2026-12-31; the form can change, so read each question as shown.

## Suggested answers

| Question in the form | Suggested answer | Evidence |
|---|---|---|
| Does the app collect or share any of the listed user data? | **No** | Google defines [collecting](https://support.google.com/googleplay/android-developer/answer/10787469) as sending data off the device. The app cannot: see [below](#how-this-was-checked). |
| Encrypted in transit? | Usually not asked after "No" | Nothing is sent |
| A way to ask for deletion? | Usually not asked after "No" | Nothing is held |
| Privacy policy | Required even with "No" | Web address **missing (owner)** |

The form is [not needed](https://support.google.com/googleplay/android-developer/answer/10787469) while the app is only in internal testing. It is needed for closed testing and later.

## What the app handles

| Data | Where | How long | Leaves the device? |
|---|---|---|---|
| `onboarding_complete_v1`: introduction finished | App's private storage | Until storage is cleared or the app is removed | No |
| `theme_mode_v1`: light, dark or system | Same | Same | No |
| Nicknames | Memory | Until the game screen is left or the app closes | No |
| Answers, votes, scores, reports | Memory | Until the next round, replay, leaving or closing | No |
| Diagnostics, analytics, device or advertising identifiers | Not created or read by the app | — | No |

## What is outside the app

- **Copying and sharing.** Android's text menu lets a player copy an answer or policy text, or hand it to another app. Only the player can do that, one selection at a time.
- **Keyboard.** The app asks it not to learn from names and answers. A keyboard may ignore that.
- **Autofill.** Turned off for names and answers since Phase 7. Before, Android's autofill service could read those fields.
- **Google Play.** Google may show the owner statistics and crash reports. That is Google's own collection.

## How this was checked

| Claim | Check |
|---|---|
| Cannot use the network | The built bundle asks for no internet permission, and Android gave the running app no network group |
| No ads, analytics, Firebase or Google Play services code | Search of every file in the built bundle; see the [bundle check](ARTIFACT_VERIFICATION.md) |
| Only one added package, `shared_preferences` | [offline_app_test.dart](../../test/offline_app_test.dart) |
| Only two settings are saved | The app's files on the emulator after playing; see the [report](PHASE_7_REPORT.md#14-privacy-review) |
| Backups are off | Merged manifest and the built bundle |

Run the checks again for every release. The answers are wrong for any version with online play.

## Content rating facts

For the [questionnaire](https://support.google.com/googleplay/android-developer/answer/9859655). **The owner answers it.** No rating is predicted here.

| Topic | Fact |
|---|---|
| Violence, blood, fear, sex, drugs, gambling | None in the built-in text. The "Judge" theme is about pizza and blanket forts. |
| Language | Mild. "Roast" means teasing an object. Slang Clash includes "spill the tea" (gossip). |
| Text by players | Yes. Up to 140 characters, shown to others on the same device. A small English word filter, which misses much. |
| Players contacting each other through the app | No. No network, accounts, chat or profiles. |
| Location, purchases, ads | None |

If the form asks whether users can exchange content, describe the shared-device play instead of answering a plain no.

## Policy questions still open

| Question | What the page says | Who |
|---|---|---|
| Is text typed on a shared phone "user-generated content"? | [It covers](https://support.google.com/googleplay/android-developer/answer/9876937) content visible to at least some of the app's users, and gives no exception for one device. If it applies, players must accept terms before writing. None exist. | Google support or legal |
| Is it a "social feature" for children? | The [Families policy](https://support.google.com/googleplay/android-developer/answer/9893335) means sharing free text or talking to large groups. It would call for a safety reminder and adult controls. | Google support or legal |
| Does a mixed audience need a neutral age screen when the app has no ads? | The [Families policy](https://support.google.com/googleplay/android-developer/answer/9893335) summary asks for one for mixed audiences. Google's [audience page](https://support.google.com/googleplay/android-developer/answer/9867159) explains it as a way to keep unsuitable ads from children. BopBop has no ads and no age screen. | Google support or legal |
| Do US state laws on age and app stores ask anything of this app? | A [comparison from June 2026](https://fpf.org/blog/comparing-enacted-app-store-accountability-acts/) says Texas's law is in effect while a court case continues, and that Utah and Louisiana have similar laws. It describes duties for developers, such as asking the store for age signals, and lists no exception for apps that collect nothing. BopBop does not use Google's [Age Signals API](https://developer.android.com/google/play/age-signals/overview). This may have changed since June. | Legal, before choosing the United States |
| COPPA, GDPR, UK Children's Code | See the [assessment](../security/CHILD_SAFETY_AND_PRIVACY_ASSESSMENT.md#4-legal-review-needed) | Legal |
