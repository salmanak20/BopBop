# Privacy policy draft

**Draft, not published and not legal advice.** It covers only the offline app, checked against the code, the built bundle and a running copy on 2026-12-31. Fill in every **[BLANK]** and have a lawyer review it before use. The text to publish is between the two lines.

The app shows the same text, from [privacy_policy.dart](../../lib/features/privacy/privacy_policy.dart). Change both together; a test fails if they differ. The blanks are at the top of that file, and the app marks the policy as a draft until all of them are filled. If no postal address is needed, remove that line from both.

---

# BopBop Privacy Policy

**Effective date:** [DATE]

BopBop is a set of comedy games made by **[DEVELOPER NAME]** ("we"). You can play alone or by passing one device around.

## The short version

BopBop works offline. It does not collect your personal information, and it does not send anything you type to us or to anyone else. There are no accounts, no ads and no tracking.

## What stays on your device

**While you play.** The nicknames and answers you type are kept in the device's memory for that game only. So are votes, scores, and any answer a player reports during a game. The app does not save them, and they are gone when the game or the app closes.

**Between games.** The app saves two settings on your device:

- whether you have finished the introduction
- whether you chose the light, dark or device color setting

We cannot see any of this.

## What we collect and share

Nothing. The app does not ask for internet access, so it cannot send us information. It does not use your location, camera, microphone, contacts, photos or advertising ID. It contains no advertising or analytics tools. Because we do not receive your information, we do not sell it or share it.

## Things outside the app

- **Google Play** provides the download and handles information under [Google's privacy policy](https://policies.google.com/privacy). Google may show us general statistics and crash reports, depending on your device settings. We use them only to fix and improve the app.
- **Your keyboard** may be made by another company, with its own privacy policy.
- **If you copy text**, or use the choices Android shows for selected text, such as Share, the app you pick receives that text.
- **If you email us**, we receive your email address and what you write. We use them only to reply to you and to fix problems. We delete them after **[PERIOD]**.

## Children

BopBop is for ages 9 and older, and children may play it. We do not knowingly collect personal information from children, and the app has no chat, no online play and no links to social media.

We suggest using a made-up nickname. Parents and guardians who have a question, or think a child has emailed us personal information, can contact us and we will delete it.

## Keeping and deleting information

The two saved settings stay until you clear the app's data in your device settings or uninstall BopBop. The app does not include them in device backups. We hold no copy, so there is nothing for us to delete.

## Security

The information stays on your device, in storage that Android keeps private to the app.

## Your rights

Depending on where you live, you may have rights to see, correct or delete personal information, and to complain to a data protection authority. We hold none from the app itself. For an email you sent us, use the contact below.

## Changes

If the app starts to handle information differently, we will update this policy and its date before that version is released. If the change matters to you, we will also tell you in the app.

## Contact

**[DEVELOPER NAME]**
Email: **[PRIVACY OR SUPPORT EMAIL]**
**[POSTAL ADDRESS]**

---

## What only you can supply

| Blank | Note |
|---|---|
| Effective date | The day it is published |
| Developer name | The same name as the Google Play listing |
| Email | One that someone reads. A dedicated address is better than a personal one, because it will be public. |
| How long emails are kept | Choose a period you will really follow |
| Postal address | Ask the lawyer |

## Wording that needs a lawyer

The facts about the app were [checked](#how-each-claim-was-checked). These parts are legal wording and were not reviewed by a professional:

| Part | Why |
|---|---|
| "does not collect your personal information" | "Collect" and "personal information" have legal meanings that differ by country |
| Children | Children's privacy laws; "knowingly" is a legal term |
| Your rights | Rights differ by country, and some need exact wording |
| Changes | How people must be told about changes |
| Things outside the app | What Google, a keyboard maker or an email provider does |
| Contact | Whether an address or a representative is required |

## Questions for the lawyer

1. Does each launch country need extra wording, such as a named representative, a legal basis or a specific children's notice?
2. Is the children's section right for the United States, the European Union and the United Kingdom, where children aged 9–12 will play?
3. Is the wording about Google Play statistics and crash reports complete?
4. Which languages must it be published in?

## How each claim was checked

| Claim | Evidence |
|---|---|
| Only two settings are saved | [app_preferences.dart](../../lib/app/app_preferences.dart) is the only code outside online play that stores anything |
| Games are not saved | [game_session.dart](../../lib/features/games/game_session.dart) keeps them in memory |
| No internet access, location, camera or other permission | [Bundle check](ARTIFACT_VERIFICATION.md), plus an automated test |
| No ads, analytics or Firebase | The app's only added package is `shared_preferences`, and the release bundle was searched |
| Not in backups | Backups and device transfer are off in the Android settings |
| Copying and sharing selected text | Seen on the emulator: Android offers Cut, Copy, Share and Read aloud |
| Games leave nothing behind | The app's files were read on the emulator after the games: only the settings file, and two files made by Android |

Statements about Google Play, keyboards and email describe things outside the code, so they could not be tested.

## Google's requirements

From the [User Data policy](https://support.google.com/googleplay/android-developer/answer/10144311), read on 2026-12-31:

| Requirement | State |
|---|---|
| Needed even if the app handles no personal data | This draft |
| Titled as a privacy policy, naming the app or developer | Done |
| A contact for privacy questions | **Blank** |
| Data types, sharing, security, keeping and deleting | Done |
| A public web page, open in every country, not a PDF, not editable by visitors | **You need to host it** |
| Also available in the app, as a link or as text | Done, with the blanks still showing. The full text opens from Settings and Profile, and works offline. |

## When this must change

This draft is wrong for any version with online play. That version sends a guest ID, nicknames, answers, votes and reports to a server, and needs its own policy first. See the [data list](../security/ONLINE_LAUNCH_READINESS.md#data-handled-when-online-play-is-enabled).
