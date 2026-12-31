# Phase 8: device test report

**Real phone tests: BLOCKED, not run.** On 2026-12-31 `adb devices -l` listed no phone, at the start and at the end of the phase. Nothing below is a phone test.

**To unblock:** connect an Android phone with the [three steps in the procedure](DEVICE_TEST_PROCEDURE.md#1-connect-the-phone), install the [test version](DEVICE_TEST_PROCEDURE.md#2-build-and-install-the-test-version), and fill in the tables there.

| Part of the procedure | On a phone |
|---|---|
| A. Installation and starting (A1 to A9) | Not run |
| B. Games (B1 to B14) | Not run |
| C. Accessibility (C1 to C8) | Not run |
| D. Different phones (D1 to D9) | Not run |
| E. Privacy and security (E1 to E6) | Not run |

## What was run instead: an emulator

Android 16 (API 36), 64-bit, 1080 × 2400, airplane mode on. The app was the release version from `tools/qa_apk.mjs`, built from the final code. A script played by tapping the screen and compared the results with the rules.

### Installation and lifecycle

| Test | Result |
|---|---|
| First installation shows the introduction | Pass |
| Force stop and open again: Home opens directly | Pass |
| Update from version code 1 to 2: theme kept, no introduction | Pass |
| Half-typed answer kept after rotating | Pass |
| Half-typed answer kept while the screen changes to an unfolded foldable, a tablet and a small screen | Pass; simulated sizes, not real devices |
| Half-typed answer kept after going to the background, with a low-memory signal | Pass |
| Android ends the app in the background: Home opens, the game is lost, as documented | Pass |
| Back during a round asks first, and Keep playing loses nothing | Pass |

### Games

| Game | Solo, three rounds | Two players, three rounds | Play again |
|---|---|---|---|
| Judge-a-Lot | Pass | Pass, with a tie broken by the judge in every round | Pass |
| Wrongos | Pass | Pass, with a tie at the end | Pass |
| Slang Clash | Pass | Pass | Pass |
| Roast-a-Thing | Pass | Pass, with a tie at the end | Pass |

Final scores matched the rules in all eight games, including rounds answered wrongly on purpose. An answer with the word "therapist", refused before this phase, was accepted.

### Privacy

| Test | Result |
|---|---|
| Permissions | One private entry from an Android library; nothing to grant |
| Network | Android gave the app no network access, and listed no traffic for it |
| Files left after playing | The settings file and two files made by Android. No name or answer in any of them. |
| Crashes, freezes, Flutter errors in the log | None |

### Speed and memory

| Measured | Result |
|---|---|
| Very first start after installing | 4.8 seconds |
| Six cold starts on a settled emulator | 1.4 to 1.7 seconds |
| Memory after eight games | 77 MB (169 MB with shared libraries) |

These are emulator numbers, on a computer short of memory. They say little about a phone. Smoothness was not measured.

## Covered by automated tests only

- Eight players, long answers, emoji, empty and repeated input, double taps
- Contrast, touch size, labels and spoken headings on every game stage, light and dark, normal and 200% text
- Every main page and a complete Judge-a-Lot game at five sizes, from a small split screen to a tablet, at normal and 200% text
- Camera cutout at the side, and system buttons at the bottom

## Not tested in this phase

- TalkBack and a physical keyboard. Phase 7 tried both on an emulator; the screens have not changed since.
- Android 7 to 15, real foldables and tablets, real split screen, phone calls, other makers' versions of Android
- Installation and updates through Google Play
- Children aged 9–12
