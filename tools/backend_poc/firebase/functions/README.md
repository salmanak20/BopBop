# Firebase callable Functions local POC

This folder is emulator-only. It is not deployed and contains no Firebase project secrets.

Install locked dependencies with `npm ci` in this directory, then from repository root run:

```powershell
firebase emulators:exec --only "auth,firestore,functions" --project demo-bopbop --config tools/backend_poc/firebase/firebase.json "node tools/backend_poc/firebase/poc.mjs"
```

Node 22 is the declared Functions runtime target. The machine used for the current emulator run has Node 26; Firebase fell back to that host runtime and warned about the mismatch. Use Node 22 for repeatable runtime validation. Keep App Check, abuse limits, server-side content moderation, region/cost/privacy review and deployment out of scope until approved. Never deploy this experimental service as-is.
