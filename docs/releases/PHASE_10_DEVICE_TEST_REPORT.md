# Phase 10: device test report

**Real phone tests: Blocked, not run.** No phone was connected on 2027-01-01.

| Check | Result |
|---|---|
| `adb devices -l` (adb 37.0.0), at 19:09 and again after the builds | `List of devices attached`, no device |
| Windows present devices (`Get-PnpDevice -PresentOnly`), filtered for phones and Android | No phone |

| Device model | Android version | Result |
|---|---|---|
| None connected | — | Not run |

No emulator was started in this phase.

## Requested tests

| Test | On a phone | Other evidence, **not** a phone test |
|---|---|---|
| Install QA APK and launch | **Blocked** | — |
| Judge-a-Lot, Wrongos, Roast-a-Thing, Slang Clash | **Blocked** | Automated tests in this phase: passed |
| Navigation and replay | **Blocked** | Automated tests in this phase: passed |
| Backgrounding and restoring | **Blocked** | [Phase 8, emulator](PHASE_8_DEVICE_TEST_REPORT.md): passed |
| Offline use | **Blocked** | The bundle has no internet permission; Phase 8 emulator in airplane mode |
| Crashes and layout | **Blocked** | Automated layout tests in this phase; Phase 8 emulator |

The Phase 8 emulator results were recorded before this phase added the contact email (Settings and privacy policy) and began mixing questions and choices. Check both on the phone: test B15 in the procedure covers the second.

## The version to test

| | |
|---|---|
| File | `build/qa/bopbop-qa-0.1.0+1.apk`, built in this phase with `node tools/qa_apk.mjs` |
| Size | 31,789,914 bytes |
| SHA-256 | `eff1edeb54883571424b30b14c3d368450f6e72263099002fb2cb531a245fe62` |
| Signed with | Android debug key: testing only, Google Play refuses it |

To unblock, [connect a phone](DEVICE_TEST_PROCEDURE.md#1-connect-the-phone), then fill in the tables of the [procedure](DEVICE_TEST_PROCEDURE.md).
