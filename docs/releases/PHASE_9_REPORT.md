# Phase 9: internal testing and release preparation

**PHASE 9: PARTIAL** · 2026-12-31 · offline app only

**BopBop is not ready for Google Play internal testing yet.** Everything that can be done without the owner is done. Missing are an upload key and signed bundle, a test on a real phone, a Play Console account with a contact email, and the owner's approvals. All steps are in the [owner's list](PHASE_9_OWNER_ACTIONS.md).

| Completion condition | Met? |
|---|---|
| 1. Automated tests pass | Yes |
| 2. Release analysis passes | Yes |
| 3. Production signing configured | **No**: ready and rehearsed, but no key exists |
| 4. Signed bundle made and verified | **No**: only an unsigned one |
| 5. Real phone tests pass | **No**: no phone connected |
| 6. Privacy requirements resolved | **No**: blanks, web page, legal review and two policy questions open |
| 7. Internal testing requirements satisfied | **No**: see 3, 4 and the account |
| 8. Owner approvals documented | **No**: none given yet |

## 1. Work completed

- Checked the repository, all Phase 8 documents and every commit for secrets.
- Rehearsed signing with a throwaway key, and tried changed copies of the signed bundle.
- Found and fixed a gap in the bundle check.
- Read Google's current pages, corrected the plan, and separated [what Google always asks from what depends](PLAY_CONSOLE_CHECKLIST.md#mandatory-or-conditional).
- Played 8,700 simulated games with the app's own rules.
- Built and checked the release bundle and the phone test version again.

No app code, game rule, package, application ID or version was changed.

## 2. Repository

| Item | Found |
|---|---|
| Project folder | `S:\Projects\BopBop`. The folder named in the task, in `Documents\ChatGPT`, holds only an empty `build` folder. It was not changed. |
| At the start | Branch `phase-6-offline-launch` at `9dcb069`, clean. **All Phase 8 work was already committed**, and is on GitHub. |
| Secrets, keys, private settings, bundles or APKs | None in any commit, and none in the project folder outside ignored build output |

## 3. Problems found

