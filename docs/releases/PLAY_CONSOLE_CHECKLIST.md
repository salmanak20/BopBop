# Play Console checklist

**Status: nothing has been entered in Play Console.** Do the steps in order. "Owner" marks what only you can supply. Google's pages were read on 2026-12-31; read them again before submitting.

## Account

The account type is **unknown**; it is [decision A4](PHASE_7_OWNER_DECISIONS.md#a-required-before-internal-testing).

| | Personal account | Organization account |
|---|---|---|
| [Shown publicly](https://support.google.com/googleplay/android-developer/answer/13628312) | Legal name, country, developer email. The full address if the app earns money. | Legal name, D-U-N-S number, address, email and phone |
| Before starting | Identity check | D-U-N-S number, which can take 30 days |
| [Real phone check](https://support.google.com/googleplay/android-developer/answer/14316361) | New accounts: confirm in the Play Console mobile app that you have a real phone with Android 10 or later. An emulator does not count. | Not mentioned on the page read |
| [Closed test before production](https://support.google.com/googleplay/android-developer/answer/14151465) | Accounts created after November 13, 2023: at least **12 testers, opted in for 14 days in a row** | Page covers personal accounts only |

Google also asks for [app package names to be registered](https://developer.android.com/developer-verification) as part of developer verification. It says Play registers nearly all apps by itself; check that BopBop's is listed.

## 1. Create the app

- [ ] App name: BopBop. Language: English (United States). Game. Free.
- [ ] Application ID, set by the first upload and then permanent: `com.salmanak20.bopbop`
- [ ] Accept Google's declarations (**owner** reads them)

## 2. Internal testing

[Up to 100 testers](https://support.google.com/googleplay/android-developer/answer/9845334). This can start before the listing and declarations are finished, and the Data safety form is not needed yet.

- [ ] Upload key created and backed up; see [signing](ANDROID_SIGNING.md)
- [ ] Bundle built by the script, ending with `All checks passed.`
- [ ] Play App Signing accepted, with a Google-made key
- [ ] Tester email list added
- [ ] Bundle uploaded, with the [release notes](#release-notes) below
- [ ] Upload certificate in Play Console equals yours
- [ ] App installed from the test link on at least two phones, and the [phone tests](DEVICE_TEST_PROCEDURE.md) done
- [ ] Pre-launch report read

## 3. App content and listing (before closed testing)

| Item | Prepared answer | Who |
|---|---|---|
| Privacy policy | Web address **missing**. [Draft](PRIVACY_POLICY_DRAFT.md) | Owner, lawyer |
| Ads | No | Owner confirms |
| App access | Everything is available without signing in | Owner confirms |
| Target audience | 9–12, 13–15, 16–17, 18 and over | Owner |
| Content rating | [Facts for the questionnaire](GOOGLE_PLAY_DATA_SAFETY_WORKSHEET.md#content-rating-facts) | Owner |
| Data safety | [Worksheet](GOOGLE_PLAY_DATA_SAFETY_WORKSHEET.md) | Owner |
| Other declarations shown, such as government, financial, health and advertising ID | The app has none of these. It does not use the advertising ID. | Owner confirms |
| Store listing | [Draft](STORE_LISTING_DRAFT.md) and [graphics](store-assets/README.md) | Owner approves |
| Category | Games > Casual | Owner |
| Contact email | **Missing** | Owner |

## 4. Closed testing

- [ ] Everything in part 3 done
- [ ] The privacy policy in the app has no blanks and no draft notice
- [ ] Version code raised, new bundle built and checked
- [ ] If the 12-tester rule applies: 12 or more people opted in, for 14 days without a break. Invite more than 12, since anyone who leaves starts again.
- [ ] Feedback written down. Google asks about it when you apply for production.

## 5. Production

- [ ] Legal review, trademark search, countries chosen
- [ ] Tried by children aged 9–12 with their parents' agreement
- [ ] Production access granted, if the rule applies
- [ ] Policy pages read again
- [ ] Staged rollout, started by the **owner**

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
