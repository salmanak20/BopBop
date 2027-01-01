# Signing the Play Store app

**Status: no production key exists (checked again in Phase 10, 2027-01-01).** Only the owner may create it. Until then `flutter build appbundle --release` makes an **unsigned** bundle, which Google Play refuses. It is never signed with the debug key.

Run every step yourself, in PowerShell on your own computer. Never paste the password into a chat, a ticket or a command.

## How Google Play signing works

There are two keys. With [Play App Signing](https://support.google.com/googleplay/android-developer/answer/9842756):

- You keep the **upload key** and sign each bundle with it. It must be RSA, 2048 bits or longer.
- Google makes and keeps the **app signing key**, and signs what people install. For a new app, leave Google's default choice. New apps get a [pair of keys](https://support.google.com/googleplay/android-developer/answer/9842756): RSA, and one meant to resist quantum computers. That changes nothing for your upload key.

If you lose the upload key, Google can replace it on request. That takes time, so keep a backup.

## 1. Choose and store a password

Let a password manager create one of 20 or more characters, and save it there first. Avoid quotation marks and `\`, which some tools misread.

## 2. Create the upload key (once)

```powershell
New-Item -ItemType Directory -Force "$HOME\bopbop-keys"
```

```powershell
keytool -genkeypair -v -storetype PKCS12 -keystore "$HOME\bopbop-keys\upload.p12" -alias upload -keyalg RSA -keysize 4096 -validity 10000
```

`keytool` asks for the password and a name, so neither ends up in the command history. The name is stored in the certificate; use your developer name. Google's page mentions `.jks` and `.keystore` files; `.p12` is Java's own standard format, and the build accepts it. The key lasts about 27 years. Google needs it to be [valid after October 22, 2033](https://developer.android.com/studio/publish/app-signing).

Let only your Windows account read the folder:

```powershell
icacls "$HOME\bopbop-keys" /inheritance:r /grant:r "${env:USERNAME}:(OI)(CI)F"
```

## 3. Check the certificate

```powershell
keytool -list -v -keystore "$HOME\bopbop-keys\upload.p12" -alias upload
```

Expect `4096-bit RSA`, a date after 2033, and your name, not `Android Debug`. Write down the **SHA-256** line. It is not secret.

## 4. Back up

- Copy `upload.p12` to an encrypted USB drive that you keep somewhere else.
- Keep the password in the password manager, not on that drive.
- Test the backup once: run step 3 on the copy.
- Do not email the key or put it in a shared folder or in Git.
- Write down, in the password manager, where the backup is and the SHA-256 from step 3. You need both on the day the computer breaks.

| If you lose | What happens |
|---|---|
| The key file, but have the backup and password | Copy it back. Nothing else changes. |
| The key and every backup, or the password | No updates until Google accepts a new upload key; see [below](#if-the-key-or-password-leaks). The app and its users are not affected. |
| Access to the Google account of the Play Console | You lose the app itself. Turn on two-step verification and keep its recovery codes. |

## 5. Build and check

Recommended. It asks for the password, keeps it out of files and history, builds, and then checks the result:

```powershell
powershell -ExecutionPolicy Bypass -File tools\signing\build_release.ps1
```

It opens the key first and shows its SHA-256: compare it with the one from step 3. At the end it checks that exactly this key signed the finished bundle, and that [nothing was changed afterwards](#changes-after-signing). It must end with `All checks passed.`

| File in `build/app/outputs/bundle/release` | Meaning |
|---|---|
| `app-release.aab` | Upload this one, but only after `All checks passed.` |
| `app-release.previous.aab` | From an earlier run. Do not upload. |
| `app-release.REJECTED.aab` | Failed a check. Do not upload. |

After a failed build there is no `app-release.aab`, so an old one cannot be uploaded by mistake.

To check a finished bundle again later, with your own fingerprint:

```powershell
node tools/verify_release.mjs --certificate YOUR_SHA_256
```

Without `--certificate` the check cannot tell your key from another one. It then ends with `WHICH KEY signed it was not compared`, never with `All checks passed.`

While Gradle stays open in the background, it can hold the password in memory. Restart the computer, or run `.\gradlew --stop` in `android`, if others use it.

### Changes after signing

Checked in Phase 9 with a throwaway key, by changing copies of a signed bundle:

| Change to the signed bundle | Check |
|---|---|
| None | Accepted |
| A file added, also inside `META-INF` | Refused |
| A file changed | Refused |
| A file removed | Refused. **Accepted before Phase 9.** |
| Bytes added at the end | Refused. **Accepted before Phase 9.** |
| Signature removed | Refused |
| Signed with another key than expected | Refused |
| Signed a second time, with another key beside yours | Refused. **Accepted before Phase 10.** |
| Packed again, with every file the same | Accepted: the contents and signature are still valid. The SHA-256 differs. |

Since Phase 10 these cases are automated tests: `node --test tools/verify_release.test.mjs`, after a release build. They use throwaway keys that are deleted again.

Upload the file straight after the check. If it was copied or moved in between, run the check again and compare the SHA-256 of the file.

### Other ways to give the build the key

Environment variables, for a build server: `BOPBOP_STORE_FILE`, `BOPBOP_STORE_PASSWORD`, `BOPBOP_KEY_ALIAS`, `BOPBOP_KEY_PASSWORD`. They win over the file below.

A file, `android/key.properties`. Git ignores it, but the password is in it as plain text, so prefer the script. Use forward slashes, and the same password twice.

```properties
storeFile=C:/Users/YOUR NAME/bopbop-keys/upload.p12
storePassword=...
keyAlias=upload
keyPassword=...
```

If you call `flutter build` yourself and the Windows user name contains a space, set the [Java option](../../backend/firebase/README.md#if-java-reports-unable-to-establish-loopback-connection) first.

## 6. In Play Console

1. Create the app. You accept the Play App Signing terms there; keep the Google-made key. Then open internal testing.
2. Upload the bundle. The first one tells Google which upload key is yours.
3. On the app signing page, compare the **upload key certificate** with step 3.

Raise the number after `+` in `pubspec.yaml` before every later upload.

## What the build refuses

It stops within seconds and never prints a password. The script finds the first four itself; Gradle finds the rest, and all of them if you call `flutter build` yourself:

| Problem | Message begins |
|---|---|
| No key file at that place | There is no key file at |
| Wrong password, wrong name, or not a key file | The key cannot be opened |
| Key inside the project folder | Keep the upload key outside the project folder |
| Java, Node or Flutter missing | ... was not found |
| A setting is missing | The upload key is incomplete |
| No such file | storeFile does not point to an existing file |
| Wrong password, or not a key file | The key file cannot be opened / The key cannot be opened |
| Wrong name | The key file has no key with the name given in keyAlias |
| Android's debug key, even renamed | The Android debug key must not sign a release |
| Not RSA, or under 2048 bits | Google Play needs an RSA upload key |
| Ends before October 23, 2033 | Google Play needs a key that is valid |

## If the key or password leaks

Make a new key (step 2, another file name). In Play Console, on the app signing page, choose **Request upload key reset** and send the certificate that this writes:

```powershell
keytool -exportcert -rfc -keystore "$HOME\bopbop-keys\upload-new.p12" -alias upload -file "$HOME\bopbop-keys\upload-new.pem"
```

People who installed the app are not affected, because Google's key signs what they get.
