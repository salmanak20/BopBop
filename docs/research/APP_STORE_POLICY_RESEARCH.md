# Google Play policy research — Android launch

**Reviewed:** 2026-12-06. Sources are official Google Play/Android documentation linked below. Policy pages can change; recheck in Play Console and immediately before submission. This is planning research, not legal advice or a compliance certification.

## Target Audience and Content
Google Play requires developers to declare the app's target age groups and answer related content questions. The declaration must be accurate; imagery, language, marketing and actual product may inform Google's assessment. **Do not select every age group by default.** Select only age groups for whom BopBop is genuinely designed and tested. Mixed-audience intent is confirmed, but exact Play Console selections remain open. [Target audience and content](https://support.google.com/googleplay/android-developer/answer/9867159)

**Implication:** document audience evidence, age suitability by game, store assets and age-screen rationale; submit the content-rating questionnaire accurately. Do not claim a rating before questionnaire completion and rating result.

## Families Policy and child-directed services
Apps that include children in their declared target audience must comply with applicable Families Policy requirements. The policy covers age-appropriate content, personal and sensitive data, SDKs, ads/monetization and privacy. Child-directed apps may use only SDKs self-certified for use in child-directed services where required; mixed audiences that show ads to children/unknown-age users need compliant ad treatment and age-screening measures. BopBop MVP excludes ads, paid power-ups and monetization, so ad implementation is not planned. [Google Play Families Policies](https://support.google.com/googleplay/android-developer/answer/9893335)

**Implication:** create and approve a formal Families checklist before SDK selection or launch; audit every SDK and transitive dependency, data flow, content library and third-party service. Keep ads and monetization excluded unless separately reviewed.

## User-generated content and child safety
UGC policy applies to apps that enable or facilitate user-generated content, including multiplayer submissions. The app must require acceptance of applicable terms/policy before creating or uploading UGC, define prohibited behavior/content, and provide in-app reporting and blocking for users/content as applicable, with ongoing moderation. The developer remains responsible for moderation. [User-generated content](https://support.google.com/googleplay/android-developer/answer/9876937)

**Implication:** submission filtering before other players see content; report/block or hide controls; timely operational review; no unrestricted public profiles, feed or messaging; private rooms still require controls. Keep no public feed/chat/random matchmaking in MVP. Detailed implementation and response targets must be approved before launch.

## Privacy policy, Data safety and SDKs
Google Play requires a privacy-policy link on the store listing and within the app even when no personal or sensitive data is accessed and regardless of target audience. The URL must be active, public worldwide without login/geographic restriction, served securely, and the page must specifically explain collection, use and sharing. Data safety declarations must match actual app behavior and third-party SDK behavior. [Prepare your app for review](https://support.google.com/googleplay/android-developer/answer/9859455) · [User Data policy / Data safety](https://support.google.com/googleplay/android-developer/answer/10144311) · [SDK requirements](https://support.google.com/googleplay/android-developer/answer/13323374)

**Implication:** inventory app and SDK data flows, including AI vendors, analytics, crash tools, authentication and image upload; establish lawful basis, retention and deletion before answering Data safety. Do not add an SDK until its child-use eligibility, data practices, permissions and policy status are reviewed.

## Account deletion
If an app allows users to create an account, users must be able to request deletion of the account and associated data from within the app and through a web resource linked in Play Console. Deletion questions are part of the Data safety form. Policies include exceptions for legitimate retention, which must be explained. [Account deletion requirements](https://support.google.com/googleplay/android-developer/answer/13327111)

**Implication:** because registration is optional, design account deletion in-app and an accessible worldwide web request path; define deletion across backups, processors, moderation records and legal holds. Guest progress reset/deletion behavior also needs clear disclosure.

## Content rating
Developers must complete the Play Console content-rating questionnaire; ratings are assigned through the rating authority process based on answers. Material changes require reassessment. [Content ratings](https://support.google.com/googleplay/android-developer/answer/9859655)

**Implication:** rate all game modes, UGC, AI output and user interaction features honestly. No final rating is determined in Phase 0.

## Ads and monetization
Families requirements constrain advertising, cross-promotion, in-app purchase offers and other commercial content for child-targeted apps. Ads shown to children or users of unknown age require compliant Families self-certified ad SDKs and prohibited ad targeting/content controls. [Families Policies](https://support.google.com/googleplay/android-developer/answer/9893335)

**Implication:** no ads or monetization in MVP. Any later monetization is a separate product/legal decision and requires age-appropriate design, SDK approval and policy review.

## App access and reviewer instructions
Apps with access restrictions must provide an active demo account or other review instructions that allow reviewers to reach all functionality. [Prepare your app for review](https://support.google.com/googleplay/android-developer/answer/9859455)

**Implication:** provide reviewer instructions and safe test-room credentials; do not require reviewers to recruit participants or submit real private photos. Make all gated content reviewable without exposing real user data.

## Country and regional availability
Play Console lets developers select countries/regions for production distribution, and availability/pricing can vary by country. Changes to distributed countries and regions affect tracks according to Play Console release guidance. Distribution selection is not legal clearance. [Countries or regions distribution guidance](https://support.google.com/googleplay/android-developer/answer/7550024) · [Release preparation](https://support.google.com/googleplay/android-developer/answer/9859348)

**Implication:** worldwide is the intended ambition, not a guarantee or claim of compliance in every jurisdiction. Use a documented allowlist/exclusion decision based on legal review, supported languages, customer support, service availability, privacy transfers and sanctions/export restrictions.

## Testing and production access
Google offers internal, closed and open testing tracks. The requirement to run a closed test with at least 12 opted-in testers continuously for 14 days before applying for production access applies to qualifying **new personal developer accounts created after November 13, 2023**. It is not a universal requirement for every account type. Eligible accounts apply through Play Console and answer production-readiness questions. [Testing requirements for new personal accounts](https://support.google.com/googleplay/android-developer/answer/14151465) · [Testing tracks](https://support.google.com/googleplay/android-developer/answer/9845334)

## Not resolved by this policy review
Exact age bands, final content rating, Families checklist signoff, applicable legal duties by country, age assurance/consent, vendor and data-region selections, brand clearance and account-specific production access requirements remain open. Confirm current requirements in the actual developer account.
