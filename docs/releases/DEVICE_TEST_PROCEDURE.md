# Offline app: phone test procedure

**Status: not run on a phone. Blocked.** No phone was connected during Phase 6 or 7. An emulator was used instead; see the [Phase 7 report](PHASE_7_REPORT.md#10-physical-device-testing). For online play, use the separate [multiplayer plan](../phases/phase-5/DEVICE_TEST_PLAN.md).

Use at least two phones: one small or older (Android 7 to 10) and one recent (Android 13 or later). Record maker, model, Android version, date and tester. Use made-up names. The same phone can also pass Google's [real phone check](PLAY_CONSOLE_CHECKLIST.md#account) for new personal accounts, if it has Android 10 or later.

## Install

`adb` is in the `platform-tools` folder of the Android SDK. Turn on USB debugging, connect the phone and accept the prompt.

```powershell
adb devices -l
```

```powershell
flutter build apk --debug
```

```powershell
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

Debug builds are slower and carry an internet permission that Flutter's tools need. Repeat tests 1, 2, 16 and 17 with the release version from Play's internal testing.

## Tests

Write Pass, Fail or Not run, with a screenshot for every Fail.

| # | Do this | Expect | Result |
|---:|---|---|---|
| 1 | Look at the icon on the home screen and in the app list, on a light and a dark wallpaper | BopBop's mascot on purple, not cut off | |
| 2 | Android 13 or later: turn on themed icons | A one-color mascot that matches the other icons | |
| 3 | Open the app in light mode, then in dark mode | The mascot appears at once, with no white flash | |
| 4 | Finish the introduction, close the app fully, open it again | Home opens directly | |
| 5 | Play each of the four games solo, three rounds | Scores match your own count; Play again starts at zero | |
| 6 | Play each game with two players, and one with eight | Everyone gets a turn; nobody can vote for their own answer | |
| 7 | Judge-a-Lot: make the votes tie | The judge named on screen breaks the tie | |
| 8 | Submit an empty answer, 140 characters, and emoji | A clear message; the counter stops at 140; nothing is refused after that | |
| 9 | Double-tap an answer quickly while voting | One vote only | |
| 10 | Report an entry, then dismiss and remove it | It is hidden, comes back, and disappears | |
| 11 | Press Back in the middle of a round | The app asks first. Keep playing loses nothing. | |
| 12 | Type half an answer, rotate, open another app for 2 minutes, come back | The text is still there | |
| 13 | Font and display size at maximum | Everything can be reached by scrolling; nothing overlaps | |
| 14 | TalkBack on, screen covered: play one full game | Every button has a name; each new player, error and result is spoken | |
| 15 | Switch the theme in Settings, restart | The choice is kept | |
| 16 | Airplane mode on: do tests 4 to 6 again | No difference at all | |
| 17 | Settings > Apps > BopBop > Permissions, and Mobile data | No permissions; no data used | |
| 18 | Clear the app's storage, open the app | The introduction appears again | |
| 19 | With three-button navigation, scroll Settings and the privacy policy to the end | The last line is above the buttons | |
| 20 | Phone with a camera hole: turn it sideways and open every page | No text under the camera | |
| 21 | Add eight players without names on a small phone, press Start game | The page jumps up and shows what is wrong | |
| 22 | Tap a name field and an answer field | No suggestion to fill in your real name, email or password | |
| 23 | Play one game ten times in a row | No slowdown, no crash | |
| 24 | Open several large apps during a round, then return to BopBop | The round is still there, or Home opens cleanly if Android closed the app. No crash. | |

## Look for crashes

```powershell
adb logcat -d -b crash
```

An empty answer means no crash was recorded.
