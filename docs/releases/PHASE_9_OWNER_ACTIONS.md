# Phase 9: what only the owner can do

**Replaced by the [Phase 10 list](PHASE_10_OWNER_ACTIONS.md).** Kept as a record.

**Status: nothing below is done or approved, except where a date is given.** Fill in the last column yourself; an empty cell means no. This list replaces the [Phase 8 list](PHASE_8_OWNER_ACTIONS.md). Codes in brackets are the numbers used in the [Phase 7 decisions](PHASE_7_OWNER_DECISIONS.md), where the background is.

Never send the key or its password to anyone, including an AI assistant.

## Corrected since Phase 8

Phase 8 said the email address could wait until after the internal test, and that the application ID becomes permanent with the first upload. [Google's page](https://support.google.com/googleplay/android-developer/answer/9859152) asks for **both when you create the app**, before any upload. Google then [registers the ID to your account](https://developer.android.com/developer-verification/guides/google-play-console). Decide 1 and 5 before you press **Create app**.

## Needed for internal testing

In this order. "Production" shows whether the item also blocks the public release.

| # | What is needed | Why | Exact action | Internal test | Production | Your decision, date |
|---:|---|---|---|---|---|---|
| 1 | Approve the application ID `com.salmanak20.bopbop` (A2) | Google: package names "can't be deleted or re-used". It is public, and contains your GitHub user name. | Write yes, or another ID, before creating the app | **Blocks** | **Blocks** | |
| 2 | Approve version 0.1.0, code 1 (A3) | Every later upload needs a higher code | Write yes, or another version | **Blocks** | **Blocks** | |
| 3 | Upload key, with a tested backup (A1) | Google Play refuses unsigned bundles | [Signing guide](ANDROID_SIGNING.md), steps 1 to 4. Write the SHA-256 fingerprint here; it is not secret. | **Blocks** | **Blocks** | |
| 4 | Signed bundle | The file to upload | [Signing guide](ANDROID_SIGNING.md), step 5. It must end with `All checks passed.` | **Blocks** | **Blocks** | |
| 5 | Public contact email (B2) | Asked when the app is created, and shown to players. Also a blank in the privacy policy. | Create an address used only for BopBop, and write it here | **Blocks** | **Blocks** | |
| 6 | Play Console account, personal or organization (A4) | It decides which name and address become public, and whether the 12-tester rule applies | Choose with the [account table](PLAY_CONSOLE_CHECKLIST.md#account), then finish Google's identity check | **Blocks** | **Blocks** | |
| 7 | Accept Google's program policies, US export laws and Play App Signing terms | Asked when the app is created. They are legal agreements in your name. | Read and accept them yourself | **Blocks** | **Blocks** | |
| 8 | Test on at least one real phone (C5) | Nothing has ever run on a phone. This is this project's own condition, not Google's. | [Phone procedure](DEVICE_TEST_PROCEDURE.md); connecting one takes four steps | **Blocks** | **Blocks**: two phones | |
| 9 | Testers, and an address for their feedback (A5) | Google shows the feedback address where testers join | Collect Google account emails, up to 100. Keep the list out of this project. | **Blocks** | No | |
| 10 | May testers see a privacy policy marked as a draft, with blanks? (A6) | That is what the app shows now | Write yes or no. No means doing 12 to 15 first, and a new bundle. | **Blocks** | — | |
| 11 | Start the internal test | It gives the app to other people | Press the button yourself | **Blocks** | — | |

## Needed later

None of these blocks the internal test. All block production, and those marked ● already block closed testing.

| # | | What is needed | Why | Exact action | Your decision, date |
|---:|---|---|---|---|---|
| 12 | ● | Public developer name (B1) | Shown on Google Play and in the policy. Creating the account may already ask for it. | Write it here | |
| 13 | ● | How long support emails are kept; a postal address or none; the effective date (B4) | Blanks in the [policy draft](PRIVACY_POLICY_DRAFT.md) | Choose a period you will keep to. Ask the lawyer about the address. | |
| 14 | ● | Legal review of the policy and of children's privacy law (C1) | Not legal advice so far; children aged 9–12 are in the audience | Send a lawyer the [draft and its questions](PRIVACY_POLICY_DRAFT.md#questions-for-the-lawyer). Strictly, Google does not ask for this; it is strongly recommended. | |
| 15 | ● | Public web address of the policy (B3) | Google requires it for every app, even one that collects nothing | Follow [publishing the policy](#publishing-the-privacy-policy) | |
| 16 | ● | Age groups 9–12, 13–15, 16–17, 18 and over (B6) | With 9–12, Google's Families policy applies | Chosen on 2026-12-31. Confirm, then declare it in Play Console. | |
| 17 | ● | Is text typed on one shared phone user-generated content? (B7) | If so, players must accept terms before writing. None exist. | Ask Google Play support or the lawyer | |
| 18 | ● | Does an app without ads need a neutral age screen? | Google's page [contradicts itself](PLAY_CONSOLE_CHECKLIST.md#not-clear-from-googles-pages) | Ask together with 17 | |
| 19 | ● | Ads, sign-in, content rating and data safety forms (B8) | Legal statements in your name | Use the [worksheet](GOOGLE_PLAY_DATA_SAFETY_WORKSHEET.md); read each question as shown | |
| 20 | ● | Store text, graphics and category (B5) | Public statements | Read the [draft](STORE_LISTING_DRAFT.md) and the [graphics](store-assets/README.md), then write yes or changes | |
| 21 | | Slang Clash with two, or with four or more players (D1) | [Turns are uneven](../games/SLANG_CLASH.md#known-limitation-turns-are-uneven); from the fourth player on, nobody gets a turn | Keep it, set a limit of three players, or add rounds. Recommended before production, not required by Google. | |
| 22 | | Trademark search for the name and mascot (C2) | A conflict after launch is costly | Ask a trademark professional | |
| 23 | | Try the app with children aged 9–12 (C4) | Google expects an app to be designed for each group it declares | With their parents' agreement | |
| 24 | | Countries (C3) | Laws differ; some US states have [app store age laws](GOOGLE_PLAY_DATA_SAFETY_WORKSHEET.md#policy-questions-still-open) | Choose after 14 | |
| 25 | | Closed test: 12 testers, 14 days in a row | Only for personal accounts created after November 13, 2023 | [Checklist](PLAY_CONSOLE_CHECKLIST.md#4-closed-testing) | |
| 26 | | Google Play Games on PC | Google shows free games there [by default](https://support.google.com/googleplay/android-developer/answer/9859152). BopBop was never tried on a PC. | Try it there, or turn it off in Play Console | |

## Publishing the privacy policy

Not before every box is ticked.

- [ ] 5, 12 and 13 decided, and 14 done
- [ ] The five blanks filled in at the top of `lib/features/privacy/privacy_policy.dart`, and the same text in the [draft](PRIVACY_POLICY_DRAFT.md). A test fails if the two differ.
- [ ] The app no longer shows the word "Draft" on its privacy page
- [ ] Published as a normal web page: open in every country, without signing in, not a PDF, not editable by visitors
- [ ] No `[` left on the page
- [ ] Address entered in Play Console, and opened once from a phone
- [ ] New bundle with a higher version code, because the text is inside the app
