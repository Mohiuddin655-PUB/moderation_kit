part of '../moderation.dart';

// ---------- real names that are also bad words: the rule ----------

/// [flags] without those on a word of [text] that is someone's name there. [identifier]: [text] is a name field.
/// [typing]: a strict one still being written waits for what follows it (a surname).
List<Flag> _withoutNames(String text, List<Flag> flags, {bool identifier = false, bool typing = false}) {
  if (flags.isEmpty) return flags;
  final words = _NAME_WORD.allMatches(text).toList();
  final named = <Flag, int>{};
  for (final flag in flags) {
    if (flag.kind != 'word') continue;
    final at = words.indexWhere((w) => w.start <= flag.start && flag.start < w.end);
    if (at < 0 || !_NAMES.containsKey(words[at][0]!.toLowerCase())) continue;
    final word = words[at];
    if (flag.end > word.end && !_POSSESSIVE.hasMatch(text.substring(word.end, flag.end))) continue;
    named[flag] = at;
  }
  if (named.isEmpty) return flags;
  final others = flags.where((f) => !named.containsKey(f)).toList();
  return [
    for (final flag in flags)
      if (named[flag] == null || !_isName(text, words, named[flag]!, others, identifier: identifier, typing: typing)) flag,
  ];
}

bool _isName(String text, List<RegExpMatch> words, int at, List<Flag> others, {required bool identifier, required bool typing}) {
  final word = words[at];
  final rule = _NAMES[word[0]!.toLowerCase()]!;
  bool sameSentence(int start, int end) => !_SENTENCE_END.hasMatch(text.substring(start, end));

  // Beside a bad word it is one too ("randi saali", "fuck you hui").
  final from = words[at < 2 ? 0 : at - 2].start;
  final to = words[at + 2 < words.length ? at + 2 : words.length - 1].end;
  for (final other in others) {
    if (other.end <= from || other.start >= to) continue;
    if (other.start < word.end && word.start < other.end) continue;
    final (start, end) = other.end <= word.start ? (other.end, word.start) : (word.end, other.start);
    if (start <= end && sameSentence(start, end) && _NAME_WORD.allMatches(text.substring(start, end)).length <= 1) return false;
  }

  final before = <String>[];
  for (var i = at - 1; i >= 0 && before.length < 4 && sameSentence(words[i].end, words[i + 1].start); i--) {
    before.insert(0, fold(words[i][0]!));
  }
  final opens = at == before.length || !sameSentence(words[at - before.length - 1].end, words[at - before.length].start);
  var next = at + 1;
  final possessive = next < words.length && _POSSESSIVE.hasMatch(text.substring(word.end, words[next].end));
  if (possessive) next++;
  final following = next < words.length && sameSentence(word.end, words[next].start) ? words[next][0]! : '';
  final after = fold(following);

  if (before.isNotEmpty && (rule.before.contains(before.last) || (rule.beforeStem?.hasMatch(before.last) ?? false))) return false;
  if (after.isNotEmpty && (rule.after.contains(after) || (rule.afterStem?.hasMatch(after) ?? false))) return false;
  final said = before.join(' ');
  if (rule.direct && opens && _DIRECT.contains(said)) return false;

  bool follows(List<String> cues) => cues.any((cue) => said == cue || said.endsWith(' $cue'));
  final capitalised = _CAPITALISED.hasMatch(word[0]!);
  return switch (rule.use) {
    _NameUse.open => true,
    _NameUse.capital => capitalised || (identifier && words.length > 1) || follows(_INTRODUCED) || follows(_GREETED) || _HONOURED.contains(after),
    _NameUse.cued => follows(const ['name is']) || (capitalised && follows(_GREETED_CUED)),
    _NameUse.strict =>
      capitalised &&
          (identifier ||
              possessive ||
              follows(_INTRODUCED) ||
              follows(_GREETED) ||
              _CAPITALISED.hasMatch(following) ||
              (typing && _SURNAME_COMING.hasMatch(text.substring(word.end)))),
  };
}
