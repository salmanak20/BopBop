# Privacy policy: facts and requirements

**Status: facts for the owner and a lawyer.** This is not a policy, not legal advice, and not a statement of compliance. The policy text itself is a [separate draft](PRIVACY_POLICY_DRAFT.md), also shown in the app and marked there as a draft.

## What the offline app stores

Checked in the code, in the built files and on an emulator on 2026-12-31.

| Data | Where | Kept |
|---|---|---|
| `onboarding_complete_v1`: whether the introduction was finished | The app's private storage, in `files/datastore/FlutterSharedPreferences.preferences_pb` | Until the app's storage is cleared or it is uninstalled |
| `theme_mode_v1`: light, dark or system. Saved once a theme is chosen. | Same file | Same |
| Nicknames, answers, votes, scores and reports | Memory only, never written to a file by the app | Until the game is left or the app closes |

After the emulator games, the settings file held only the first entry, because no theme had been chosen. The two other files there, `profileInstalled` and a compiled-code cache, are made by Android and contain nothing about the player.

**What leaves the device: nothing, by the app itself.** The release build has no internet permission, so Android refuses every connection. It contains no ads, analytics, crash reporting, account or social code. Its only library besides Flutter is `shared_preferences`, which stores the two settings.

**Clearing it:** Android Settings > Apps > BopBop > Storage > Clear storage, or uninstalling. Leaving a game removes its names, answers and scores.

**Backups:** off, both to the cloud and to a new phone, so the settings are not copied.

**The keyboard** belongs to the device, not to BopBop. The app asks it not to learn from what is typed. A keyboard may ignore that.

**Autofill** is off for names and answers since Phase 7. Before, Android's autofill service, usually Google's, could read those fields.

**Copy and Share.** Android's menu for selected text lets a player copy it or send it to another app. The policy draft says so.

## What Google asks of the policy

From the [User Data policy](https://support.google.com/googleplay/android-developer/answer/10144311), read on 2026-12-31. It applies even to apps that use no personal data.

| Requirement | State |
|---|---|
| Public web page that works in every country, not a PDF, not editable by visitors | **Owner:** publish it |
| Link in Play Console, and the policy or a link inside the app | In the app: done. Play Console: **owner** |
| Clearly labelled as a privacy policy | Done |
| Names the app or the developer shown in the listing | App: done. Developer: **owner** |
| A privacy contact | `support.bopbop@gmail.com`, approved on 2027-01-01 |
| Which data is used, how, and with whom it is shared | Drafted from the facts above |
| Safe handling, retention and deletion | Drafted; the retention period for emails is the **owner's** decision |

## Needs the owner

Developer name, postal address if required, effective date, how long support emails are kept, and where the page is published. The blanks are at the top of [privacy_policy.dart](../../lib/features/privacy/privacy_policy.dart). The approved email there also fills the Support line in Settings.

## Needs legal review

- The whole policy text, before it is published.
- Whether children's privacy law, such as COPPA in the United States, the GDPR and the UK Children's Code, asks for anything more when an app stores two settings on the device and sends nothing.
- The statement about what Google may show the developer, such as crash reports.
- Whether terms of use are needed. None exist, and none were written.
- Each launch country.
