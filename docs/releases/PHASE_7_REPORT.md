# Phase 7: Google Play release preparation

**PHASE 7: PARTIAL** · 2026-12-31 · offline app only

Words used here: **Pass** (run, with the result shown), **Not tested**, **Blocked**, **Owner** and **Legal review** (someone else must decide). Emulator results never stand in for a phone.

## 1. Executive summary

The offline app builds as a release bundle, its contents pass every check, and all four games work on an Android 16 emulator. Signing is ready to use and was tested with throwaway keys. Phase 7 also found and fixed eight defects.

**It cannot be uploaded yet: the bundle is unsigned**, because no upload key exists and only the owner may create one. No phone was connected, so nothing was tested on real hardware.

| Area | State |
|---|---|
| Release build, contents, offline separation | Pass |
| Signing procedure | Pass with throwaway keys. **Blocked** for the real key. |
| Four games on an emulator | Pass |
| Physical phone | **Blocked, not tested** |
| Listing, graphics, policy, worksheet | Drafts ready. Owner and legal review open. |
| Play Console | Nothing entered, nothing uploaded |

## 2. Starting repository state

Branch `phase-6-offline-launch` at `7337241`, with no uncommitted changes. Main branch: `master`. The Phase 6 bundle still had the SHA-256 in its report.

Before any change: analysis without issues, 115 of 115 offline tests and 34 of 34 backend tests. Nothing was committed, pushed, reset or stashed in this phase.

## 3. Phase 6 carry-over issues

