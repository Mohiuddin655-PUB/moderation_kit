// ignore_for_file: non_constant_identifier_names

part of '../moderation.dart';

class _Tok {
  _Tok(this.s, this.e, this.raw, this.key, this.lk);
  final int s;
  final int e;
  final String raw;
  final String key;
  final String lk;
}

final RegExp _TOKEN = RegExp("[\\p{L}\\p{M}\\p{N}@\$!+*#%€_'’­​-‍⁠﻿]+", unicode: true);
final RegExp _leadRe = RegExp(r"^[!+#%'’_]+");
final RegExp _trailRe = RegExp(r"[!+#%'’_]+$");
final RegExp _starUnderscore = RegExp(r'[*_]');
final RegExp _star = RegExp(r'[*]');

List<_Tok> _tokenize(String text) {
  final toks = <_Tok>[];
  for (final m in _TOKEN.allMatches(text)) {
    var raw = m[0]!;
    var s = m.start;
    final lead = _leadRe.firstMatch(raw)?[0]!.length ?? 0;
    final trail = _trailRe.firstMatch(raw)?[0]!.length ?? 0;
    if (lead + trail >= raw.length) continue;
    raw = raw.substring(lead, raw.length - trail);
    s += lead;
    if (!_letterRe.hasMatch(raw.replaceAll(_starUnderscore, ''))) continue;
    final key = squash(fold(raw));
    toks.add(_Tok(s, s + raw.length, raw, key, leet(key)));
  }
  return toks;
}

final RegExp _nonLetter = RegExp(r'[^\p{L}]', unicode: true);
String _plain(String k) => k.replaceAll(_nonLetter, '');

class _Hit {
  _Hit(this.entry, this.embedded, [this.from = 0, this.to = 0]);
  final LexEntry entry;
  final bool embedded;
  final int from;
  final int to;
}

final RegExp _SENT_BREAK = RegExp('[.!?\n।॥؟]');
final RegExp _QUOTES = RegExp('["“”«»„‟「」『』]');
final RegExp _gapRe = RegExp(r'^[ \t\-_.]*$');
final RegExp _chainRe = RegExp(r'(?<![\p{L}\p{N}])(?:\p{L}[\s.\-_*,|/\\]+){2,}\p{L}(?![\p{L}\p{N}])', unicode: true);
final RegExp _symRe = RegExp(r'(?<![\p{L}\p{N}])[\p{L}\p{N}]+(?:[<({\[|^~`\\/.,;:=][\p{L}\p{N}]+){1,3}(?![\p{L}\p{N}])', unicode: true);
final RegExp _symSplit = RegExp(r'[<({\[|^~`\\/.,;:=]');
final RegExp _quoteMarks = RegExp(r"['’]");
final RegExp _reSuffix = RegExp(r'(re|s)$');
final RegExp _preQuote = RegExp(r"['‘’]$");
final RegExp _postQuote = RegExp(r"^['’]");
