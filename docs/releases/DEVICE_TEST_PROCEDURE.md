# Offline app: phone test procedure

**Status: not run on a phone. Blocked.** No phone has been connected in Phase 6, 7, 8 or 9. What was tried on an emulator instead is in the [Phase 8 device report](PHASE_8_DEVICE_TEST_REPORT.md); it does not count as a phone test. For online play, use the separate [multiplayer plan](../phases/phase-5/DEVICE_TEST_PLAN.md).

Use at least two phones: one small or older (Android 7 to 10) and one recent (Android 13 or later). Use made-up names. The same phone can also pass Google's [real phone check](PLAY_CONSOLE_CHECKLIST.md#account) for new personal accounts, if it has Android 10 or later.

Plan about 90 minutes for the first phone and 45 for each further one.

## 1. Connect the phone

1. On the phone, open **Settings > About phone** and tap **Build number** seven times. Some makers put it under **Software information**.
2. Open **Settings > System > Developer options** and turn on **USB debugging**.
3. Connect the phone with a cable that carries data, not only power. If the phone asks, choose **File transfer**.
4. Unlock the phone and accept **Allow USB debugging**.

`adb` is part of the Android SDK and may not be on the PATH. This finds it, for this PowerShell window:

```powershell
$adb = Join-Path (((Get-Content android\local.properties) -match '^sdk.dir=') -replace '^sdk.dir=','' -replace '\\(.)','$1') 'platform-tools\adb.exe'
```

```powershell
& $adb devices -l
```

| It shows | Do this |
|---|---|
| A line ending in `device ...` | Ready |
| `unauthorized` | Unlock the phone and accept the prompt. If none appears, use **Revoke USB debugging authorizations** in Developer options and reconnect. |
| Nothing | Try another cable or port. Samsung, Xiaomi and some others need the maker's USB driver on Windows. |

## 2. Build and install the test version

This is the same code as the Play Store version, signed for testing only. Google Play refuses it.

```powershell
node tools/qa_apk.mjs
```

```powershell
& $adb install -r build/qa/bopbop-qa-0.1.0+1.apk
```

If Android answers `INSTALL_FAILED_UPDATE_INCOMPATIBLE`, BopBop is already there with another key, for example from Google Play. Remove it first; that also clears its two settings.

Turn off USB debugging again when the tests are finished.

## 3. Record

| | Phone 1 | Phone 2 |
|---|---|---|
| Maker and model | | |
| Android version | | |
| Screen size, camera hole, gestures or buttons | | |
| APK SHA-256, printed by the build | | |
| Date and tester | | |

## 4. Tests

Write Pass, Fail or Not run, with a screenshot for every Fail. **Must** tests have to pass before closed testing.

### A. Installation and starting

