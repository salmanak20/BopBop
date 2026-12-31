# Phase 6: Offline Google Play launch readiness

**PHASE 6: PARTIAL** · 2026-12-31 · offline app only

Words used here: **Completed** (built), **Tested** (run, with the result shown), **Partially tested**, **Not tested**, **Blocked**, **Requires owner approval**, **Requires legal review**.

## 1. Executive summary

The offline app now has its own artwork and four games that work from start to finish on an Android 16 emulator. Its release bundle holds no online code and has no internet permission. Testing found and fixed several real defects.

It is not ready to upload. There is no production signing key, no test on a real phone, and the owner and legal items in [section 17](#17-remaining-owner-decisions) are open.

| Area | State |
|---|---|
| Offline isolation, artwork, release configuration | Completed, tested |
| Four games, solo and pass-and-play | Completed, tested on an emulator |
| Accessibility | Completed, partially tested |
| Listing and privacy documents | Drafts completed; require owner approval and legal review |
| Production signing, physical phone, Play Console | **Blocked** |

## 2. Starting repository state

Branch `master` at `87778e7`, level with `origin/master`. 117 changed or untracked files were already there, 44 of them tracked: the uncommitted Phase 4 and 5 work. A copy of that state was kept for comparison. Nothing was reset, stashed, reverted, committed or pushed.

Before any change: 94 of 94 Flutter tests and 34 of 34 backend rule tests passed, and analysis had no issues. The existing release bundle was older than the source and signed with Android's debug key.

## 3. Files changed

All changes add to the existing uncommitted work.

| Group | Files |
|---|---|
| App start and separation | `lib/main.dart`, `lib/app/bop_bop_app.dart`, `lib/app/online_entry.dart` (new), `online/lib/main.dart` |
| Games | `game_play_screen.dart`, `game_session.dart`, `game_catalog_screen.dart`; new `game_art.dart`, `game_text_field.dart`, `game_turn.dart`, all in `lib/features/games/` |
| Other screens | Home, onboarding, splash, profile, settings, privacy |
| Shared look | `lib/theme/`, `main_navigation_bar.dart`, `bop_mascot.dart` (new) |
| Artwork | `assets/`, Android launcher and splash resources, `tools/branding/generate.py` (new) |
| Android | `android/app/build.gradle.kts`, `android/gradle.properties`, debug manifest, `.gitignore` |
| Tools | `tools/verify_release.mjs` (new), `tools/online_android.mjs` |
| Tests | New `game_qa_test.dart` and `startup_test.dart`; `offline_app_test.dart` rewritten to check more; small updates to `game_play_test.dart`, `privacy_policy_test.dart` and `online/online_screens_test.dart` for the new labels and constructor |
| Documents | `docs/releases/` (new), indexes, changelog, brand and navigation notes, and a pointer at the top of the Phase 5 checklist |

`pubspec.lock` is unchanged: no package was added.

## 4. Architecture changes

- The offline app used to import the online screens and rely on the compiler to drop them. Now nothing reachable from `lib/main.dart` imports online or backend code. The online test app passes its screen in from outside.
- The online test app has its own ID, `com.salmanak20.bopbop.online`, and the name "BopBop Online Test", so it cannot replace the Play app on a phone. Its build script also removes the signing variables.
- Game rules are unchanged. The session only reports every winner of a tied round, instead of the first.

## 5. Branding changes

Completed and tested on an emulator, except where noted.

- An original mascot, and one character for each game. One script draws all of it.
- Adaptive launcher icon, older-style icons in five sizes, and a one-color themed version. The default Flutter icon is gone.
- A splash screen in light and dark that hands over to the app. A blink during that handover was found on video and fixed.
- One style for buttons, dialogs and cards, and a maximum page width for tablets.

**Not tested:** the themed icon in a launcher, and other makers' icon shapes. **Requires legal review:** trademark clearance of the name and mascot. The mascot is a yellow smiling face, a common motif, so check how distinctive it is.

## 6. Game QA results

Each game was played for three rounds, solo and with two players, on the release build with airplane mode on. Scores were compared with what the rules predict.

| Game | Solo | Pass-and-play | Replay |
|---|---|---|---|
| Judge-a-Lot | Pass, 2 points (one wrong answer on purpose) | Pass, 3–0 through the judge's tie-breaks | Pass |
| Wrongos | Pass, 2 points (same) | Pass, 3–3 tie | Pass |
| Slang Clash | Pass, 2 points (same) | Pass, 1–1 tie | Pass |
| Roast-a-Thing | Pass, 3 points | Pass, 3–3 tie | Pass |

Also passed on the emulator: rotation and background/resume keep typed text; Back asks before leaving; a restart opens Home. Empty, over-long, duplicate, emoji and eight-player input is covered by widget tests.

**Defects found and fixed.** Thirteen of the 17 checks written for this phase failed before the fixes.

| Defect | Effect |
|---|---|
| Judge-a-Lot's instructions described other rules | Players were misled |
| A tied round named one winner | Others scored without being named |
| A quick double tap also voted for the next player | Wrong votes |
| Back dropped a game without asking | Lost games |
| The field accepted emoji text that was then refused as too long | Confusing error |
| The judge still saw the text of a reported entry | A report did not hide it |
| A new turn began scrolled down | Prompt out of view |
| Report reasons showed names from the code, with no Cancel | Unclear, no way back |
| The report dialog overflowed at large text | Reasons out of reach |
| Switching tabs piled up screens | Back needed many presses |

**Unclear rules, left as they are** (requires owner approval to change):

- Slang Clash always has three rounds, so with four or more players only the first three get a turn.
- Each game has three rounds of fixed content (Slang Clash has five expressions), so replays repeat.
- Solo always ends with "Solo wins!", even with a low score.
- Votes cast before a report still count, unless the entry is removed.
- Nicknames do not go through the word filter.

## 7. Accessibility results

| Check | Result |
|---|---|
| Contrast, touch size and labels at every game stage, light and dark, normal and 200% text (automated) | Tested, pass. Dialog buttons were 4.04:1 and now pass. |
| 200% text with the dark theme on the emulator | Tested, pass |
| TalkBack on the emulator, in Wrongos | **Partially tested**, pass |
| A complete game using only TalkBack; the other three games; a real phone | **Not tested** |

**What TalkBack did**, taken from its own speech log:

- A touch on an answer said "Raft, Button, Double-tap to activate". A swipe moved to "Report entry". A double tap cast the vote.
- It announced the next player ("Sam, pick your favorite"), a new round ("Alex · Your turn"), an error ("Please enter a short response.") and a result ("Alex and Sam tie this round!").
- The answer field was read with its name and hint.

Touches sent with `adb input` skip TalkBack. Only touches sent through the emulator's own touchscreen count as gesture tests.

## 8. Child-safety findings

- The owner has chosen the 9–12, 13–15, 16–17 and 18+ age groups, so Google's [Families policy](https://support.google.com/googleplay/android-developer/answer/9893335) applies.
- The app has no ads, tracking, accounts, purchases, links to social media, or contact between devices.
- Typed text goes through a small English word filter. That is not moderation. Players in the same room can still type something unkind; reporting hides it on that device.
- The introduction claimed "safety built in". That was removed, because the app cannot promise it.
- **Not tested:** the app with children aged 9–12. Google expects an app to be designed for every age group it declares.
- **Requires review:** whether text typed and shown on one device counts as user-generated content. The pages read do not say.

This is an engineering review, not a statement of compliance. See the [full assessment](../security/CHILD_SAFETY_AND_PRIVACY_ASSESSMENT.md).

## 9. Privacy findings

- **Stored:** whether the introduction was finished, and the chosen theme. Checked in the app's files after play.
- **Never written to storage by the app:** nicknames, answers, votes, scores and reports.
- **Sent:** nothing. Android gave the running release app no network access.
- **Backups:** off, to the cloud and to a new phone.
- **Keyboard:** the app asks it not to learn from typed text. The keyboard may ignore that.
- **Requires owner approval and legal review:** the policy text, contact details and public web page. The app shows the policy as a draft. See the [requirements](PRIVACY_POLICY_REQUIREMENTS.md).

## 10. Android configuration

| Setting | Value |
|---|---|
| Application ID | `com.salmanak20.bopbop` (permanent after the first upload) |
| Version | 0.1.0 (1) |
| Android versions | Minimum API 24 (Android 7), target API 36 (Android 16) |
| Permissions in release | None that Android or the user grants. One entry, private to the app, is added by an Android library. |
| Plain HTTP, debugging, backup | Off |
| 16 KB memory pages | Supported |

Google has required [target API 36](https://support.google.com/googleplay/android-developer/answer/11926878) since August 31, 2026. It blocks updates without [16 KB page support](https://developer.android.com/guide/practices/page-sizes) from February 1, 2027.

Gradle now uses at most 2 GB of memory instead of 8 GB.

## 11. Signing status

**Blocked: no production key exists.** Only the owner may create it; see [Signing](ANDROID_SIGNING.md).

Release builds no longer fall back to the debug key. Without a key, the bundle is unsigned.

| Test | Result |
|---|---|
| Incomplete key settings | Build stops and names what is missing |
| Key file not found | Build stops |
| Android's debug key | Build stops |
| Throwaway key, valid for one day, kept outside the project | Bundle signed and verified. The password was not in the log. The key was deleted and the bundle rebuilt unsigned. |

## 12. Debug APK build results

| | |
|---|---|
| File | `build/app/outputs/flutter-apk/app-debug.apk` |
| Size | 147,178,578 bytes |
| Built | 2026-12-31 17:40, in 21 seconds |
| Signed with | Android debug key. For testing only. |
| Note | Has the internet permission, which Flutter's tools need. The release does not. |

## 13. Release AAB build results

| | |
|---|---|
| File | `build/app/outputs/bundle/release/app-release.aab` |
| Size | 42,213,322 bytes |
| Built | 2026-12-31 17:40, in 84 seconds |
| SHA-256 | `19abc6f61d58d461570d8e990f86f9b616d2bbbcf2c0b8b73385328a65e92281` |
| Signed with | **Nothing. Not production-signed. Google Play will refuse it.** |

## 14. Offline isolation verification

`tools/verify_release.mjs` reads the finished bundle, not the source. Every content check passed.

| Check | Result |
|---|---|
| Firebase, ads, analytics or tracking code in the bundle | None in 397 files |
| Online screens in the compiled app, for all three processor types | None |
| Internet permission in release | None |
| Network access of the running release app | None: Android did not put it in the internet group |
| Import path from the offline app to online code | None (automated test) |
| Libraries besides Flutter | `shared_preferences` only |
| Online test app still builds separately | Yes, with its own ID and name |

Nothing was deployed, and no Firebase project was created or changed.

## 15. Physical-device testing

**Not tested. Blocked:** `adb devices -l` listed no phone.

An emulator was used instead: Android 16 (API 36), 1080 × 1920, with the release code signed by the debug key outside the project. No crash was recorded. An emulator says little about real speed, touch, sound, makers' changes to Android, or older versions.

Use the [phone test procedure](DEVICE_TEST_PROCEDURE.md) with at least two phones.

## 16. Google Play checklist

| Item | State |
|---|---|
| Target API, 16 KB pages, 64-bit code | Completed, tested |
| Icon, feature graphic, five phone screenshots | Completed; require owner approval |
| Name, descriptions, category | Drafted; require owner approval |
| Data safety, target audience, content rating and ads answers | Suggested; the owner makes them |
| Public privacy policy page | Blocked on owner and legal review |
| Signed bundle | Blocked on the upload key |
| Play Console app and testing track | Blocked on access |
| Closed test with 12 testers for 14 days | Applies to [personal accounts created after November 13, 2023](https://support.google.com/googleplay/android-developer/answer/14151465) |

Details are in the [listing draft](STORE_LISTING_DRAFT.md). Policy pages were read on 2026-12-31; read them again before submitting.

## 17. Remaining owner decisions

**Owner**

1. Create and back up the upload key.
2. Confirm the application ID and first version number.
3. Give a developer name and support email, and host the privacy policy.
4. Approve the listing, screenshots and category, and fill in the content rating.
5. Decide the [unclear rules](#6-game-qa-results).
6. Arrange a test with children aged 9–12, with their parents' agreement.
7. Test on real phones.

**Legal review**

1. Privacy policy and children's privacy law in each launch country.
2. Trademark search for the name and mascot.
3. Whether terms of use are needed.

## 18. Known limitations

- English only, with little content per game.
- The word filter is basic.
- Games are not saved. Closing the app ends them.
- Android 7 to 15, tablets and foldables were not run. Small screens and large text were tested in widget tests.
- No speed measurements were made.
- The online app was built and its tests passed. Its emulator scenarios from Phase 5 were not run again.
- Three older files differ from the current code formatter. They were left alone because this phase did not touch them.
- Drive S: ran full during an online build. That build was stopped, build caches were cleared, and the artifacts were then rebuilt and checked. Keep at least 3 GB free.

## 19. Commands executed

Run from the project folder unless noted. After the emulator tests and the online build, only code formatting changed; the offline tests and builds were then run again.

| Command | Result |
|---|---|
| `flutter analyze --no-pub` | No issues |
| `flutter test --no-pub --reporter expanded` | 115 of 115 passed |
| `flutter analyze --no-pub`, in `online` | No issues |
| `flutter test --no-pub`, in `online` | 6 of 6 passed |
| `npm test --prefix backend/firebase/functions` | 34 of 34 passed |
| `flutter build appbundle --release --no-pub` | Built, unsigned |
| `flutter build apk --debug --no-pub` | Built |
| `node tools/verify_release.mjs --allow-unsigned` | Contents pass; warns that the file is not signed |
| `node tools/online_android.mjs build apk --debug --dart-define=BOPBOP_BACKEND=emulator` | Built, ID `com.salmanak20.bopbop.online` |
| `dart format --output=none lib test` | Three older files would change |
| `git diff --check` | Passed |
| `adb devices -l` | No phone |
| Pattern search for keys, passwords and Firebase configuration | None found |
| Link check over all Markdown files | None broken |

On this computer the Android builds also need the [Java option](../../backend/firebase/README.md#if-java-reports-unable-to-establish-loopback-connection), because the Windows user name contains a space.

## 20. Final Phase 6 status

**PHASE 6: PARTIAL.** The engineering work is done, and what could be tested here passes. Signing, real phones, owner approval and legal review are open.

| Stage | Ready? | Needs first |
|---|---|---|
| Internal testing | **No** | Upload key, signed bundle, Play Console app |
| Closed testing | **No** | The above, plus declarations, privacy page and phone tests |
| Production | **No** | The above, plus legal review, the test with children, and any required closed test |
