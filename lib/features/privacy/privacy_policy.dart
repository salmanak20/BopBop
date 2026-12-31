/// The offline app's privacy policy. The same text is published on the web from
/// docs/releases/PRIVACY_POLICY_DRAFT.md, and a test keeps the two equal.
///
/// Fill these in before release. While any value is still in square brackets,
/// the app marks the policy as a draft.
const _date = '[DATE]';
const _developer = '[DEVELOPER NAME]';
const _email = '[PRIVACY OR SUPPORT EMAIL]';
const _emailsKept = '[PERIOD]';
const _address = '[POSTAL ADDRESS]';

bool get privacyPolicyIsDraft => [
  _date,
  _developer,
  _email,
  _emailsKept,
  _address,
].any((value) => value.startsWith('['));

/// Null until the owner fills in the address above.
const supportEmail = _email == '[PRIVACY OR SUPPORT EMAIL]' ? null : _email;

const privacyPolicyDate = 'Effective date: $_date';

class PolicySection {
  const PolicySection(this.title, this.paragraphs);

  /// Null for the introduction.
  final String? title;
  final List<String> paragraphs;
}

const privacyPolicy = [
  PolicySection(null, [
    'BopBop is a set of comedy games made by $_developer (“we”). You can play alone or by passing one device around.',
  ]),
  PolicySection('The short version', [
    'BopBop works offline. It does not collect your personal information, and it does not send anything you type to us or to anyone else. There are no accounts, no ads and no tracking.',
  ]),
  PolicySection('What stays on your device', [
    'While you play. The nicknames and answers you type are kept in the device’s memory for that game only. So are votes, scores, and any answer a player reports during a game. The app does not save them, and they are gone when the game or the app closes.',
    'Between games. The app saves two settings on your device:',
    '• whether you have finished the introduction',
    '• whether you chose the light, dark or device color setting',
    'We cannot see any of this.',
  ]),
  PolicySection('What we collect and share', [
    'Nothing. The app does not ask for internet access, so it cannot send us information. It does not use your location, camera, microphone, contacts, photos or advertising ID. It contains no advertising or analytics tools. Because we do not receive your information, we do not sell it or share it.',
  ]),
  PolicySection('Things outside the app', [
    '• Google Play provides the download and handles information under Google’s privacy policy (policies.google.com/privacy). Google may show us general statistics and crash reports, depending on your device settings. We use them only to fix and improve the app.',
    '• Your keyboard may be made by another company, with its own privacy policy.',
    '• If you copy text, or use the choices Android shows for selected text, such as Share, the app you pick receives that text.',
    '• If you email us, we receive your email address and what you write. We use them only to reply to you and to fix problems. We delete them after $_emailsKept.',
  ]),
  PolicySection('Children', [
    'BopBop is for ages 9 and older, and children may play it. We do not knowingly collect personal information from children, and the app has no chat, no online play and no links to social media.',
    'We suggest using a made-up nickname. Parents and guardians who have a question, or think a child has emailed us personal information, can contact us and we will delete it.',
  ]),
  PolicySection('Keeping and deleting information', [
    'The two saved settings stay until you clear the app’s data in your device settings or uninstall BopBop. The app does not include them in device backups. We hold no copy, so there is nothing for us to delete.',
  ]),
  PolicySection('Security', [
    'The information stays on your device, in storage that Android keeps private to the app.',
  ]),
  PolicySection('Your rights', [
    'Depending on where you live, you may have rights to see, correct or delete personal information, and to complain to a data protection authority. We hold none from the app itself. For an email you sent us, use the contact below.',
  ]),
  PolicySection('Changes', [
    'If the app starts to handle information differently, we will update this policy and its date before that version is released. If the change matters to you, we will also tell you in the app.',
  ]),
  PolicySection('Contact', [_developer, 'Email: $_email', _address]),
];