| # | | Do this | Expect | Result |
|---|---|---|---|---|
| A1 | Must | Install on a phone that never had BopBop, then open it | The introduction appears | |
| A2 | | Look at the icon on the home screen and in the app list, on a light and a dark wallpaper | BopBop's mascot on purple, not cut off | |
| A3 | | Android 13 or later: turn on themed icons | A one-color mascot that matches the other icons | |
| A4 | | Open the app in light mode, then in dark mode | The mascot appears at once, with no white flash | |
| A5 | Must | Finish the introduction, swipe the app away, open it again | Home opens directly | |
| A6 | Must | Update: choose the dark theme, then install a newer version with the [commands below](#update-test) | It installs, the theme is still dark, and no introduction appears | |
| A7 | Must | Settings > Apps > BopBop > Force stop, in the middle of a game. Open it again. | Home opens cleanly. The game is lost, as the policy says. | |
| A8 | | Clear the app's storage, open the app | The introduction appears again | |
| A9 | | Uninstall | The app and its icon are gone | |

### B. Games

| # | | Do this | Expect | Result |
|---|---|---|---|---|
| B1 | Must | Judge-a-Lot: solo, then with two players | Scores match your own count | |
| B2 | Must | Wrongos: the same | Same | |
| B3 | Must | Roast-a-Thing: the same | Same | |
| B4 | Must | Slang Clash: the same | Same, with an explanation after every answer | |
| B5 | Must | One game with eight players | Everyone gets a turn; nobody can vote for their own answer. Slang Clash: only three do ([known](../games/SLANG_CLASH.md#known-limitation-turns-are-uneven)). | |
| B6 | Must | Judge-a-Lot: make the votes tie | The judge named on screen breaks the tie | |
| B7 | Must | After a game, press Play again | Names are kept, scores start at zero | |
| B8 | | Submit an empty answer, 140 characters, and emoji | A clear message; the counter stops at 140; nothing is refused after that | |
| B9 | | Double-tap an answer quickly while voting | One vote only | |
| B10 | | Report an entry, then dismiss and remove it | It is hidden, comes back, and disappears | |
| B11 | Must | Press Back in the middle of a round | The app asks first. Keep playing loses nothing. | |
| B12 | | Eight players without names, press Start game | The page jumps up and shows what is wrong | |
| B13 | | Play one game ten times in a row | No slowdown, no crash | |
| B14 | | Write ordinary jokes for five minutes | Note every ordinary sentence that the app refuses | |
| B15 | Must | Play solo Slang Clash five times | The order of questions changes, and the right answer is not always on top. The result names the right answer. | |

### C. Accessibility

Turn on TalkBack in Settings > Accessibility. Swipe right or left to move, double-tap to press, swipe with two fingers to scroll. Hold both volume keys for three seconds to turn it off, if that shortcut is set.

| # | | Do this | Expect | Result |
|---|---|---|---|---|
| C1 | Must | Cover the screen and play one solo game of Slang Clash | Every button has a name; prompts, results and scores are spoken | |
| C2 | Must | Play Judge-a-Lot with two players by gestures only, typing on the TalkBack keyboard | Same; whose turn it is is spoken each time | |
| C3 | Must | Press Start game without names | The mistake is spoken | |
| C4 | | Listen to the progress | "Round 1 of 3", never a bare number | |
| C5 | | Move with headings only (reading controls) | Each turn is a stop | |
| C6 | Must | Font size and display size at maximum | Everything can be reached by scrolling; nothing overlaps | |
| C7 | | Bluetooth or USB keyboard: Tab and Enter through a whole game | Everything can be reached. The focused button is visible. | |
| C8 | | Turn on Remove animations | The game still works | |

### D. Different phones

| # | | Do this | Expect | Result |
|---|---|---|---|---|
| D1 | Must | Play one round on the smallest and the largest phone you have | Nothing is cut off | |
| D2 | | Phone with a camera hole: turn it sideways and open every page | No text under the camera | |
| D3 | Must | Three-button navigation: scroll Settings and the privacy policy to the end | The last line is above the buttons | |
| D4 | Must | Gesture navigation: swipe back from the edge during a round | The app asks first | |
| D5 | Must | Type half an answer, rotate twice, open another app for 2 minutes, come back | The text is still there | |
| D6 | | Split screen with another app, then make BopBop as small as possible | Every page scrolls; nothing overlaps; the round goes on | |
| D7 | Must | Open several large apps during a round, then return to BopBop | The round is still there, or Home opens cleanly if Android closed the app. No crash. | |
| D8 | | Take a phone call during a round | The round is still there | |
| D9 | | Foldable or tablet, if you can borrow one: fold and unfold during a round | The page fills the screen; nothing typed is lost | |

### E. Privacy and security

| # | | Do this | Expect | Result |
|---|---|---|---|---|
| E1 | Must | Airplane mode on: do A5 and one game from B again | No difference at all | |
| E2 | Must | Settings > Apps > BopBop > Permissions | No permissions | |
| E3 | Must | Settings > Apps > BopBop > Mobile data | No data used | |
| E4 | Must | Tap a name field and an answer field | No suggestion to fill in your real name, email or password | |
| E5 | | Play a game, close the app, open it again | No name or answer comes back | |
| E6 | | Open every link and page in Settings and Profile | No browser opens by itself; everything is readable offline | |

## Update test

Build a version with a higher number and install it over the old one, without removing it. The number in `pubspec.yaml` does not change.

```powershell
node tools/qa_apk.mjs --build-number 2
```

```powershell
& $adb install -r build/qa/bopbop-qa-0.1.0+2.apk
```

Never upload these files. Once BopBop is in internal testing, repeat A1, A5, A6 and E1 to E3 with the version from Google Play.

## Look for crashes

```powershell
& $adb logcat -d -b crash
```

An empty answer means no crash was recorded. After a Fail, save the full log at once:

```powershell
& $adb logcat -d > "$HOME\bopbop-log.txt"
```

A log can contain information about other apps on the phone. Do not put it in Git.
