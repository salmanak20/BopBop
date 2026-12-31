# Android multiplayer test plan

**Status: not run.** No Android phone was connected on 2026-12-31. Nothing here may be reported as passed until someone runs it and fills in the results.

## Before you start

- Two Android phones (Android 7.0 or later) with USB debugging on, on the same private Wi-Fi as this computer. A third phone allows the leaving tests; with only two, leaving cancels the game.
- One small-screen phone if possible, and one phone with its font size set to the largest.
- Only test accounts and made-up answers. The emulators are not protected, so do not use public Wi-Fi.

**1. Let phones reach the emulators.** Emulators listen only on this computer. For the test session only, change each `"host": "127.0.0.1"` in `backend/firebase/firebase.json` to `"0.0.0.0"`, and undo it afterwards. Windows may ask to allow the connection: allow private networks only.

**2. Start the emulators.** See [backend setup](../../../backend/firebase/README.md#running-the-app-against-the-emulators), including the Java fix if needed.

**3. Find this computer's address:**

```powershell
Get-NetIPAddress -AddressFamily IPv4 | Where-Object PrefixOrigin -eq Dhcp | Select-Object IPAddress
```

**4. Build one file and install the same file on every phone.** Replace the example address.

```powershell
node tools/online_android.mjs build apk --debug --dart-define=BOPBOP_BACKEND=emulator --dart-define=BOPBOP_EMULATOR_HOST=192.168.1.20
```

```powershell
adb devices
```

```powershell
adb -s FIRST_PHONE_ID install -r online/build/app/outputs/flutter-apk/app-debug.apk
```

Record the build: file time, size, and phone models with Android versions.

## Tests

Result is Pass, Fail or Not run. Attach a screenshot or note for every Fail.

| # | Do this | Expect | Result |
|---:|---|---|---|
| 1 | Install the same file on all phones | App opens offline; all four games playable solo or pass-and-play | |
| 2 | Open Play online on each | Safety reminder shows; no email or name is asked for | |
| 3 | A creates a private room | A six-character code appears | |
| 4 | B joins with the code, once in lower case | B is in the lobby | |
| 5 | Compare lobbies | Same players, host and game on every phone | |
| 6 | B taps I'm ready; A starts Wrongos | Same prompt and round number everywhere | |
| 7 | Everyone submits; double-tap Submit on B | One answer each | |
| 8 | Look before the last answer arrives | No answers shown, only who has submitted | |
| 9 | Vote; try your own answer | No names shown; own answer cannot be chosen | |
| 10 | Finish voting | Points appear without anyone sending them | |
| 11 | Compare results | Same winners and points everywhere | |
| 12 | A taps Next round | Everyone moves on | |
| 13 | Play three rounds | Final winner matches your own count | |
| 14 | Put B in the background for 2 minutes | A sees Disconnected after about 75 seconds | |
| 15 | Return to B | The current state appears, without restarting | |
| 16 | Turn on airplane mode on B just before Submit, wait 20 seconds, turn it off | Reconnecting shows, then either the answer counts once or B is told it was not sent | |
| 17 | Force-stop B and open it again | Play online returns to the room | |
| 18 | Three phones: C leaves during voting | The others play on; anyone who voted for C votes again | |
| 18a | Three phones: force-stop C, wait until A shows Disconnected, then tap Skip on A | The round goes on without C. C returns, is told why, and plays the next round. | |
| 19 | Three phones: A removes C | A confirms first; C is told and cannot rejoin | |
| 20 | Two phones: B leaves mid-game | Game is cancelled; A returns to the lobby | |
| 21 | Report an answer and a nickname | Thanks message; entry hidden on that phone only | |
| 22 | Block B from A, leave, B tries A's new room | B is told the room is not open, with no mention of a block | |
| 23 | A leaves the room | B is told the host left | |
| 24 | Play a Judge-a-Lot tie | Only the judge can choose | |
| 25 | Delete online data on B | B can start again as a new guest | |
| 26 | Turn off Wi-Fi and data | Play online explains itself; offline games still work | |
| 27 | Largest font; then TalkBack on | Nothing is cut off; every button is announced; notices are read out | |
| 28 | Rotate the phone and open the keyboard | Nothing is hidden or lost | |

## Afterwards

Put the emulator addresses back to `127.0.0.1`, stop the emulators, and copy the results into the [phase report](README.md). Pass here shows the app works on these phones against emulators. It does not show how it behaves in the cloud or on mobile networks.
