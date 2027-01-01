# Phase 10: release checklist

2027-01-01. Status words: **Completed**, **Verified**, **Blocked**, **Awaiting owner**, **Not applicable**. Actions for the owner are in the [owner's list](PHASE_10_OWNER_ACTIONS.md).

## Internal testing

| Item | How it is checked | Status |
|---|---|---|
| Application ID `com.salmanak20.bopbop` | `node tools/verify_release.mjs` | **Verified** |
| Version 0.1.0, code 1 | Same | **Verified** |
| Target API 36, minimum API 24 | Same | **Verified** |
| No permissions the user grants, no internet, not debuggable, backups off | Same | **Verified** |
| No online, advertising or tracking code | Same | **Verified** |
| No debug-key fallback | `gradlew :app:signingReport`: release `Config: null` | **Verified** |
| Bad signing setups refused | [Report, section 5](PHASE_10_REPORT.md#5-production-signing-blocked) | **Verified** |
| Release checker tests | `node --test tools/verify_release.test.mjs`: 27 of 27 | **Verified** |
| App tests and analysis | `flutter analyze`; `flutter test`: 146 of 146 | **Verified** |
| Contact email | In app, policy draft and listing draft | **Completed** |
| Mailbox reachable | Send a test message | **Awaiting owner** |
| Upload key and backup | [Signing guide](ANDROID_SIGNING.md) | **Blocked** |
| Signed bundle | `build_release.ps1`, ends with `All checks passed.` | **Blocked** |
| Real phone test | [Procedure](DEVICE_TEST_PROCEDURE.md) | **Blocked** |
| Developer account and app created, agreements accepted | Play Console | **Awaiting owner** |
| Draft policy may be shown to testers | Owner's yes or no | **Awaiting owner** |
| Testers, feedback address, upload, rollout | Play Console | **Blocked** |
| Release notes, invitation, feedback form | [Console checklist](PLAY_CONSOLE_CHECKLIST.md#2-internal-testing) | **Completed** |

## Closed testing and production

| Item | Status |
|---|---|
| Store text and graphics | **Completed** drafts, **awaiting owner** approval |
| Privacy policy without blanks, on the web and in the app | **Blocked** |
| Data safety, ads, audience and content rating forms | **Awaiting owner** |
| User-generated content and age screen questions | **Awaiting owner** |
| Legal review for worldwide distribution and children | **Awaiting owner** |
| Closed test, if the account rule applies | **Blocked** |
| Trademark search, try with children | **Awaiting owner** |
| Account deletion, reviewer sign-in details, sensitive permission declaration | **Not applicable** |
| Online multiplayer | **Not applicable** to this release |

## Before every upload

```powershell
flutter test
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\signing\build_release.ps1
```

```powershell
node --test tools/verify_release.test.mjs
```

- [ ] Version code raised after any earlier upload
- [ ] The build ended with `All checks passed.`
- [ ] Upload certificate in Play Console equals your SHA-256