| Left open by Phase 6 | Now |
|---|---|
| No production key | Still open: [decision A1](PHASE_7_OWNER_DECISIONS.md#a-required-before-internal-testing) |
| No phone tested | Still open |
| TalkBack only partly tested | A complete game, by gestures only; see [section 13](#13-accessibility-results) |
| No speed measurements | Measured on an emulator; see [section 20](#20-performance-findings) |
| Unclear game rules | Unchanged; listed as [decisions D1 to D7](PHASE_7_OWNER_DECISIONS.md#d-optional-future-improvements) |
| Does typed text count as user-generated content? | Still open. Google's page gives no exception for text that stays on the device. |
| Three older files differ from the formatter | Still so. They were left alone. |

## 4. Owner decisions

All decisions are open and listed in [Owner decisions](PHASE_7_OWNER_DECISIONS.md): six before internal testing, eight before closed testing, six before production, seven optional. None was made on the owner's behalf.

## 5. Signing implementation

- `tools/signing/build_release.ps1` asks for the password without showing it, builds the bundle, forgets the password and checks the result. The password is never written to a file.
- Gradle opens the key before building and refuses unsafe or wrong ones, with a clear message.
- Without a key, the build stays unsigned. It never falls back to the debug key.
- `.gitignore` covers more key and password files.

The steps for the owner are in the [signing guide](ANDROID_SIGNING.md).

## 6. Signing verification

Throwaway keys only, kept outside the project and deleted afterwards. **No production key was created.**

| Settings given | Result |
|---|---|
| None | Builds unsigned |
| Good RSA key | Accepted |
| Incomplete settings, missing file, wrong password, not a key file, wrong key name | Refused |
| Android's debug key, even renamed | Refused |
| Not RSA, or expires before Google's limit of October 22, 2033 | Refused |
| Key stored inside the project | Refused |

The full script was run once with the good key. The bundle was signed with it and passed every check, the password was not in the log, and no variable was left behind. That test bundle was then replaced by the unsigned one below. The app changed slightly after this test; the signing code did not.

## 7. Android configuration

| Setting | Value |
|---|---|
| Application ID | `com.salmanak20.bopbop` (permanent after the first upload) |
| Version | 0.1.0 (1) |
| Android versions | Minimum API 24, target API 36 |
| Permissions in release | None that Android or the user grants. One private entry comes from an Android library. |
| Debugging, plain HTTP, backup | Off |
| Open to other apps | The start screen, and one Android library component that only system tools can call |
| Code shrinking | On |
| 16 KB memory pages | Supported by the 64-bit libraries. **Not run** on a 16 KB system. |

Google has required target API 36 since August 31, 2026.

## 8. Artifact verification

`tools/verify_release.mjs` reads the finished bundle. The full output is in the [bundle check](ARTIFACT_VERIFICATION.md): every content check passed, with the note "not signed: Google Play will refuse this file". A second tool, `jarsigner -verify`, also found no signature.

| | Release bundle | Debug app |
|---|---|---|
| File | `build/app/outputs/bundle/release/app-release.aab` | `build/app/outputs/flutter-apk/app-debug.apk` |
| Size | 42,208,384 bytes | 161,814,307 bytes |
| Built | 2026-12-31 20:23:51 | 2026-12-31 20:18:26 |
| Signed with | **Nothing** | Android debug key |
| Use | Not uploadable | Testing on a phone |

The debug app has the internet permission because Flutter's tools need it. The release does not.

## 9. SHA-256 checksums

| File | SHA-256 |
|---|---|
| `app-release.aab` (unsigned) | `74bfbd5add57237286dbb4962531594df4632da1dd42ceacb926ddb21d1f00da` |
| `app-debug.apk` | `6df342a4c0602c9dc5da883be34716b6b0a5571dbb1730cb9e277f4000f940ba` |

A signed bundle will have a different checksum. Run the script again and keep its output.

## 10. Physical-device testing

**Blocked, not tested.** `adb devices -l` listed no phone. All 24 tests in the [phone procedure](DEVICE_TEST_PROCEDURE.md) are open.

## 11. Emulator testing

Android 16 (API 36), 1080 × 1920, 64-bit, airplane mode on, release code signed with a throwaway key.

**On the final code**

| Test | Result |
|---|---|
| First start, introduction, Home | Pass |
| Four games, solo and with two players | Pass; see [section 12](#12-four-game-regression-results) |
| Physical keyboard: Tab and Enter open a page, no green frame | Pass. The highlight on the focused button is faint. |
| Crashes of BopBop | None recorded |

**On a build from earlier the same evening.** Three small changes followed: the green frame, the progress bar for screen readers, and one privacy policy sentence. These tests were not repeated.

| Test | Result |
|---|---|
| Background and return, low-memory signal, real rotation: typed text is kept | Pass |
| Android ends the app in the background, then it is opened again | Pass: Home opens cleanly; the game is lost, as documented |
| Camera cutout at the side; three-button navigation | Pass |
| 200% text, larger display and dark theme together, on Home and a game introduction | Pass |
| Ten solo replays in a row | Pass |
| Network, autofill and stored files | Pass; see [section 14](#14-privacy-review) |

Android's own "System UI isn't responding" message appeared after the emulator started, while the computer was short of memory. It was not about BopBop.

**Defects found and fixed in this phase**

| Defect | Effect |
|---|---|
| Solo Slang Clash offered to remove the only player | Confusing |
| A mistake in the names was shown out of view in a long list | "Start game" seemed to do nothing |
| The first turn and a replay began scrolled down | Prompt out of view |
| Settings and the policy ended under the three-button bar | Last lines covered |
| Pages ran under a side camera cutout | Text covered |
| Autofill could read names and answers | Privacy |
| A screen reader read the progress bar as "33" | Meaningless number |
| Green frame around the app with a physical keyboard | Ugly, distracting |

All but the green frame have an automated test.

## 12. Four-game regression results

A script played three rounds of each game on the final code, on the emulator, and compared every score with the rules. 76 of 76 checks passed.

| Game | Solo | Two players | Replay |
|---|---|---|---|
| Judge-a-Lot | Pass | Pass | Pass |
| Wrongos | Pass | Pass | Pass |
| Slang Clash | Pass | Pass | Pass |
| Roast-a-Thing | Pass | Pass | Pass |

Also checked: ties, no vote for your own answer, empty answers refused, and return to Home. Eight players, long answers and emoji are covered by automated tests only. Game rules were not changed.

## 13. Accessibility results

| Check | Result |
|---|---|
| Contrast, touch size and labels at every game stage, light and dark, normal and 200% text (automated) | Pass |
| 200% text and dark theme on the emulator | Pass |
| TalkBack, solo Slang Clash from Home to the last round, with swipes and double taps only | Pass: prompts, choices, results and a missing-name error were spoken |
| TalkBack, a complete solo game of Roast-a-Thing on the final code, moving and pressing by gestures only | Pass: turns, characters left, scores and the winner were spoken. Answers were typed by script, not on the TalkBack keyboard. |
| TalkBack on a phone; typing on the keyboard with TalkBack; Judge-a-Lot by gestures only | **Not tested** |

## 14. Privacy review

- **Stored:** whether the introduction was finished, and the chosen theme. The app's files were read after play; no name or answer was in them.
- **Sent by BopBop:** nothing. Android gave the release app no internet access and counted no traffic for it.
- **Autofill:** Google's autofill service could read name and answer fields. **Fixed:** both are now left out.
- **Copy and Share:** Android's menu for selected text can pass text to another app, if the player chooses to. The policy draft and the app now say so.
- **Policy:** the [draft](PRIVACY_POLICY_DRAFT.md) marks every blank and every sentence that needs a lawyer. The app still shows a draft notice.
- **Data safety:** the [worksheet](GOOGLE_PLAY_DATA_SAFETY_WORKSHEET.md) holds suggested answers with evidence. The owner makes the declaration.

## 15. Child-safety review

- No ads, tracking, accounts, purchases, chat or contact between devices.
- The word filter is basic and is not moderation. Nicknames do not go through it.
- **Owner:** ages 9–12 are among the chosen groups, so Google's Families policy applies.
- **Legal review:** children's privacy law, user-generated content, and US state laws on age and app stores. See the [open policy questions](GOOGLE_PLAY_DATA_SAFETY_WORKSHEET.md#policy-questions-still-open).
- **Not tested** with children aged 9–12.

This is an engineering review, not a statement of compliance. See the [assessment](../security/CHILD_SAFETY_AND_PRIVACY_ASSESSMENT.md).

## 16. Store listing status

The [draft](STORE_LISTING_DRAFT.md) is complete and within Google's length limits, except for the developer name, contact email and policy address, which only the owner can give. **Owner approval open. Not published.**

## 17. Store asset status

Ready, not uploaded, **owner approval open**. Every file is documented in [store graphics](store-assets/README.md).

| Asset | State |
|---|---|
| Icon, 512 × 512 | Ready |
| Feature graphic, 1,024 × 500 | Ready |
| Six phone screenshots, 1,080 × 1,920 | Retaken from the final code |
| Alternative text | Written, within 140 characters |
| Tablet screenshots, video | Not made; optional |
| Trademark search | Not done: legal review |

## 18. Play Console preparation

The [checklist](PLAY_CONSOLE_CHECKLIST.md) covers the account, internal, closed and production steps, and release notes. Nobody signed in to Play Console, and nothing was uploaded or declared.

If the account is personal and was created after November 13, 2023, Google asks for a closed test with at least 12 testers for 14 days in a row before production. New personal accounts must also show that they have a real phone.

## 19. Security audit

| Check | Result |
|---|---|
| Keys, certificates, passwords and Firebase files, in the project and its whole Git history | None found. Only made-up test values. |
| Network, web address or logging code in the offline app | None |
| Online, ads, analytics or tracking code in the bundle | None in 397 files |
| Import path from the offline app to online code | None (automated test) |
| Libraries besides Flutter | `shared_preferences` only |
| Password in the build log | None |

Nothing was deployed, and online play stays off.

## 20. Performance findings

Release code on an emulator with little free memory. **These numbers say little about a real phone.**

| Measured | Result |
|---|---|
| Cold start, settled emulator | 2.3 to 4.9 seconds |
| Cold start, just after the emulator itself started | 5.4 to 26.5 seconds |
| Memory over ten replays | 89 MB, then 100 MB. The app's own native memory stayed at 28 MB. |
| Crashes or freezes of BopBop | None recorded |

No leak was seen, but ten replays are a short test. Start time must be measured on a phone.

Drive S: fell below 1 GB free after the builds. Gradle's build caches (`build/app/intermediates` and the online app's) were cleared; the finished files were kept. The next build is slower for that reason: a full one took almost seven minutes here. Keep at least 3 GB free.

## 21. Exact commands executed

Run from the project folder unless noted.

| Command | Result |
|---|---|
| `flutter analyze --no-pub` | No issues |
| `flutter test --no-pub --reporter expanded` | 122 of 122 passed |
| `flutter analyze --no-pub`, in `online` | No issues |
| `flutter test --no-pub`, in `online` | 6 of 6 passed |
| `npm test --prefix backend/firebase/functions` | 34 of 34 passed |
| `flutter build apk --debug --no-pub` | Built |
| `flutter build appbundle --release --no-pub` | Built, unsigned |
| `node tools/verify_release.mjs --allow-unsigned --report docs/releases/ARTIFACT_VERIFICATION.md` | Contents pass; not signed |
| `powershell -File tools/signing/build_release.ps1`, throwaway key | Built, signed, all checks passed |
| `./gradlew -q :app:help`, in `android`, with each set of key settings | As in [section 6](#6-signing-verification) |
| `flutter build apk --release --no-pub --target-platform android-x64`, throwaway key | Built, for the emulator only |
| `dart format --output=none lib test` | Three older files would change |
| `git diff --check` | Passed |
| `adb devices -l` | No phone |

Android builds here also need the [Java option](../../backend/firebase/README.md#if-java-reports-unable-to-establish-loopback-connection), because the Windows user name contains a space. The signing script sets it by itself.

The seven new regression tests are in `test/phase7_regression_test.dart`.

## 22. Remaining blockers

| Blocks | Item | Who |
|---|---|---|
| Internal testing | Upload key, signed bundle | Owner |
| Internal testing | Developer account, testers, final yes to the application ID and version | Owner |
| Closed testing | Developer name, contact email, public privacy policy page | Owner |
| Closed testing | Listing, graphics and Google's declarations | Owner |
| Closed testing | Phone tests | Owner, with a phone |
| Production | Privacy and children's law, trademark search | Legal review |
| Production | Test with children aged 9–12; 12-tester rule if it applies | Owner |

Known limits: English only, little content per game, unfinished games are not saved, and Android 7 to 15, tablets and foldables were not run.

## 23. Final release recommendation

**Do not upload yet.** The app is ready for a first internal test as soon as it is signed.

| Stage | Ready? | Needs first |
|---|---|---|
| Internal testing | **No** | Upload key, signed bundle, Play Console account |
| Closed testing | **No** | The above, plus phone tests, policy page and declarations |
| Production | **No** | The above, plus legal review and any required closed test |

**Next step:** the owner creates and backs up the upload key with the [signing guide](ANDROID_SIGNING.md), then runs the script.
