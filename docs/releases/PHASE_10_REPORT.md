# Phase 10: Google Play internal testing preparation

**PHASE 10: PARTIAL** · 2027-01-01 · offline app only

**BopBop is not ready for Google Play internal testing.** There is no upload key, so there is no signed bundle. No phone was connected. No Play Console application was created. What the owner has to do is in the [owner's list](PHASE_10_OWNER_ACTIONS.md).

Status words used in the Phase 10 documents: **Completed** (done), **Verified** (checked by a command in this phase), **Blocked** (cannot be done until something else exists), **Awaiting owner** (a decision or action that only the owner can take), **Not applicable**.

## 1. Owner-approved decisions

Approved by the owner in the Phase 10 instructions, 2027-01-01.

| Decision | Value | Status |
|---|---|---|
| Application ID | `com.salmanak20.bopbop` | **Verified** in the Gradle file and the built bundle |
| Version | `0.1.0+1` | **Verified** in `pubspec.yaml` and the built bundle |
| Public contact email | `support.bopbop@gmail.com` | **Completed**: in the app, policy draft, listing draft and tester texts. The mailbox itself was not tested. |
| Distribution | Worldwide | **Completed** in the documents. Legal review of launch countries is still open. |
| Audience | Mixed (ages 9–12, 13–15, 16–17, 18 and over) | **Completed** in the documents |

## 2. Repository

| Item | Found |
|---|---|
| Folder, branch | `S:\Projects\BopBop`, `phase-6-offline-launch` |
| Start | Commit `8ba8707bdac3ee1d1bb380bbe2bca0c29f875d0e`, clean, level with GitHub |
| Uncommitted user work | None |

## 3. What changed

| Change | Why |
|---|---|
| The approved email is shown in Settings under Support and in the privacy policy | It was a blank. The policy is still a draft with four other blanks. |
| `tools/verify_release.mjs` refuses a bundle signed by a second key | **It used to answer "All checks passed"** for a bundle signed by the expected key and another one |
| It no longer says "All checks passed" when no expected fingerprint was given | Any non-debug key passed with that message |
| It refuses an unsigned bundle with bytes added at the end, or without the app's code for a processor type | Both were accepted with `--allow-unsigned` |
| It says why it refuses a missing file, a non-ZIP file or an APK | It stopped with a program error instead |
| New `tools/verify_release.test.mjs`, 27 tests | The checker had no automated tests |
| Release documents | Approved values and Phase 10 state |

No package, application ID or version was changed. Online play was not activated and nothing was deployed.

### Fixed after the first Phase 10 commit

Reading the game code showed that **the right answer was always the top choice** in Slang Clash and in solo Judge-a-Lot and Wrongos, and that Slang Clash questions 4 and 5 never appeared. The first version of this report missed both. The owner asked for the fix on 2027-01-01.

- The app now mixes the choices and draws the questions in a random order for each game.
- Scoring, turns and rounds are unchanged. The online rules keep the written order, so their parity tests still apply.
- Judge-a-Lot, Wrongos and Roast-a-Thing still have only three prompts each: every game uses all three, in another order.

## 4. Automated tests

**Verified.** Run on the final code. Gradle and the emulators need [this Java setting](../../backend/firebase/README.md#if-java-reports-unable-to-establish-loopback-connection) on this computer.

| Command | Result |
|---|---|
| `flutter pub get` | Succeeded. 16 packages have newer versions that the constraints do not allow. |
| `flutter analyze --no-pub` | No issues |
| `flutter test --no-pub --reporter expanded` | 146 of 146 passed, 7 of them new in `test/game_shuffle_test.dart` |
| `npm test --prefix backend/firebase/functions` | 34 of 34 passed |
| `firebase emulators:exec --only "auth,firestore,functions" --project demo-bopbop --config backend/firebase/firebase.json "node --test backend/firebase/test/ backend/firebase/functions/test/"` | 89 of 89 passed (includes the 34 above). Local emulators only. |
| `flutter analyze --no-pub` and `flutter test --no-pub` in `online` | No issues; 6 of 6 passed |
| `node --test tools/verify_release.test.mjs` | 27 of 27 passed |
| The same 27 tests against the Phase 9 checker | 16 passed, 11 failed: the gaps in section 3 |
| `git diff --check` | Passed (only line-ending notices) |

Three existing test files now give the game screen a source that keeps the written order; what they check is unchanged. The backend emulator tests were run before the question fix, which changes no backend code. While writing the new tests, one failed because `keytool` reads an alias called `debug` as a switch; the test now uses another alias.

## 5. Production signing: **Blocked**

The owner has not created an upload key. None was created for production.

| Check | Result |
|---|---|
| `$HOME\bopbop-keys`, `android/key.properties`, `BOPBOP_*` variables | None present |
| `gradlew :app:signingReport` | Release variant: `Config: null`. **No fallback to the debug key.** |
| Git ignore rules for keys, key settings, bundles and APKs | All tried paths ignored |

**Verified** with short-lived test keys, deleted afterwards. `gradlew help` with each setup; no password appeared in the output:

| Setup | Refused with |
|---|---|
| Only the key file given | The upload key is incomplete |
| No such file | storeFile does not point to an existing file |
| Key inside the project | Keep the upload key outside the project folder |
| Wrong password | The key file cannot be opened |
| Wrong alias | The key file has no key with the name given in keyAlias |
| Certificate named like Android's debug key | The Android debug key must not sign a release |
| RSA 1024 bits | Google Play needs an RSA upload key of at least 2048 bits |
| Valid for 100 days | Google Play needs a key that is valid until after October 22, 2033 |

The project has no GitHub Actions workflows, so no secret can reach their logs. Creating and backing up the key: [signing guide](ANDROID_SIGNING.md).

## 6. App Bundle: **Blocked** for upload

| | Release bundle | Test version for phones |
|---|---|---|
| File in `build/` | `app/outputs/bundle/release/app-release.aab` | `qa/bopbop-qa-0.1.0+1.apk` |
| Size in bytes | 42,217,688 | 31,789,914 |
| Signed with | **Nothing**: Google Play refuses it | Android debug key: testing only |
| SHA-256 | `953e350dc4a206a29aa76c60b95aaa9ebb13f017d22568b3fba8e05ef810f312` | `eff1edeb54883571424b30b14c3d368450f6e72263099002fb2cb531a245fe62` |

Commands: `flutter build appbundle --release`, `node tools/qa_apk.mjs`.

- `node tools/verify_release.mjs --allow-unsigned`: contents pass, **NOT SIGNED**. Full output: [bundle check](ARTIFACT_VERIFICATION.md).
- `node tools/verify_release.mjs`: `FAIL  not signed`, exit code 1.

This is not a production bundle. Neither file is Google Play ready.

## 7. Real phone tests: **Blocked**

No phone was connected. See the [device report](PHASE_10_DEVICE_TEST_REPORT.md).

## 8. Google Play preparation

| Item | Status |
|---|---|
| Application identity | **Verified** |
| Name, short (71 of 80) and full (942 of 4,000) description | **Completed** draft, **awaiting owner** approval |
| Icon 512 × 512, feature graphic 1,024 × 500, six screenshots 1,080 × 1,920 | **Verified** sizes, **awaiting owner** approval. They were taken before choices were mixed; the screens look the same, only the order of choices can differ. |
| Release notes (253 of 500) | **Completed** |
| Tester invitation and feedback form | **Completed**, with the support email. Test link and date are filled in by the owner. |
| Public contact email | **Completed** in the documents |
| Privacy policy web address | **Blocked**: the policy has blanks and no approval to publish. No address was made up. |
| Play Console application | **Awaiting owner**. Nothing was created, uploaded or submitted. |

[Mandatory and conditional requirements](PLAY_CONSOLE_CHECKLIST.md#mandatory-or-conditional) are listed separately. Google's pages were last read on 2026-12-31 and were **not** read again in this phase.

## 9. Privacy and compliance: **not resolved**

No legal compliance is claimed.

| Topic | Finding | Status |
|---|---|---|
| Data collected or shared | None by the app: no internet permission, no ads or analytics code in the bundle | **Verified** |
| Settings stored on the phone | Introduction finished, and the color theme. Backups off. | **Verified** in code and tests |
| Data safety form | Suggested answer "No data collected or shared"; not needed while only in internal testing | **Awaiting owner** |
| Privacy policy | Email filled. Missing: effective date, developer name, email retention period, postal address; web page; legal review | **Awaiting owner** |
| Is typed text user-generated content? | Open. The app has a word filter and in-game report and remove, but no terms to accept. | **Awaiting owner**: Google support or lawyer |
| Moderation | If that policy applies, what exists may not be enough. No staffed moderation exists. | **Awaiting owner**, same question |
| Audience and age | Children are included, so the Families policy applies. Neutral age screen question open. Not tried with children. | **Awaiting owner** |
| Advertising declaration | "No": no advertising code | **Verified**; the owner declares it |
| Content rating | [Facts prepared](GOOGLE_PLAY_DATA_SAFETY_WORKSHEET.md#content-rating-facts); no rating predicted | **Awaiting owner** |
| Account deletion | The offline app has no accounts | **Not applicable** |
| Worldwide distribution | Approved. [US state app store age laws](GOOGLE_PLAY_DATA_SAFETY_WORKSHEET.md#policy-questions-still-open) and other children's privacy laws were not reviewed by a lawyer. | **Awaiting owner**, before production |

## 10. Readiness

| Stage | Ready? | Needs first |
|---|---|---|
| Internal testing | **No** | Items 1 to 8 of the [owner's list](PHASE_10_OWNER_ACTIONS.md) |
| Closed testing | **No** | Also items 9 to 15 |
| Production | **No** | Also items 16 to 20 |

## 11. Later maintenance

Gradle 8.14 is deprecated by the Kotlin plugin: Kotlin 2.5.0 will require 8.14.4 or later. Builds work now.
