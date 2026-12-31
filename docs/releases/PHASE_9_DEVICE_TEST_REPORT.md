# Phase 9: device test report

**Real phone tests: BLOCKED, not run.** On 2026-12-31 `adb devices -l` listed no phone at the start and near the end of the phase, and Windows showed no Android device either. No emulator was started in this phase.

| Phone | Android version | Result |
|---|---|---|
| None connected | — | Not run |

**To unblock:** [connect a phone](DEVICE_TEST_PROCEDURE.md#1-connect-the-phone), install the file below, and fill in the tables in the [procedure](DEVICE_TEST_PROCEDURE.md).

## The version to test

| | |
|---|---|
| File | `build/qa/bopbop-qa-0.1.0+1.apk`, built again in this phase |
| Size | 31,789,914 bytes |
| SHA-256 | `d0ca6150b1411be6a299b80373e101674dbb4e8efddc8575c97576367b2b2df3` |
| Signed with | Android debug key: for testing only, Google Play refuses it |
| Permissions | None that Android or the user grants |

It is byte for byte the same file as in Phase 8.

## What was asked for

| Test asked for | On a phone | Closest evidence, **not** a phone test |
|---|---|---|
| First installation, restart | Not run | Phase 8, emulator: passed |
| All four games, solo and with two players | Not run | Phase 8, emulator: passed |
| Eight players | Not run | Automated screen test, and the [rule simulation](PHASE_9_REPORT.md#game-check) |
| Replay | Not run | Phase 8, emulator: passed |
| Rotation, resizing | Not run | Phase 8, emulator with simulated sizes; automated tests at five sizes |
| Interrupted sessions | Not run | Phase 8, emulator: background, low memory and app ended by Android. Phone calls: never tried. |
| Accessibility | Not run | Phase 7, emulator: TalkBack and keyboard. Automated checks for contrast, touch size, labels and large text. |
| Update installation | Not run | Phase 8, emulator: passed. Through Google Play: never tried. |
| Crashes and unexpected behavior | Not run | Phase 8, emulator: none seen |

The emulator results are in the [Phase 8 report](PHASE_8_DEVICE_TEST_REPORT.md). They still describe the same app code: only a release tool and documents changed in Phase 9.
