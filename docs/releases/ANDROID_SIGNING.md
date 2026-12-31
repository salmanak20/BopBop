# Signing the Play Store app

**Status: no production key exists.** Only the owner may create it. Until then `flutter build appbundle --release` makes an **unsigned** bundle, which Google Play refuses. It is never signed with the debug key.

Google Play uses two keys. You keep the **upload key** and sign each bundle with it. Google keeps the **app signing key** and signs what people install. If you lose the upload key, Google can [reset it](https://support.google.com/googleplay/android-developer/answer/9842756). It must be RSA, 2048 bits or longer.

## 1. Create the upload key (once)

Keep it outside the project. The command asks for a password and a name, so nothing secret ends up in the command history.

```powershell
New-Item -ItemType Directory -Force "$HOME\bopbop-keys"
```

```powershell
keytool -genkeypair -v -storetype PKCS12 -keystore "$HOME\bopbop-keys\upload.p12" -alias upload -keyalg RSA -keysize 4096 -validity 10000
```

Then store a copy of the file and its password in two safe places, such as a password manager and an offline drive.

## 2. Tell the build where it is

Use **one** of these. If both exist, the environment variables win.

**A file:** create `android/key.properties`. Git ignores it. Use forward slashes, and the same password twice, because this kind of key file has only one.

```properties
storeFile=C:/Users/YOUR NAME/bopbop-keys/upload.p12
storePassword=...
keyAlias=upload
keyPassword=...
```

**Environment variables**, for a build server: `BOPBOP_STORE_FILE`, `BOPBOP_STORE_PASSWORD`, `BOPBOP_KEY_ALIAS`, `BOPBOP_KEY_PASSWORD`.

The build stops, naming what is wrong but never showing a value, when a setting is missing, the file does not exist, or the key is Android's debug key.

## 3. Build and check

Raise the number after `+` in the `version` line of `pubspec.yaml` before every upload. If the Windows user name contains a space, set the [Java option](../../backend/firebase/README.md#if-java-reports-unable-to-establish-loopback-connection) first.

```powershell
flutter build appbundle --release
```

```powershell
node tools/verify_release.mjs
```

The second command reads the finished bundle and must end with `All checks passed.` It checks the signature, ID, version, API levels, permissions, backups, age of the file, 16 KB pages, and that no online, ads or tracking code is inside. Compare the SHA-256 it prints with the upload certificate shown in Play Console.

## Never

- Commit the key, its passwords or `key.properties`, or paste them into chat, tickets or screenshots.
- Reuse the upload key for another app.
