# Phase 8: state at the start

Checked on 2026-12-31, before any change. Read-only.

## Repository

| Item | Found |
|---|---|
| Project folder | `S:\Projects\BopBop`. The folder named in the task, `C:\Users\Salman Yousafzai\Documents\ChatGPT\BopBop`, is not a copy of the project: it holds only left-over build files. Nothing there was changed. |
| Branch and commit | `phase-6-offline-launch` at `bcd4569`, one commit after the `7337241` named by Phase 7. That commit holds the Phase 7 work. |
| Uncommitted or untracked files | None. No stash, one working tree. |
| `git diff --check`, `git fsck` | No problems |
| Local branches | `master` (`87778e7`) and `phase-6-offline-launch` |
| On GitHub | `origin/master` at `87778e7`. **The last three commits exist only on this computer** (`503a98b`, `7337241`, `bcd4569`). |
| Tracked files | 222; the largest is 196 KB |
| Ignored files present | Build output, `node_modules`, local Android settings, one Firestore emulator log |

## Did Phase 7's report still hold?

| Phase 7 said | Checked now |
|---|---|
| Unsigned bundle, SHA-256 `74bfbd5a…` | Same file, same checksum |
| Debug app, SHA-256 `6df342a4…` | Same file, same checksum |
| 122 offline, 6 online and 34 backend tests pass; no analysis issues | Same numbers when run again |
| Three older files differ from the formatter | Same three |
| No production key | True: no key folder, no `key.properties`, no signing variables |
| No phone connected | Still none |

The bundle was also built again from the unchanged source, with the Android build caches empty. Of its 397 files, 394 came out identical, including all program code and pictures. The other three are lists that the Android tools write: two about libraries and code shrinking, and the resource table. So the build is repeatable in practice, but its checksum is not.

## Secrets

| Check | Result |
|---|---|
| Names of keys, certificates, password files, Firebase or cloud settings, in every commit | None |
| Private keys and tokens of Google, GitHub, Amazon, Slack and Stripe, in the text of every commit | None |
| Password-like values in the files now | Four, all made up for tests and emulators |
| Key files in the project folder, ignored ones included | None |

`.gitignore` covered keys and passwords. **Gaps found:** `google-services.json`, service-account files, bundles and APKs copied outside `build/`, and Java crash dumps, which can contain a signing password because `gradle.properties` turns heap dumps on. All were added.

## Signing setup

Without a key, release builds are unsigned; they never fall back to the debug key. Two weaknesses were found and fixed later in this phase; see the [report](PHASE_8_REPORT.md#3-defects-found-and-fixed):

- After a failed build, the bundle of an earlier run stayed at the upload path.
- The bundle check accepted a signed bundle to which a file had been added afterwards.

## Tools on this computer

Flutter 3.41.9, Dart 3.11.5, Java 21, Node 26. The Android SDK belongs to another project (`S:\Projects\Planify`), and `adb` is not on the PATH. Drive S: had 3.5 GB free, and the computer 1.6 GB of 7.7 GB memory.
