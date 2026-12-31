/**
 * Port of lib/features/games/content_safety.dart. The blocked terms and the
 * verdicts are checked against the Dart source by test/parity.test.js.
 * Heuristic only: it does not replace human or ML moderation.
 */
const blockedTerms = [
  'fuck', 'fucking', 'motherfucker', 'shit', 'bullshit', 'cunt', 'bitch',
  'asshole', 'bastard', 'dickhead', 'nigger', 'nigga', 'faggot', 'dyke',
  'kike', 'spic', 'chink', 'wetback', 'retard', 'rape', 'rapist', 'porn',
  'nude', 'nudes', 'blowjob', 'handjob', 'masturbate',
];
/** Terms that also appear across or inside ordinary words: "this picture", "finish it", "a bit chilly", "grape". */
const ambiguousTerms = ['shit', 'cunt', 'dyke', 'kike', 'spic', 'chink', 'retard', 'rape', 'rapist', 'porn', 'nude', 'nudes', 'bitch'];
const innocentParts = /grape|scrape|drape|trapez|parapet|rapeseed|therapist|therapeu|spic(?=[aeiouy])|scunthorpe|retardant/g;
const maxLength = 140;
const personalInfo = [
  /\b[\w.+-]+@[\w.-]+\.[a-z]{2,}\b/i,
  /\b(?:\+?\d[\d ().-]{8,}\d)\b/,
  /\b\d{13,19}\b/,
  /\b\d{1,6}\s+\w+(?:\s+\w+){0,3}\s+(street|st|road|rd|avenue|ave|lane|ln|drive|dr)\b/i,
  /\b(?:\d{1,3}\.){3}\d{1,3}\b/,
];

const normalize = (value) => value
  .toLowerCase()
  .replace(/[\u200B-\u200F\uFEFF]/g, '')
  .replace(/0/g, 'o').replace(/1/g, 'i').replace(/3/g, 'e')
  .replace(/4/g, 'a').replace(/5/g, 's').replace(/7/g, 't')
  .replace(/[^a-z0-9]+/g, '');

/** Finds a term inside one word, or spelled out by whole words: "sh it", "s h i t". */
function containsAmbiguous(words, term) {
  if (words.some((word) => word.replace(innocentParts, ' ').includes(term))) return true;
  return words.some((_, start) => {
    let joined = '';
    for (let i = start; i < words.length && joined.length < term.length; i += 1) joined += words[i];
    return joined === term;
  });
}

/** Returns null when accepted, otherwise a reason code. */
function rejectionReason(input) {
  if (typeof input !== 'string') return 'invalid_text';
  const value = input.trim();
  if (value.length === 0) return 'empty_text';
  if (value.length > maxLength) return 'text_too_long';
  return contentReason(value);
}

function contentReason(value) {
  const normalized = normalize(value);
  if (personalInfo.some((pattern) => pattern.test(value))) return 'personal_info';
  if (/(kill|hurt|attack|shoot|stab|beat)(you|them|him|her|people|someone)/.test(normalized)
      || /(iwill|iamgoingto|lets)(kill|hurt|attack|shoot|stab)/.test(normalized)) return 'threat';
  if (/\b(you are|youre|your|go)\s+(an?\s+)?(idiot|loser|worthless|pathetic|stupid)\b/.test(value.toLowerCase())) return 'harassment';
  const words = value.split(/\s+/).map(normalize).filter(Boolean);
  if (blockedTerms.some((term) => new RegExp(`\\b${term}\\b`, 'i').test(value)
      || (ambiguousTerms.includes(term) ? containsAmbiguous(words, term) : normalized.includes(term)))) return 'blocked_language';
  return null;
}

// ---- Online only: text here reaches other people's devices. ----

/** Direction overrides and invisible characters. Joiners stay: emoji and several scripts need them. */
const hidden = /[\u200B\u200E\u200F\u061C\u202A-\u202E\u2060-\u2069\uFEFF]/g;
const cleanText = (value) => value.replace(hidden, '').trim();
const hasVisibleText = (value) => /[^\p{C}\p{Z}\p{M}\u115F\u1160\u3164\uFFA0\u2800]/u.test(value);

const lookalikes = { а: 'a', е: 'e', о: 'o', р: 'p', с: 'c', у: 'y', х: 'x', і: 'i', ѕ: 's', ԁ: 'd', к: 'k', ı: 'i' };
const digitZeros = [0x660, 0x6F0, 0x7C0, 0x966, 0x9E6, 0xA66, 0xAE6, 0xB66, 0xBE6, 0xC66, 0xCE6, 0xD66, 0xE50, 0xED0, 0xF20, 0x1040, 0x17E0];
/** Undoes styled letters, accents, lookalike letters and non-Latin digits, for comparison only. */
const canonical = (value) => value.normalize('NFKD').replace(/[\p{M}\u200C\u200D]/gu, '').toLowerCase()
  .replace(/[а-яѕіԁı]/g, (c) => lookalikes[c] ?? c)
  .replace(/\p{Nd}/gu, (c) => {
    const zero = digitZeros.find((start) => c.codePointAt(0) >= start && c.codePointAt(0) < start + 10);
    return zero === undefined ? c : String(c.codePointAt(0) - zero);
  });

const links = /https?:|\bwww\.|\b[a-z0-9-]+\.(?:com|net|org|io|gg|co|app|xyz|link|ly|tv|site)\b|\bt\.me\b/;
const contacts = /(?:^|[^\p{L}\p{N}])@\s?[\w.]{3,}|\b[\w.]{3,}\s*(?:\(at\)|\[at\]|\sat\s)\s*\w+\s*(?:\(dot\)|\[dot\]|\sdot\s)\s*(?:com|net|org|co|io|me|uk|pk|in)\b/u;

/** The full check for cleaned text that other players will see. Null when accepted. */
function onlineRejectionReason(value) {
  if (typeof value === 'string' && value && !hasVisibleText(value)) return 'empty_text';
  const reason = rejectionReason(value);
  if (reason) return reason;
  if (/[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/.test(value) || /\p{M}{5,}/u.test(value)) return 'invalid_text';
  const plain = canonical(value);
  if (links.test(plain)) return 'link_not_allowed';
  if (contacts.test(plain)) return 'personal_info';
  return contentReason(plain);
}

module.exports = { blockedTerms, canonical, cleanText, onlineRejectionReason, rejectionReason };
