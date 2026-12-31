// UNIT: checks that apply only online, where text reaches other devices.
const assert = require('node:assert/strict');
const test = require('node:test');
const { cleanText, onlineRejectionReason } = require('../src/content_safety');
const { aliasKey, aliasOf } = require('../src/store');
const { floodGuard } = require('../src/flood_guard');

const verdict = (text) => onlineRejectionReason(cleanText(text));

test('ordinary text in many scripts is accepted', () => {
  for (const text of ['naïve café', 'سلام دوستو', 'Привет, как дела', '你好', 'नमस्ते दोस्त', '👨‍👩‍👧 family', 'add 2 at once',
    'e.g. cats', '5 @ 3', 'yes.me too', 'I looked at the dot on it']) assert.equal(verdict(text), null, text);
});

test('links and contact details are refused, including common disguises', () => {
  for (const text of ['www.example.com', 'https://evil.example/x', 'discord.gg/abc', 'T.ME/someone']) assert.equal(verdict(text), 'link_not_allowed', text);
  for (const text of ['add @kid_2012 on snap', 'name at gmail dot com', 'call ٠٣٠٠١٢٣٤٥٦٧', 'call ۰۳۰۰۱۲۳۴۵۶۷', 'call ０３００１２３４５６７']) assert.equal(verdict(text), 'personal_info', text);
});

test('styled, accented and lookalike letters do not hide blocked words', () => {
  for (const text of ['ｆｕｃｋ', 'fück off', 'fu\u0441k', '𝐟𝐮𝐜𝐤', 'fu\u200Bck', 'ﷺ'.repeat(130) + 'ｆｕｃｋ']) assert.equal(verdict(text), 'blocked_language', text);
});

test('invisible and disruptive text is refused or cleaned', () => {
  for (const text of ['\u200B', '\u3164', '\u2800', ' \u00A0 ']) assert.equal(verdict(text), 'empty_text');
  assert.equal(verdict(`a${'\u0301'.repeat(9)}`), 'invalid_text');
  assert.equal(cleanText('\u202Eevil\u202C '), 'evil');
});

test('nicknames cannot be invisible, imitate another player or claim to be staff', () => {
  for (const alias of ['\u200B', '...', '', '\u202E']) assert.throws(() => aliasOf(alias), /invalid_alias/, JSON.stringify(alias));
  for (const alias of ['Moderator', 'BopBop Team', 'ＡＤＭＩＮ', 'support', '\u3164', '@handle_1', 'my.site.com']) assert.throws(() => aliasOf(alias), /alias_not_allowed/, alias);
  for (const twin of ['sam', 'SAM', 'S a m', 'Sаm', 'Sám']) assert.equal(aliasKey(twin), aliasKey('Sam'), twin);
  for (const alias of ['Sam', 'علی', '小明', '🐧', 'Modesty']) assert.equal(aliasOf(alias), alias);
});

test('the flood guard counts per identity and starts again after its window', () => {
  const wait = floodGuard({ max: 2, windowMs: 1000 });
  assert.deepEqual([wait('a', 0), wait('a', 1), wait('a', 400)], [0, 0, 600]);
  assert.equal(wait('b', 400), 0);
  assert.equal(wait('a', 1000), 0);
});
