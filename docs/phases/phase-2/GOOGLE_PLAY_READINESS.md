# Google Play readiness checklist

Reviewed 2026-12-07 against the linked official Google Play Help policies. This is a project checklist, not a compliance certification or legal opinion.

| Requirement | Current BopBop state | Work before production |
|---|---|---|
| UGC policy and ongoing moderation | Local pass-and-play text is shared among players on-device. Heuristic validation and session-only report/host controls are prototypes. | Decide whether to ship text submissions at all. For UGC, publish terms/policy defining prohibited content, provide effective reporting and blocking, and operate continuing moderation with response/escalation. Local host actions do not satisfy a staffed or operational review process. |
| Privacy policy | No public production policy or in-app policy link is present. | Publish a non-geofenced public policy with developer/contact, data practices, security, retention and deletion, then link it in Play Console and the app. A policy is required even if the app collects no personal data. |
| Data Safety form | Not submitted; app code currently has no account/backend/network. | Complete accurately from final APK and every SDK, keep it consistent with the policy, and update it when data flows change. |
| Target audience and content rating | Intended audience spans children, teens and adults; exact Play target ages/rating are unresolved. | Make an evidence-based target-age decision and complete the Target audience and content declarations and content-rating questionnaire. Selecting any child age group invokes Families requirements. Obtain legal/privacy review for intended markets. |
| Account/data deletion | No account creation or remote user data currently exists; account deletion is not applicable to this prototype. | If account creation/data collection is added, provide discoverable in-app and web account deletion request paths and delete associated data. Reassess Data Safety declarations. |
| App access | No sign-in gate or restricted app content exists. | Complete Play Console app-access declaration with steps to reach games/settings/report controls; provide test access if a later build adds gated areas. |
| Store listing | No Play Console listing submission or prepared listing bundle verified. | Prepare app icon (512×512 PNG), feature graphic (1024×500), phone screenshots (at least two, per current Console flow), title/descriptions, support contact, privacy link and localized assets for supported locales. |
| Signing and artifact | Debug APK builds; release Gradle config explicitly signs with debug keys. | Configure protected upload/release signing, establish key custody and Play App Signing, build and verify a signed Android App Bundle. Never upload the debug APK as a release. |
| Target API | `targetSdk = 36`, `compileSdk = 36`. | Current official policy requires API 36 for new apps and updates from 2026-08-31; this project config meets that numeric target, subject to future policy changes and final artifact verification. |
| Device/accessibility/release QA | No Android device/emulator detected; no physical play-through. | Test supported Android versions/devices, TalkBack, text scaling, contrast, release build, crash handling, privacy and reporting flows before rollout. |

## Official sources

- [User Generated Content policy](https://support.google.com/googleplay/android-developer/answer/18265346): UGC terms, prohibited content and reasonable ongoing moderation requirements.
- [Understanding moderation requirements for UGC apps](https://support.google.com/googleplay/android-developer/answer/12923286): readily accessible reporting/blocking and timely action expectations.
- [User Data and Privacy Policy](https://support.google.com/googleplay/android-developer/answer/10144311): privacy policy and Data Safety duties; account deletion when accounts are offered.
- [Target API requirements](https://support.google.com/googleplay/android-developer/answer/11926878): API 36 submission deadline and current requirements.
- [Target audience and content](https://support.google.com/googleplay/android-developer/answer/9867159): target age declarations, app access and child audience implications.
- [Store listing preview assets](https://support.google.com/googleplay/android-developer/answer/9866151): icon, feature graphic and store assets.
- [Account deletion requirements](https://support.google.com/googleplay/android-developer/answer/13327111): in-app and external deletion paths for apps that enable account creation.

The current offline game has no backend, account service, external report intake, moderation staff workflow, or release signing setup. Those are production work, not implemented features.
