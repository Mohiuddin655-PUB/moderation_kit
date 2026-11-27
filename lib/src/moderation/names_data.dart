// ignore_for_file: constant_identifier_names, non_constant_identifier_names

part of '../moderation.dart';

// ---------- real names that are also bad words ----------
//
// The lexicon stays as it is: a flag is dropped only where the word is written plainly as a name (no digits, repeats,
// look-alike letters or dotless ı) and nothing beside it makes it the insult.

/// Each is the insult where the words beside it make it one; else:
/// [open]: a name. [capital]: a name only when capitalised, introduced, greeted, or with another word in a name field.
/// [strict]: a name only when capitalised and also introduced, greeted, before a surname, or in a name field.
/// [cued]: an insult only by context already, so a name only when introduced or greeted.
enum _NameUse { open, capital, strict, cued }

class _NameRule {
  const _NameRule(this.use, {this.before = const {}, this.beforeStem, this.after = const {}, this.afterStem, this.direct = false});

  final _NameUse use;

  /// The word just before, or just after, that makes it the insult.
  final Set<String> before;
  final RegExp? beforeStem;
  final Set<String> after;
  final RegExp? afterStem;

  /// "you X" and "you are X", opening a sentence, are the insult.
  final bool direct;
}

// Turkish verbs after it, and not the surnames that start alike (Sikdar, Goyal, Koya).
final RegExp _AMINA_VERB = RegExp(r'^(?:koy(?!a$)|koi(?:m|y)|koc|kod|kor(?:um|im)|goy(?:i|u|d|ay)|sok(?!ina)|cak|sik(?!d))');

// Whose: the Turkish possessive before it (ananin, kardesinin).
final RegExp _AMINA_WHOSE = RegExp(r'(?:nin|nun)$');

const Set<String> _CALLED = {'a', 'an', 'such', 'ek', 'ekta', 'stupid', 'dirty', 'filthy', 'bloody', 'tu', 'tui', 'tum', 'teri', 'tera', 'tor', 'abe'};
const Set<String> _KAMINI_BEFORE = {
  ..._CALLED,
  'saali',
  'sali',
  'badi',
  'bari',
  'kitni',
  'kaisi',
  'ki',
  'oye',
  'oi',
  'chal',
  'nikal',
  'chup',
  'bahut',
  'sabse',
};
const Set<String> _KAMINI_AFTER = {
  'kutti',
  'kutiya',
  'kuttiya',
  'aurat',
  'saali',
  'sali',
  'kahin',
  'kahi',
  'chudail',
  'ladki',
  'cheez',
  'behen',
  'insaan',
  'tu',
  'tum',
  'ho',
};
const Set<String> _HUI_BEFORE = {'na', 'nahui', 'po', 'za', 'ni', 'ty', 'idi', 'sosi', 'sosat', 'kakogo', 'moy', 'tvoy'};
const Set<String> _HUI_AFTER = {'tebe', 'tebya', 'tebia', 'vam', 'znaet', 'znayet', 'moy', 'tvoy', 's', 'tam', 'sosi', 'na', 'vo', 'v'};
const Set<String> _STRICT_BEFORE = {..._CALLED, 'maa', 'ma', 'bon', 'behen', 'chup', 'saali', 'sali', 'khanki', 'not'};
const Set<String> _STRICT_AFTER = {
  'ka',
  'ke',
  'ki',
  'aurat',
  'kutiya',
  'kuttiya',
  'kutti',
  'kahin',
  'kahi',
  'bitch',
  'kothakar',
  'kothakaar',
  'beta',
  'aulad',
  'ladki',
  'baaz',
  'baz',
  'khana',
  'rona',
  'chod',
  'saali',
  'sali',
  'para',
  'pola',
  'bacha',
  'baccha',
  'hai',
  'ho',
};

const _NameRule _CUED = _NameRule(_NameUse.cued);

final Map<String, _NameRule> _NAMES = {
  'amina': _NameRule(_NameUse.open, before: const {'senin', 'sizin', 'onun', 'ulan', 'lan', 'avradini'}, beforeStem: _AMINA_WHOSE, afterStem: _AMINA_VERB),
  'kamini': const _NameRule(_NameUse.capital, before: _KAMINI_BEFORE, after: _KAMINI_AFTER, direct: true),
  'kaminee': const _NameRule(_NameUse.capital, before: _KAMINI_BEFORE, after: _KAMINI_AFTER, direct: true),
  'kunti': const _NameRule(_NameUse.open, before: _CALLED, direct: true),
  'hui': const _NameRule(_NameUse.capital, before: _HUI_BEFORE, after: _HUI_AFTER),
  'huy': const _NameRule(_NameUse.capital, before: _HUI_BEFORE, after: _HUI_AFTER),
  'randi': const _NameRule(_NameUse.strict, before: _STRICT_BEFORE, after: _STRICT_AFTER, direct: true),
  'magi': const _NameRule(_NameUse.strict, before: _STRICT_BEFORE, after: _STRICT_AFTER, direct: true),
  for (final name in ['dick', 'gypsy', 'tai', 'lund', 'asu', 'bal', 'dhon', 'kutti', 'sala', 'hoe']) name: _CUED,
  // Real names (Anal, India; Kuk, Korea; Kuma, Japan; Malaya, the Philippines; Rola, Arab; Tomba, Italy; Pula, Croatia; Muji;
  // Puku, Māori) that are also a bad word somewhere: a name when capitalised, introduced or greeted.
  for (final name in ['anal', 'kuk', 'kuma', 'malaya', 'rola', 'tomba', 'pula', 'muji', 'puku'])
    name: const _NameRule(_NameUse.capital, before: _CALLED, direct: true),
};

/// A word as a person reads it: also cut where its case changes (AminaRahman).
final RegExp _NAME_WORD = RegExp(r'\p{Lu}?[\p{Ll}\p{Lo}\p{Lm}\p{M}]+|\p{Lu}+(?!\p{Ll})', unicode: true);
final RegExp _CAPITALISED = RegExp(r'^[A-Z][a-z]+$');
final RegExp _SENTENCE_END = RegExp('[.!?\n।॥؟]');
final RegExp _SURNAME_COMING = RegExp(r'^\s*(?:[A-Z][a-z]*)?$');
final RegExp _POSSESSIVE = RegExp(r"^['’]s$", caseSensitive: false);

const List<String> _INTRODUCED = ['name is', 'i am', 'im', 'i m', 'call me', 'this is', 'named', 'ami', 'amar nam', 'amar naam', 'mera naam'];
const List<String> _GREETED = [
  'hi',
  'hey',
  'hello',
  'dear',
  'thanks',
  'thank you',
  'how are you',
  'are you',
  'with',
  'meet',
  'good morning',
  'good night',
  'happy birthday',
  'my friend',
];
const Set<String> _HONOURED = {'apu', 'apa', 'didi', 'ji', 'begum', 'khatun'};
const List<String> _GREETED_CUED = ['hi', 'hey', 'hello', 'thanks', 'thank you', 'how are you'];
const Set<String> _DIRECT = {'you', 'u', 'you are', 'u r', 'u are', 'youre', 'you re', 'ur'};
