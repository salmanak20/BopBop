# Child safety and privacy assessment

**Status:** engineering assessment, 2026-12-31. It is not legal advice, and it does not claim compliance with any law or Google Play policy. Policy pages were read on 2026-12-31 and change often: read them again before submitting.

**Result: online play is not ready for children or for release.** The offline build sends no data and cannot reach the internet, so it raises far fewer questions, but its Play listing still needs the owner decisions below.

## Audience: all ages

**Decided by the owner on 2026-12-31: the first release is for all ages, children included.** Google Play's [Families policy][fam] therefore applies to every build, including the offline one. The decision does not choose Google's age groups, set a content rating or approve online play for children.

Google says to select an age group [only if the app is truly designed for it][aud], not just to make it available to everyone. Its guidance, compared with BopBop today:

| Google's age group | What the guidance says | BopBop today |
|---|---|---|
| 5 and under | Limited reliance on text; typing is a warning sign | **Does not fit.** Every game needs reading, and most need typing. |
| 6–8 | Suits early readers, with limited reliance on text | **Does not fit yet.** It would need picture or spoken play, and testing with children. |
| 9–12 | Creative play fits, with limited, supervised sharing. Direct interaction between users is a warning sign. | Offline looks plausible, but has not been tested with children. **Online play conflicts with the warning.** |
| 13–15, 16–17, 18 and over | Not compared in detail | Offline looks plausible |

**Decided by the owner on 2026-12-31: declare 9–12, 13–15, 16–17, and 18 and over** for the offline release. The two youngest groups are left out, though families can still play together with younger children. This does not set the content rating, which comes from Google's questionnaire.

**Before submitting:** try the app with children aged 9–12, with their parents' agreement. Nobody of that age has tested it yet, and Google expects an app to be designed for every group it declares.

The prompts and choices written for the four games were read for this decision. They are mild: no violence, profanity, romance, or jokes about people. Text that players type themselves is not covered by that.

## 1. Verified implementation

Checked in code and by tests on local emulators.

| Area | What exists |
|---|---|
| Data collected offline | None leaves the device |
| Data collected online | Opaque guest ID, nickname, answers, votes, reports, blocks, last-seen time. No name, email, age, contacts, location, photos, advertising or analytics. |
| Contact between players | Private rooms by code only. No public list, search, matching, profiles or free chat. |
| Safety reminder | Shown above both ways into a room, before anything can be sent |
| Text filter | Refuses a short list of English terms, some threats, email addresses, phone numbers in many scripts, links and @handles. Sees through styled, accented and lookalike letters. |
| Nicknames | Must be visible and distinct from others in the room. Names that suggest staff are refused. |
| Reporting | Any shown answer or nickname, with six reasons. The server copies the evidence itself. The reported player is not told. |
| Blocking | Keeps both players out of each other's rooms, without saying why |
| Host control | Removes a player, who cannot return to that room |
| Moderator actions | Dismiss, remove an answer, replace a nickname, suspend up to 30 days. Decisions are recorded and cannot be edited. A moderator cannot decide a report they are part of. |
| Moderator access | Only through a server-set claim on a registered account, with a second factor required outside the emulator. No client can grant it. |
| Deletion | "Delete online data" in the app removes the account and its shared content |
| Device backup | Off, so a guest's sign-in is not copied to cloud backups |

## 2. The text filter is not enough

It does not make the app safe, and must never be described that way. It knows a few English words. It does not understand other languages, context, insinuation, bullying without swear words, grooming, or most spellings designed to get past it. It also makes mistakes: "I beat you at chess" is refused as a threat.

Phase 5 fixed one class of mistake: it refused "grapes", "spicy", "this picture" and "finish it". Phase 8 did the same for "therapist" and "a bit chilly". Mistakes remain, such as "what a skill you have" and "an upbeat hermit crab", refused as threats. The filter is not reliable.

**Recommended approach, in layers:**

1. **Reduce free text for children.** Offer answer cards to pick from, and turn typing off by default for children or unknown ages. This is the strongest single measure.
2. **Automatic screening** of nicknames and answers in every supported language, before other players see them. It means sending text to a provider, so it needs a privacy review.
3. **People** who review reports, with a target of minutes to hours for threats and child safety.
4. **Launch language by language.** Only open online play where screening and reviewers cover the language.

## 3. Google Play requirements

"Gap" means the code or materials do not do this yet. The last column shows what must be decided.

