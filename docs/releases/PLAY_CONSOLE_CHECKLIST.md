# Play Console checklist

**Status: nothing has been entered in Play Console.** Do the steps in order. "Owner" marks what only you can supply. Google's pages were read on 2026-12-31, and the main ones again in Phase 9; read them again before submitting.

Decisions are in the [owner's list](PHASE_10_OWNER_ACTIONS.md). Where things stand is in the [release checklist](PHASE_10_RELEASE_CHECKLIST.md).

## Mandatory or conditional

"Always" means Google asks it of every app at that stage. This is a reading of Google's pages, not legal advice.

| Requirement | Internal test | Closed test and production | BopBop |
|---|---|---|---|
| Developer account with checked identity | Always | Always | **Missing** |
| [Name, package name, contact email, terms](https://support.google.com/googleplay/android-developer/answer/9859152) to create the app | Always | Always | ID, version and email approved. Terms **open**. |
| Signed bundle, [target API 36](https://support.google.com/googleplay/android-developer/answer/11926878) | Always | Always | API 36 done; signature **missing** |
| [Privacy policy](https://support.google.com/googleplay/android-developer/answer/9859455): web page, and link or text in the app | Google's testing page does not mention it | Always, even without any data | In the app, as a draft. Web page **missing**. |
| Ads, target audience, content rating | Google's testing page allows a test before app setup is complete | Always | Answers prepared |
| [Data safety form](https://support.google.com/googleplay/android-developer/answer/10787469) | Not needed while the app is only there | Always, also with "No data collected" | Answers prepared |
| Listing, icon, feature graphic, 2 or more screenshots | Not needed first | Always | Drafts ready |
| [Families policy](https://support.google.com/googleplay/android-developer/answer/9893335) | — | Only if an age group includes children. **Applies:** 9–12 is chosen. | Review open |
| [Real phone check](https://support.google.com/googleplay/android-developer/answer/14316361) | Not stated | Only new personal accounts | Account type open |
| [12 testers for 14 days](https://support.google.com/googleplay/android-developer/answer/14151465) | No | Only for production, and only personal accounts created after November 13, 2023. The internal test does not replace it. | Account type open |
| [Account deletion](https://support.google.com/googleplay/android-developer/answer/13327111) | — | Only if the app lets people create an account | Does not apply: no accounts. Answer the form's deletion questions anyway if shown. |
| Sign-in details for reviewers | — | Only if part of the app is locked | Does not apply |
| Permission declaration | — | Only for sensitive permissions such as SMS | Does not apply |
| Families-approved ad tools | — | Only with ads | Does not apply |
| Terms for user-generated content | — | Only if that policy applies | **Unclear**, see below |

### Not clear from Google's pages

- **Neutral age screen.** The summary of the [Families policy](https://support.google.com/googleplay/android-developer/answer/9893335) says an app for a mixed audience "must include a neutral age screen", so that children only see non-personalized ads. The full policy asks for it only "if you serve ads". BopBop has no ads, so probably not needed; ask Google.
- **User-generated content.** Whether text typed on one shared phone counts; see the [worksheet](GOOGLE_PLAY_DATA_SAFETY_WORKSHEET.md#policy-questions-still-open).

## Account

The account type is **unknown**; it is [decision A4](PHASE_7_OWNER_DECISIONS.md#a-required-before-internal-testing).

| | Personal account | Organization account |
|---|---|---|
| [Shown publicly](https://support.google.com/googleplay/android-developer/answer/13628312) | Legal name, country, developer email. The full address if the app earns money. | Legal name, D-U-N-S number, address, email and phone |
| Before starting | Identity check | D-U-N-S number, which can take 30 days |
| [Real phone check](https://support.google.com/googleplay/android-developer/answer/14316361) | New accounts: confirm in the Play Console mobile app that you have a real phone with Android 10 or later. An emulator does not count. | Not mentioned on the page read |
| [Closed test before production](https://support.google.com/googleplay/android-developer/answer/14151465) | Accounts created after November 13, 2023: at least **12 testers, opted in for 14 days in a row** | Page covers personal accounts only |

Google also asks for [app package names to be registered](https://developer.android.com/developer-verification) as part of developer verification. For a new app, [Play Console does this](https://developer.android.com/developer-verification/guides/google-play-console) when you create it. Check it on the Play Console home page. Installing with `adb` is not affected.

## 1. Create the app

- [ ] App name: BopBop. Language: English (United States). Game. Free.
- [ ] Package name, asked **here** and then permanent: `com.salmanak20.bopbop` (approved)
- [ ] Contact email for players, asked **here** and public: `support.bopbop@gmail.com` (approved)
- [ ] Accept the program policies, US export laws and Play App Signing terms (**owner** reads them)

## 2. Internal testing

[Up to 100 testers](https://support.google.com/googleplay/android-developer/answer/9845334). This can start before the listing and declarations are finished, and the Data safety form is not needed yet. The page does not say whether a privacy policy is needed at this stage; follow what Play Console shows. Until Google's first review, testers may see a **temporary name** instead of BopBop.

The whole path, once the [account](#account) exists:

1. Make the signed bundle with the [signing guide](ANDROID_SIGNING.md).
2. In Play Console, create the app (part 1 above).
3. Open **Testing > Internal testing**, then the **Testers** tab. Create an email list and add the testers' Google account addresses. Keep that list out of this project. Enter an address for feedback; testers see it when they join.
4. On the **Releases** tab, choose **Create new release**. Keep the app signing key made by Google.
5. Upload `app-release.aab`, and paste the [release notes](#release-notes).
6. Read every warning. Then **you** choose to start the rollout to internal testing.
7. Copy the link from the **Testers** tab and send the [invitation](#invitation-for-testers). Google says the first link can take several hours to work.

Menu names can differ slightly from these.

- [ ] Upload key created and backed up; see [signing](ANDROID_SIGNING.md)
- [ ] Bundle built by the script, ending with `All checks passed.`
- [ ] App signing key made by Google
- [ ] Tester email list and feedback address added
- [ ] Bundle uploaded, with the [release notes](#release-notes) below
- [ ] Upload certificate in Play Console equals yours
- [ ] App installed from the test link on at least two phones, and the [phone tests](DEVICE_TEST_PROCEDURE.md) done
- [ ] Pre-launch report read

### Invitation for testers

Fill in the brackets. Send it yourself, only to people on the list.

```text
Hi! You are invited to try BopBop, a set of four short comedy games, before it is released.

1. On your Android phone, open this link with the Google account [ADDRESS ON THE LIST]: [TEST LINK]
2. Choose to become a tester, then install the app from Google Play. It may show a temporary name instead of BopBop.
   If the page is not found, wait a few hours and try again. You cannot find the app by searching.
3. Play each game once alone and once with someone else. Use made-up names.

It needs no internet, account or permission. The privacy policy in the app is still a draft, with blanks.
Please send feedback by [DATE] to support.bopbop@gmail.com.
To stop, open the link again, choose to leave the test, and uninstall the app.
```

If a tester is under 18, ask a parent or guardian first.

### Feedback form

Google describes private feedback through Google Play only for closed and open tests. Enter `support.bopbop@gmail.com` as the feedback address on the **Testers** tab.

```text
Phone and Android version:
Large text, TalkBack or a keyboard used?
Which games, and with how many players?
Did the app close or freeze? What did you do just before?
Was anything cut off, covered or unreadable?
Was anything confusing? Which screen?
Did the app refuse an ordinary sentence? Which one?
Was anything unsuitable for a 9-year-old?
Would you play again? Why, or why not?
```

Ask for no names, ages or answers typed by children. Screenshots should show made-up names.

| What comes in | Do this |
|---|---|
| Crash, lost text, wrong score, a page that cannot be used | Fix before closed testing |
| Unsuitable content | Fix before anyone else gets the app |
| Confusing wording, a wish | Write it down; decide later |

## 3. App content and listing (before closed testing)

| Item | Prepared answer | Who |
|---|---|---|
| Privacy policy | Web address **missing**. [Draft](PRIVACY_POLICY_DRAFT.md) | Owner, lawyer |
| Ads | No | Owner confirms |
| App access | Everything is available without signing in | Owner confirms |
| Target audience | 9–12, 13–15, 16–17, 18 and over | Owner |
| Neutral age screen, if the form asks | None. Google ties it to [ads that children must not see](https://support.google.com/googleplay/android-developer/answer/9867159), and BopBop has no ads. The [Families policy](https://support.google.com/googleplay/android-developer/answer/9893335) itself is worded more broadly for mixed audiences. | Owner asks Google support |
| Content rating | [Facts for the questionnaire](GOOGLE_PLAY_DATA_SAFETY_WORKSHEET.md#content-rating-facts) | Owner |
| Data safety | [Worksheet](GOOGLE_PLAY_DATA_SAFETY_WORKSHEET.md) | Owner |
| Other declarations shown, such as government, financial, health and advertising ID | The app has none of these. It does not use the advertising ID. | Owner confirms |
| Store listing | [Draft](STORE_LISTING_DRAFT.md) and [graphics](store-assets/README.md) | Owner approves |
| Category | Games > Casual | Owner |
| Contact email | `support.bopbop@gmail.com` | Approved |

## 4. Closed testing

- [ ] Everything in part 3 done
- [ ] The privacy policy in the app has no blanks and no draft notice
- [ ] Version code raised, new bundle built and checked
- [ ] If the 12-tester rule applies: 12 or more people opted in, for 14 days without a break. Invite more than 12, since anyone who leaves starts again.
- [ ] Feedback written down. Google asks about it when you apply for production.

## 5. Production

Google shows free games on [Google Play Games on PC](https://support.google.com/googleplay/android-developer/answer/9859152) by default. BopBop was never tried there: test it, or turn that off.

- [ ] Legal review, trademark search, countries chosen
- [ ] Tried by children aged 9–12 with their parents' agreement
- [ ] Production access granted, if the rule applies
- [ ] Policy pages read again
- [ ] Staged rollout, started by the **owner**

## Coming changes at Google

None of these blocks an internal test now. Read on 2026-12-31.

| From | Rule | BopBop |
|---|---|---|
| February 15, 2027 | [Limits on memory, and on code size for games with over 50 MB of code](https://support.google.com/googleplay/android-developer/answer/18852573) (preview page) | Far below in the emulator measurements. Watch Android vitals after release. |
| April 2027 | [Apps must adapt to foldables, tablets and split screen](https://developer.android.com/blog/posts/google-play-adaptive-quality-standards) to publish or update | The app rotates and resizes, and automated tests cover five sizes. **Not run** on a real foldable or tablet. |
| April 2027 | Three foldable screenshots, besides the phone ones. [Google's graphics page](https://support.google.com/googleplay/android-developer/answer/9866151) still calls them optional. | **Not made** |
| August 2027 | New versions must target API 37 | Now 36 |

## Release notes

Limit: [500 characters per language](https://support.google.com/googleplay/android-developer/answer/9859348), no advertising.

```text
<en-US>
First test version of BopBop.
Four short comedy games: Judge-a-Lot, Wrongos, Slang Clash and Roast-a-Thing.
Play alone or pass one phone around. Works without internet.
Please try different phones, large text and TalkBack, and tell us what is confusing.
</en-US>
```