| Problem | Effect | Now |
|---|---|---|
| The bundle check accepted a signed bundle from which a file was removed, or to which bytes were added at the end | "All checks passed" for a changed file | Fixed in `tools/verify_release.mjs`; [eight cases tried](ANDROID_SIGNING.md#changes-after-signing) |
| Phase 8 planned the contact email for after the internal test, and called the application ID permanent from the first upload | The owner would have been stopped, or fixed the ID unprepared, on the **Create app** page | Corrected in the checklist and owner's list |
| The store text promised Slang Clash for 2 to 8 players | Not true from the fourth player on | Draft corrected |

## 4. Tests

Run on the final code.

| Command | Result |
|---|---|
| `flutter analyze --no-pub` | No issues |
| `flutter test --no-pub --reporter expanded` | 139 of 139 passed. Run once whole at the start, and at the end in two parts, 107 and 32. |
| `npm test --prefix backend/firebase/functions` | 34 of 34 passed |
| `git diff --check` | Passed |
| Analysis and tests in `online` | No issues; 6 of 6 passed |

No test was changed or removed. The tests that need the Firebase emulators were **not run**: online play is not part of this release.

### Game check

| Game | Simulated with | Result |
|---|---|---|
| Judge-a-Lot, Wrongos, Roast-a-Thing | 2 to 8 players, random votes, reports and removals, 300 games each | Every game ended, points added up, everyone had three turns |
| Slang Clash | 1 to 8 players, 300 games each | Every game ended and points added up, but [turns are uneven](../games/SLANG_CLASH.md#known-limitation-turns-are-uneven) |

**No release-blocking defect was found.** The simulation used the rules, not the screens. The Slang Clash limitation is documented and unchanged. The text filter still [refuses some innocent sentences](../security/CHILD_SAFETY_AND_PRIVACY_ASSESSMENT.md#2-the-text-filter-is-not-enough).

## 5. Android release

| | Release bundle | Test version for phones |
|---|---|---|
| File in `build/` | `app/outputs/bundle/release/app-release.aab` | `qa/bopbop-qa-0.1.0+1.apk` |
| Size in bytes | 42,210,313 | 31,789,914 |
| Signed with | **Nothing**: not uploadable | Android debug key: testing only |
| SHA-256 | `9f2381482d1fcfcb9b54ef84ca3c3249ca0fdede06dca2a71df486f4cb510ad9` | `d0ca6150b1411be6a299b80373e101674dbb4e8efddc8575c97576367b2b2df3` |

| Checked in the built bundle | Result |
|---|---|
| Application ID, version | `com.salmanak20.bopbop`, 0.1.0 (1). Approval open. |
| Android versions | Minimum API 24 (Android 7), target API 36, which Google requires today |
| Permissions, network | None that Android or the user grants; no internet access |
| Debugging, plain HTTP, backup | Off |
| Advertising, analytics, online code | None in 397 files |
| Icon, themed icon, splash screen | Inside |
| Compared with the Phase 8 bundle | 395 of 397 files identical; two lists written by the Android tools differ |

Full output: [bundle check](ARTIFACT_VERIFICATION.md).

## 6. Real phone tests

**BLOCKED.** No phone was connected, so nothing was tested on one. See the [device report](PHASE_9_DEVICE_TEST_REPORT.md).

## 7. Signing

**BLOCKED: the owner has not supplied a key, and none was created for production.** The debug key is refused.

The rehearsal used the real script with a throwaway key, outside the project and deleted afterwards:

| Tried | Result |
|---|---|
| Wrong password | Refused before the build; the existing bundle was left alone |
| Good key | Built, signed and all checks passed; the certificate matched |
| Older bundle | Renamed, so it could not be mistaken for the new one |
| Password in the text files of the build output, or in leftover settings | None found |

A bundle signed with the throwaway key is not at the upload path. How a refused or failed build cleans up was tried in Phase 8, and that script has not changed.

## 8. Privacy and compliance

**Not resolved, and no legal compliance is claimed.** The facts are clear: the app stores two settings on the phone and sends nothing. Open are:

- five blanks in the policy, its web address, and a lawyer's review
- whether text typed on a shared phone counts as user-generated content
- whether an app without ads needs a neutral age screen
- children's privacy law and US state laws, per country

Because ages 9–12 are chosen, Google's Families policy applies. Account deletion does not: there are no accounts. No form was submitted and no agreement accepted.

## 9. Google Play readiness

| Prepared | Where |
|---|---|
| Name, descriptions, category | [Store listing draft](STORE_LISTING_DRAFT.md) |
| Icon, feature graphic, six screenshots; sizes checked again | [Store graphics](store-assets/README.md) |
| Internal testing steps, invitation, feedback form, release notes | [Play Console checklist](PLAY_CONSOLE_CHECKLIST.md#2-internal-testing) |
| Answers for Google's forms | [Worksheet](GOOGLE_PLAY_DATA_SAFETY_WORKSHEET.md) |

| Stage | Ready? | Needs first |
|---|---|---|
| Internal testing | **No** | Items 1 to 11 of the [owner's list](PHASE_9_OWNER_ACTIONS.md) |
| Closed testing | **No** | Also items 12 to 20 |
| Production | **No** | Also items 21 to 26 |

## 10. Files changed

| Files | Change |
|---|---|
| `tools/verify_release.mjs` | Two new checks for signed bundles |
| `docs/releases/PHASE_9_*.md` | Three new documents |
| Signing guide, console checklist, bundle check, store listing, phone procedure, Phase 8 owner list | Updated |
| `docs/games/SLANG_CLASH.md` | The limitation |
| `README.md`, `CHANGELOG.md`, `docs/README.md` | Updated |

## 11. Next

Do items 1 to 8 of the [owner's list](PHASE_9_OWNER_ACTIONS.md). Then a short Phase 10 can check the signed bundle, record the phone results and support the internal test. Nothing was pushed, uploaded or published in this phase.