| Requirement | Source | State | Needed |
|---|---|---|---|
| Declare target age groups accurately, choosing several only if designed for all of them | [Families][fam] | Groups decided: 9–12 and older. Not yet declared, and not tested with children. | Try it with children aged 9–12 |
| Reminder to be safe online before children exchange free text | [Families][fam] | Implemented | Wording review |
| A way for adults to manage social features for children, such as turning them off | [Families][fam] | **Gap** | Product design |
| Adult action before features that let children exchange personal information | [Families][fam] | **Gap.** Answers are free text, so this may apply. | Policy review |
| Apps mainly for chatting with strangers or anonymously must not target children | [Families][fam] | Private code-only rooms with nicknames; how Google would class this is unknown | Policy review |
| For mixed audiences, only use SDKs approved for child-directed services, unless behind a neutral age screen | [Families][fam] | **Unknown** for the Firebase SDKs used. The offline app no longer contains them. | Only for online play: confirmation in Google's terms |
| Do not send advertising ID or hardware identifiers from children or unknown ages | [Families data practices][data] | See the [Android section](../phases/phase-5/README.md#android) for permissions in the built app | Data safety review |
| Users accept terms before creating content | [User-generated content][ugc] | **Gap.** No terms exist. | Owner and legal text |
| Terms define and forbid objectionable content | [User-generated content][ugc] | **Gap** | Same |
| Effective, ongoing moderation, with reporting and blocking in the app | [User-generated content][ugc] | Tools partly built; no one operates them | Staffing |
| Delete the account in the app **and** through a web link | [Account deletion][del] | In-app done. **No web page.** Whether a guest identity counts as an "app account" is not stated. | Web page; policy review |
| Published child-safety standards and a contact | [Child safety standards][csae] | Required for social, dating, and anonymous or random chat apps. May not apply to a game. | Policy review; recommended anyway |
| Privacy policy | [Families][fam] | [Draft](../releases/PRIVACY_POLICY_DRAFT.md) for the offline app only. **Gap** for online play. | Owner details and legal review |

## 4. Legal review needed

These are questions for a qualified lawyer, not conclusions.

| Topic | Facts for the review |
|---|---|
| United States, COPPA | The amended rule's changes [fully took effect on April 22, 2026][ftc]. It covers persistent identifiers and requires a [written retention policy][coppa], and personal information may not be kept indefinitely. BopBop creates a persistent guest ID and accepts free text. |
| European Union, GDPR | [Article 8][gdpr] covers children's consent for online services. Age limits vary by country. Which legal basis applies is open. |
| United Kingdom, Children's Code | Applies to services [likely to be accessed by children][ico], including games, whether or not they are aimed at children. It expects high-privacy defaults and an impact assessment. |
| Other launch countries | "Worldwide" includes many further children's, privacy and online-safety laws. No country has been reviewed. |
| International transfers | [Firebase Authentication runs only from US data centers][fire], whatever database region is chosen. It keeps logged IP addresses for a few weeks. |
| Age checks | Any age screen collects or infers age, and may trigger duties once a child is known. |

## 5. Product decisions required

1. ~~Who is BopBop for?~~ All ages, declared on Google Play as 9–12 and older. Decided 2026-12-31.
2. Will children get online play at all? If so, with free text, or answer cards only?
3. How do adults switch online play on or off?
4. How long are reports, moderation decisions, audit events and inactive guests kept? Today: indefinitely, which is itself a legal risk.
5. Who moderates, in which languages and hours, and how fast?
6. How does a suspended player appeal?
7. Which countries come first?

**Recommendation:** release the offline games first. Keep online play off until 1–6 are settled, then open it to adults and older teenagers in one or two languages. Because children use the same app, that needs a neutral age screen, and children should not get online play until adult controls exist.

## 6. Missing technical controls

| Control | Status |
|---|---|
| Neutral age screen, adult controls, terms acceptance | Not built: each depends on a decision above |
| Moderator screen | Not built. Reports can be listed and decided only through server calls. |
| Lifting a suspension early, and appeals | Not built |
| Repeat-offender history for moderators | Not built. A moderator sees one report at a time. |
| Seeing and undoing blocks | The server supports undoing; no screen exists |
| Retention clean-up for reports, audit events and inactive guests | Not built: periods undecided |
| Data access and export requests | Not built |
| Stopping a suspended guest from returning | **Not possible with anonymous accounts alone.** Firebase limits sign-ups to [100 per hour per IP address][limits], and App Check raises the effort. Tracking devices would be stronger but is a poor fit for children's privacy. |

False reports do little harm, because a report never acts by itself. Reporters are limited to 20 reports a day and one per item.

## 7. Operating moderation

Before anyone moderates: a named owner, trained reviewers with cover for absence, response targets by severity, an escalation path for threats and child exploitation including reporting to the authorities, written decisions, appeals, reviewer welfare, and a monthly check of who holds access. No moderator account has been created.

[aud]: https://support.google.com/googleplay/android-developer/answer/9867159
[fam]: https://support.google.com/googleplay/android-developer/answer/9893335
[data]: https://support.google.com/googleplay/android-developer/answer/11043825
[ugc]: https://support.google.com/googleplay/android-developer/answer/9876937
[del]: https://support.google.com/googleplay/android-developer/answer/13327111
[csae]: https://support.google.com/googleplay/android-developer/answer/14747720
[ftc]: https://www.ftc.gov/news-events/news/press-releases/2026/12/ftc-warns-four-companies-about-compliance-childrens-privacy-law
[coppa]: https://www.federalregister.gov/documents/2025/04/22/2025-05904/childrens-online-privacy-protection-rule
[gdpr]: https://eur-lex.europa.eu/eli/reg/2016/679/oj
[ico]: https://ico.org.uk/for-organisations/uk-gdpr-guidance-and-resources/childrens-information/childrens-code-guidance-and-resources/introduction-to-the-childrens-code/
[fire]: https://firebase.google.com/support/privacy
[limits]: https://firebase.google.com/docs/auth/limits
