# BopBop online backend (Firebase)

Trusted room, game, report and account commands. **Local emulators only: nothing is deployed, and no cloud project exists.** See the [backend reference](../../docs/architecture/ONLINE_BACKEND.md) and [launch blockers](../../docs/security/ONLINE_LAUNCH_READINESS.md).

## Setup

Requires Node 22, Java 21 and the Firebase CLI. `demo-bopbop` is a reserved demo project ID, so no login is needed and no cloud service is contacted.

```powershell
npm ci --prefix backend/firebase/functions
```

### If Java reports "Unable to establish loopback connection"

This happens when the Windows user folder contains a space. It affects both the Firestore emulator and Android builds. Set this in the same terminal first, using a folder that exists and has no spaces:

```powershell
$env:JAVA_TOOL_OPTIONS = '-Djdk.net.unixdomain.tmpdir=S:\Projects\BopBop\build'
```

## Tests

Rules only, no emulator:

```powershell
npm test --prefix backend/firebase/functions
```

Everything against the emulators:

```powershell
firebase emulators:exec --only "auth,firestore,functions" --project demo-bopbop --config backend/firebase/firebase.json "node --test backend/firebase/test/ backend/firebase/functions/test/"
```

The real Flutter SDK in headless Chrome, with the emulators already running:

```powershell
node tools/online_check/run.mjs
```

A local load check, with the emulators already running. It measures this computer, not the cloud, and skips a step when memory is low. Give player counts to run fewer:

```powershell
node backend/firebase/load/local_load.mjs 2 5 10 20
```

After changing the Dart game rules, record new parity games and rerun the backend tests:

```powershell
flutter test test/backend_parity_test.dart --dart-define=UPDATE_PARITY=true
```

## Running the app against the emulators

Start them:

```powershell
firebase emulators:start --only "auth,firestore,functions" --project demo-bopbop --config backend/firebase/firebase.json
```

Then run the online version of the app in another terminal. It is the separate [online](../../online) project: the main app contains no Firebase code and ignores these settings. An Android virtual device reaches this computer at `10.0.2.2` automatically. For a phone, add `--dart-define=BOPBOP_EMULATOR_HOST=<this computer's address>` and make the emulators listen beyond localhost.

```powershell
node tools/online_android.mjs run --dart-define=BOPBOP_BACKEND=emulator
```

The script copies the shared `android` folder into `online`, then hands everything else to Flutter. Without `BOPBOP_BACKEND` this version offers no online play either. Release builds ignore `emulator`. Both versions have the same application ID, so installing one replaces the other.

Tests of the Firebase adapters:

```powershell
cd online; flutter test
```

## Before any real project

Do not deploy without the owner's approval. A real build uses `BOPBOP_BACKEND=firebase` with `BOPBOP_FIREBASE_PROJECT`, `_API_KEY`, `_APP_ID`, `_SENDER_ID` and `_REGION`. These identify the project and are not secrets. Never put a service account key in the app or this repository.
