# Phase 8: Google Play internal testing

**PHASE 8: PARTIAL** · 2026-12-31 · offline app only

**BopBop is not ready for Google Play internal testing yet.** The app, its checks and the instructions are ready. Three things only the owner can do are missing: the upload key with a signed bundle, a test on a real phone, and the Play Console account with its approvals.

| Area | Status |
|---|---|
| Audit, automated tests, analysis | COMPLETE |
| Signing procedure, tried with throwaway keys | COMPLETE |
| Upload key and signed release bundle | **BLOCKED**: owner |
| Test version for phones, debug app, unsigned bundle | COMPLETE |
| Real phone tests | **BLOCKED**: no phone connected |
| Emulator tests | COMPLETE for the list in the [device report](PHASE_8_DEVICE_TEST_REPORT.md) |
| Security review | COMPLETE |
| Privacy review | PARTIAL: legal review and five blanks open |
| Play Console documents | COMPLETE as drafts; nothing entered or uploaded |
| Owner approvals | **BLOCKED**: none given yet |

## 1. What was done

- Checked the repository and Phase 7's claims; see the [audit](PHASE_8_INITIAL_AUDIT.md).
- Found and fixed four defects, three of them in the release tools.
- Made the signing script check the key first, and compare it with the finished bundle.
- Added `tools/qa_apk.mjs`, which makes the release version for testing on a phone.
- Added tests for split screens, foldables, tablets and double taps.
- Rewrote the [phone procedure](DEVICE_TEST_PROCEDURE.md), with steps to connect a phone and an update test.
- Read Google's pages again, and extended the [console checklist](PLAY_CONSOLE_CHECKLIST.md) with the internal test steps, an invitation, a feedback form and coming rule changes.
- Listed the [owner's next steps](PHASE_8_OWNER_ACTIONS.md) in order.

Game rules, design, application ID and version were not changed. No package was added.

## 2. Files changed

| Files | Change |
|---|---|
| `lib/features/games/content_safety.dart`, `backend/firebase/functions/src/content_safety.js` | Text filter fix, the same in both |
| `test/game_session_test.dart`, `test/backend_parity_test.dart`, `backend/firebase/functions/test/fixtures/engine_parity.json` | Tests for it |
| `test/phase8_regression_test.dart` | New: page sizes and double taps |
| `tools/signing/build_release.ps1`, `tools/verify_release.mjs` | Signing and bundle check fixes |
| `tools/qa_apk.mjs` | New |
| `.gitignore` | More secrets, copied builds and crash dumps |
| `README.md`, `CHANGELOG.md`, `docs/README.md` | Updated |
| `docs/releases/`: signing guide, phone procedure, console checklist, data safety worksheet, bundle check | Updated |
| `docs/releases/PHASE_8_*.md` | Four new documents |
| `docs/security/CHILD_SAFETY_AND_PRIVACY_ASSESSMENT.md` | One paragraph about the filter corrected |

## 3. Defects found and fixed

| Defect | Effect | Check |
|---|---|---|
| The text filter refused "therapist", "a bit chilly" and "this rap is terrible" as abuse. Phase 5 had reported "therapist" as fixed, but a recorded test expected the refusal. | Ordinary jokes refused, for no visible reason | New test, and tried on the emulator |
| After a failed build, the bundle of an earlier run stayed at the upload path | The wrong file could be uploaded | Script run with a refused key: no bundle left there |
| The bundle check accepted a signed bundle to which a file had been added | "All checks passed" for a changed file | Tried with such a bundle: refused |
| `.gitignore` missed Firebase settings, copied bundles and Java crash dumps | Secrets could be committed | Each name tried |

**Known and left alone:** the filter still refuses some innocent text as a threat, such as "what a skill you have" and "an upbeat hermit crab". Loosening the threat rule would let real threats through, so it needs a decision. It is described in the [safety assessment](../security/CHILD_SAFETY_AND_PRIVACY_ASSESSMENT.md#2-the-text-filter-is-not-enough).

## 4. Automated tests

Run on the final code.

| Command | Result |
|---|---|
| `flutter analyze --no-pub` | No issues |
| `flutter test --no-pub --reporter expanded` | 139 of 139 passed: the 122 from Phase 7 and 17 new. The last run was split into two halves, 75 and 64. |
| The same two commands in `online` | No issues; 6 of 6 passed |
| `npm test --prefix backend/firebase/functions` | 34 of 34 passed |
| `dart format --output=none lib test` | Three older files would change, as before Phase 6. They were left alone. |
| `git diff --check` | Passed |

No test was removed or weakened. One recorded result was corrected: the filter now accepts "this picture of my therapist". The recorded games are unchanged.

The tests that need the Firebase emulators, and the online app on Android, were **not run**: online play is not part of this release.

## 5. Real phone tests

**BLOCKED, not tested.** `adb devices -l` listed no phone. Every test in the [phone procedure](DEVICE_TEST_PROCEDURE.md) is open.

On an **emulator** (Android 16, release code), 36 of 36 scripted checks passed: first installation, update, restart, all four games alone and with two players, replay, rotation, resizing, low memory and stored files. TalkBack was not repeated. See the [device report](PHASE_8_DEVICE_TEST_REPORT.md).

## 6. Android builds

| | Release bundle | Test version for phones | Debug app |
|---|---|---|---|
| File in `build/` | `app/outputs/bundle/release/app-release.aab` | `qa/bopbop-qa-0.1.0+1.apk` | `app/outputs/flutter-apk/app-debug.apk` |
| Size in bytes | 42,210,316 | 31,789,914 | 147,180,458 |
| Signed with | **Nothing** | Android debug key | Android debug key |
| Use | Not uploadable | Testing on a phone | Development |

| File | SHA-256 |
|---|---|
| `app-release.aab` | `e6d07dca9ac97843a850e96b25155594382a67225c7b25823b2007c865c10b02` |
| `bopbop-qa-0.1.0+1.apk` | `d0ca6150b1411be6a299b80373e101674dbb4e8efddc8575c97576367b2b2df3` |
| `app-debug.apk` | `cd5e2b37ceafd073cfad4becfb916ebd64b0a7add400674f3a9f97e9b9a18f82` |

The [bundle check](ARTIFACT_VERIFICATION.md) passes every content check and notes "not signed". A signed bundle will have another checksum.

| Setting | Found in the built files |
|---|---|
| Application ID, version | `com.salmanak20.bopbop`, 0.1.0 (1). Owner approval open. |
| Android versions | Minimum API 24, target API 36, which Google requires today |
| Permissions | None that Android or the user grants. One private entry comes from an Android library. |
| Debugging, plain HTTP, backup | Off. No network security file is needed: the app has no network access. |
| Open to other apps | The start screen, and one Android library component that only system tools can call |
| Icon, themed icon, splash screen | Inside |
| Repeatable build | A second build of the same source gave identical program code and pictures; three lists written by the Android tools differ |

## 7. Signing

**No production key exists, and none was created.** The procedure was tried with throwaway keys, kept outside the project and deleted afterwards.

| Given to the script or to Gradle | Result |
|---|---|
| No file, wrong password, empty password, wrong key name, not a key file | Refused before the build; an existing bundle is left alone |
| Key inside the project | Refused by both |
| Debug key, RSA 1024, not RSA, expires in a year | Refused by Gradle, each with its own message |
| A key that Gradle refuses, through the whole script | Refused; no bundle at the upload path |
| Good key | Built and signed; the certificate matches; all checks passed |

The password was in no log and no build output that was searched, and no signing variable was left behind.

## 8. Security review

| Check | Result |
|---|---|
| Keys, passwords and tokens in every commit, in the files and in this phase's changes | None. Only made-up test values. |
| Private Firebase settings | None. The online test app uses made-up emulator values. |
| Network, web address or logging code in the offline app | None |
| Online, advertising, analytics or tracking code in the bundle | None in 397 files |
| Packages besides Flutter | `shared_preferences` only |

## 9. Privacy review

The [policy draft](PRIVACY_POLICY_DRAFT.md) and the text in the app describe what the app does, and a test keeps them equal.

- **On the device:** two settings are saved. Names, answers and scores stay in memory.
- **Sent by BopBop:** nothing. The release version cannot use the internet.
- **Online play** is separate, switched off and not in the bundle. It would send a guest ID, names and answers to a server, and has no policy yet.

**Still open:** five blanks, a public web page, and a lawyer's review. New question: Google's Families policy speaks of a neutral age screen for mixed audiences. Google explains it as a way to keep unsuitable ads from children, and BopBop has no ads, but the wording is not clear. **This is not legal advice.**

## 10. App quality

| Looked at | Finding |
|---|---|
| Size | Flutter's own library is the largest part: 11.3 MB of 17 MB per phone type. Pictures and fonts are 0.2 MB, Android code 1.0 MB. Nothing worth cutting. |
| Rebuilding | Screens redraw only after a tap, a turn or typing. No timers or background work. |
| Unexpected errors | Damaged or missing settings fall back to defaults. No error was recorded in the tests. |
| Start time and memory | Measured on an emulator only; see the [device report](PHASE_8_DEVICE_TEST_REPORT.md#speed-and-memory) |

Nothing was optimized: no measurement called for it.

## 11. Google Play readiness

| Stage | Ready? | Needs first |
|---|---|---|
| Internal testing | **No** | Upload key, signed bundle, account, approvals A2 to A6, a phone test |
| Closed testing | **No** | The above, plus developer name, email, published policy, listing and Google's forms |
| Production | **No** | The above, plus legal review, trademark search, and 12 testers for 14 days if that rule applies |

Google changes its rules for foldables and tablets in April 2027; see [coming changes](PLAY_CONSOLE_CHECKLIST.md#coming-changes-at-google).

## 12. Remaining blockers and owner decisions

All are in the [owner's list](PHASE_8_OWNER_ACTIONS.md). No critical defect is known in the app. The most visible open product question is Slang Clash with four or more players, where only three get a turn.

| Acceptance condition | Met? |
|---|---|
| Tests, analysis and content check pass | Yes |
| Signing setup validated | Yes, with throwaway keys |
| Production key, signed and verified bundle | **No** |
| Real phone test | **No** |
| Security and privacy reviews written | Yes; legal review open |
| Internal testing documents prepared | Yes |
| Owner approvals documented | **No**: none given |

## 13. Next steps

1. Review and commit this phase's changes.
2. Approve the application ID and version.
3. Create and back up the upload key, and run the script: [signing guide](ANDROID_SIGNING.md).
4. Connect a phone: [phone procedure](DEVICE_TEST_PROCEDURE.md).
5. Set up Play Console and start the internal test: [checklist](PLAY_CONSOLE_CHECKLIST.md#2-internal-testing).

Nothing was committed, pushed, uploaded or published in this phase.
