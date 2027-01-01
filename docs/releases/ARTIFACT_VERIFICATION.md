# Release bundle check

Written by `tools/verify_release.mjs` on 2027-01-01 19:33:11. Do not edit: run the command again.

Source: commit `f78a4aa` plus uncommitted changes.

```powershell
node tools/verify_release.mjs --allow-unsigned
```

```text
File     build/app/outputs/bundle/release/app-release.aab
Size     42,217,688 bytes
Built    2027-01-01 19:29:45
SHA-256  953e350dc4a206a29aa76c60b95aaa9ebb13f017d22568b3fba8e05ef810f312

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
PASS  app code for all three processor types is inside
PASS  native libraries: libapp.so, libdatastore_shared_counter.so, libflutter.so
PASS  5 pictures are the same as in assets/
PASS  launcher icon, themed icon and splash screen are inside
PASS  nothing was added around the files in the bundle
NOTE  not signed: Google Play will refuse this file

Contents pass, but the bundle is NOT SIGNED and cannot be uploaded.
```
