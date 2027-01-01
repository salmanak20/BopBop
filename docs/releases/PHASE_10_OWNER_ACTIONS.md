# Phase 10: what only the owner can do

**Status: none of the actions below is done.** This list replaces the [Phase 9 list](PHASE_9_OWNER_ACTIONS.md).

Never send the upload key or its password to anyone, including an AI assistant.

## Already approved (2027-01-01), do not decide again

Application ID `com.salmanak20.bopbop` · version `0.1.0+1` · contact email `support.bopbop@gmail.com` · worldwide distribution · mixed audience.

## Before internal testing, in this order

| # | Action | Status |
|---:|---|---|
| 1 | Check that `support.bopbop@gmail.com` exists and you can read it: send it a message from another address. Turn on two-step verification. | **Awaiting owner** |
| 2 | Create the upload key and back it up (below) | **Awaiting owner** |
| 3 | Build the signed bundle (below). It must end with `All checks passed.` | **Blocked** by 2 |
| 4 | Test on a real Android phone with the [procedure](DEVICE_TEST_PROCEDURE.md). This is the project's own condition, not Google's. | **Blocked**: no phone connected |
| 5 | Open a Play Console developer account, choose personal or organization with the [account table](PLAY_CONSOLE_CHECKLIST.md#account), and finish Google's identity check | **Awaiting owner** |
| 6 | Create the app with the approved ID and email, and read and accept Google's agreements yourself | **Blocked** by 5 |
| 7 | Decide: may testers see the privacy policy marked as a draft, with blanks? If not, do 9 to 11 first and build a new bundle. | **Awaiting owner** |
| 8 | Add testers (up to 100 Google accounts), enter the support email as the feedback address, upload the bundle, start the test and send the [invitation](PLAY_CONSOLE_CHECKLIST.md#invitation-for-testers) | **Blocked** by 3, 6 and 7 |

### Create the upload key (action 2)

Save a password of 20 or more characters in a password manager first. Then, in PowerShell:

```powershell
New-Item -ItemType Directory -Force "$HOME\bopbop-keys"
```

```powershell
keytool -genkeypair -v -storetype PKCS12 -keystore "$HOME\bopbop-keys\upload.p12" -alias upload -keyalg RSA -keysize 4096 -validity 10000
```

```powershell
icacls "$HOME\bopbop-keys" /inheritance:r /grant:r "${env:USERNAME}:(OI)(CI)F"
```

```powershell
keytool -list -v -keystore "$HOME\bopbop-keys\upload.p12" -alias upload
```

Note the **SHA-256** line; it is not secret.

**Back it up:**

1. Copy `upload.p12` to an encrypted USB drive and keep that drive somewhere else.
2. Keep the password in the password manager, not on the drive.
3. Open the copy once with the last command above, changing the path, to prove it works.
4. In the password manager, note where the backup is and the SHA-256.
5. Never put the key in email, a shared folder, Git or a chat.

More, including what happens if it is lost: [signing guide](ANDROID_SIGNING.md).

### Build the signed bundle (action 3)

From the project folder:

```powershell
powershell -ExecutionPolicy Bypass -File tools\signing\build_release.ps1
```

Upload `build/app/outputs/bundle/release/app-release.aab`, and no other file.

## Needed later

None blocks the internal test. All block production; those marked ● already block closed testing.

| # | | Action | Status |
|---:|---|---|---|
| 9 | ● | Choose the public developer name | **Awaiting owner** |
| 10 | ● | Fill the other policy blanks: effective date, how long support emails are kept, postal address or none | **Awaiting owner** |
| 11 | ● | Have a lawyer review the [policy and questions](PRIVACY_POLICY_DRAFT.md#questions-for-the-lawyer), with worldwide distribution and children aged 9–12 in mind | **Awaiting owner** |
| 12 | ● | Publish the policy at a public web address ([steps](PHASE_9_OWNER_ACTIONS.md#publishing-the-privacy-policy)) and build a new bundle with a higher version code | **Blocked** by 9 to 11 |
| 13 | ● | Ask Google Play support or the lawyer: is text typed on a shared phone user-generated content, and is a neutral age screen needed without ads? | **Awaiting owner** |
| 14 | ● | Complete the ads, audience, content rating and data safety forms with the [worksheet](GOOGLE_PLAY_DATA_SAFETY_WORKSHEET.md) | **Awaiting owner** |
| 15 | ● | Approve the [store text](STORE_LISTING_DRAFT.md) and [graphics](store-assets/README.md), and the category | **Awaiting owner** |
| 16 | | Closed test with 12 testers for 14 days in a row, only for personal accounts created after November 13, 2023 | **Blocked** by 5 |
| 17 | | Trademark search for the name and mascot | **Awaiting owner** |
| 18 | | Try the app with children aged 9–12, with their parents' agreement | **Awaiting owner** |
| 19 | | Slang Clash: only three players get a turn ([limitation](../games/SLANG_CLASH.md#known-limitation-turns-are-uneven)). Keep, limit or change. | **Awaiting owner** |
| 20 | | Try it on Google Play Games on PC, or turn that off | **Awaiting owner** |
