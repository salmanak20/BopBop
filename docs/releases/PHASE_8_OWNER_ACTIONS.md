# Phase 8: what only the owner can do

**Replaced by the [Phase 9 list](PHASE_9_OWNER_ACTIONS.md), which corrects two points: the contact email and the application ID are needed before the app is created.**

**Status: nothing below is done or approved.** Fill in the last column yourself; an empty cell means no. The reasons behind each decision are in the [Phase 7 decisions](PHASE_7_OWNER_DECISIONS.md), whose numbers are used here.

## The shortest way to an internal test

Do these in order. Steps 1 to 6 take about an hour, without waiting for Google.

| # | Do this | How | Done, date |
|---:|---|---|---|
| 1 | Review the changes of this phase, then commit them. Nothing was committed for you. | `git diff`, and the [report](PHASE_8_REPORT.md) | |
| 2 | Decide [A2 and A3](#approvals) before anything is uploaded | Table below | |
| 3 | Create the upload key and test the backup | [Signing guide](ANDROID_SIGNING.md), steps 1 to 4 | |
| 4 | Build the signed bundle | [Signing guide](ANDROID_SIGNING.md), step 5 | |
| 5 | Compare the SHA-256 certificate fingerprint and write it here. It is not secret. | Same step | |
| 6 | Test on at least one real phone | [Phone procedure](DEVICE_TEST_PROCEDURE.md) | |
| 7 | Create or open the Play Console account; finish Google's identity and phone checks | [Checklist](PLAY_CONSOLE_CHECKLIST.md#account) | |
| 8 | Create the app, add testers, upload, and start the internal test yourself | [Checklist](PLAY_CONSOLE_CHECKLIST.md#2-internal-testing) | |

Never send the key or the password to anyone, including an AI assistant.

## Approvals

| | Question | Prepared answer | Your decision, date |
|---|---|---|---|
| A2 | Permanent application ID | `com.salmanak20.bopbop`. It can **never** change after the first upload, and it shows your GitHub user name. | |
| A3 | First version | `0.1.0`, code 1 | |
| A4 | Personal or organization account | None; it changes which name and address become public | |
| A5 | Internal testers | None named | |
| A6 | May testers see the privacy policy marked as a draft? | Yes, for a small private test | |
| B1 | Public developer name | **Missing** | |
| B2 | Public support email | **Missing** | |
| B3 | Where the privacy policy is published | **Missing** | |
| B4 | How long emails are kept; a postal address or none | **Missing** | |
| B5 | Store text, graphics, category | [Drafts](STORE_LISTING_DRAFT.md) | |
| B6 | Age groups on Google Play | 9–12 and older, decided on 2026-12-31. Not declared. | |
| B7 | Does text typed on one shared phone need terms of use? | Open: ask Google Play support or a lawyer | |
| New | Does an app without ads need a neutral age screen? | Probably not, but Google's [Families policy](https://support.google.com/googleplay/android-developer/answer/9893335) is not clear for mixed audiences. Ask together with B7. | |
| B8 | Content rating, data safety, ads and audience forms | [Worksheet](GOOGLE_PLAY_DATA_SAFETY_WORKSHEET.md) | |

B1 to B8 can wait until after the internal test, but not until closed testing.

## Publishing the privacy policy

Not before every box is ticked.

- [ ] B1, B2 and B4 decided
- [ ] Reviewed by a lawyer; see the [questions](PRIVACY_POLICY_DRAFT.md#questions-for-the-lawyer)
- [ ] The five blanks filled in at the top of `lib/features/privacy/privacy_policy.dart`, and the same text in the [draft](PRIVACY_POLICY_DRAFT.md). A test fails if the two differ.
- [ ] The app no longer shows the word "Draft" on its privacy page
- [ ] Published as a normal web page: open in every country, without signing in, not a PDF, not editable by visitors
- [ ] No `[` left on the page
- [ ] Address entered in Play Console, and opened once from a phone
- [ ] New bundle with a higher version code, because the text is inside the app

## Recommended, not blocking

- **Back up the code.** The last three commits exist only on this computer. After your review, push the branch to GitHub.
- **Free some space on drive S:.** Builds need about 3 GB.
- Decide [D1](PHASE_7_OWNER_DECISIONS.md#d-optional-future-improvements) before showing the app to groups: in Slang Clash, the fourth to eighth player never gets a turn.
- Book the legal review now. It is likely to take the longest.
