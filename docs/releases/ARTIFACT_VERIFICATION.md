# Release bundle check

Written by `tools/verify_release.mjs` on 2026-12-31 22:25:32. Do not edit: run the command again.

Source: commit `bcd4569` plus uncommitted changes.

```powershell
node tools/verify_release.mjs --allow-unsigned
```

```text
File     build/app/outputs/bundle/release/app-release.aab
Size     42,210,316 bytes
Built    2026-12-31 22:08:17
SHA-256  e6d07dca9ac97843a850e96b25155594382a67225c7b25823b2007c865c10b02

PASS  newer than every source file
PASS  application ID com.salmanak20.bopbop
PASS  version 0.1.0 (1) matches pubspec.yaml
PASS  target API 36, minimum API 24
PASS  permissions: com.salmanak20.bopbop.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION
PASS  Android backup is off
PASS  not debuggable, no plain HTTP
PASS  no online backend, ads or tracking code in 397 files
PASS  no online screens in base/lib/arm64-v8a/libapp.so
PASS  16 KB pages: base/lib/arm64-v8a/libapp.so
PASS  16 KB pages: base/lib/arm64-v8a/libdatastore_shared_counter.so
PASS  16 KB pages: base/lib/arm64-v8a/libflutter.so
PASS  no online screens in base/lib/armeabi-v7a/libapp.so
PASS  no online screens in base/lib/x86_64/libapp.so
PASS  16 KB pages: base/lib/x86_64/libapp.so
PASS  16 KB pages: base/lib/x86_64/libdatastore_shared_counter.so
PASS  16 KB pages: base/lib/x86_64/libflutter.so
PASS  native libraries: libapp.so, libdatastore_shared_counter.so, libflutter.so
PASS  5 pictures are the same as in assets/
PASS  launcher icon, themed icon and splash screen are inside
NOTE  not signed: Google Play will refuse this file

Contents pass, but the bundle is NOT SIGNED and cannot be uploaded.
```
