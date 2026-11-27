part of '../moderation.dart';

// ---------- main word scan ----------

List<Flag> findFlags(String text, {bool typing = false}) {
  if (text.isEmpty) return [];
  final idx = _getIndex();
  final registry = getRegistry();
  // "sexy_girl": an underscore between two real words separates them; short fragments ("f_ck") stay masked words
  final toks = <_Tok>[];
  for (final t in _tokenize(text)) {
    final parts = t.raw.split('_');
    if (parts.length < 2 || parts.any((p) => _plain(fold(p)).length < 3 || _star.hasMatch(p))) {
      toks.add(t);
      continue;
    }
    var at = t.s;
    for (final p in parts) {
      final key = squash(fold(p));
      toks.add(_Tok(at, at + p.length, p, key, leet(key)));
      at += p.length + 1;
    }
  }
  final hits = <int, List<_Hit>>{};
  final claimed = <int>{};

  void record(int from, int to, LexEntry entry, [bool embedded = false]) {
    for (var i = from; i <= to; i++) {
      claimed.add(i);
    }
    (hits[from] ??= []).add(_Hit(entry, embedded, from, to));
  }

  // multi-token phrases and split-up words ("fu ck", "son of a bitch")
  for (var i = 0; i < toks.length; i++) {
    for (var n = 2; n <= 5 && i + n <= toks.length; n++) {
      final slice = toks.sublist(i, i + n);
      if (slice.any((t) => _star.hasMatch(t.key))) continue;
      // tokens must be separated by plain spacing only
      var gapOk = true;
      for (var j = 1; j < slice.length; j++) {
        if (!_gapRe.hasMatch(_slice(text, slice[j - 1].e, slice[j].s))) gapOk = false;
      }
      if (!gapOk) continue;
      final joined = slice.map((t) => t.key).join();
      final lj = leet(joined);
      final chain = slice.every((t) => _plain(t.key).length == 1) && n >= 3;
      final phrase = n >= 2 && slice.every((t) => _plain(t.key).isNotEmpty);
      final entries = [...?idx.exact[joined], if (lj != joined) ...?idx.exact[lj]];
      for (final e in entries) {
        if (e.contextual) continue;
        // joined fragments ("fu ck") need a short piece to avoid joining ordinary words that merely concatenate
        final shortPiece = slice.any((t) => _plain(t.key).length <= 2);
        final isPhrase = e.term.contains(' ');
        if (chain || (phrase && (isPhrase || (shortPiece && joined.length >= 4)))) {
          if (registry.allow.contains(joined)) continue;
          record(i, i + n - 1, e);
        }
      }
    }
  }

  for (var i = 0; i < toks.length; i++) {
    if (claimed.contains(i)) continue;
    for (final f in _lookup(idx, toks[i])) {
      record(i, i, f.entry, f.embedded);
    }
  }

  // single-letter chains separated by dots/stars ("f.u.c.k")
  final extra = <Flag>[];
  for (final m in _chainRe.allMatches(text)) {
    final letters = m[0]!.replaceAll(_nonLetter, '');
    final key = fold(letters);
    for (final k in <String>{key, leet(key)}) {
      for (final e in idx.exact[k] ?? const <LexEntry>[]) {
        if (e.contextual || k.length < 3) continue;
        extra.add(Flag(start: m.start, end: m.start + m[0]!.length, category: e.category, severity: e.severity, lang: e.lang, term: e.term, kind: 'word'));
      }
    }
  }

  final flags = <Flag>[];
  bool secondAt(int i, [int span = 3]) {
    for (var j = i - span < 0 ? 0 : i - span; j <= (i + span < toks.length - 1 ? i + span : toks.length - 1); j++) {
      if (j == i) continue;
      final k = toks[j].key.replaceAll(_quoteMarks, '');
      if (_SECOND_PERSON.contains(k) || _SECOND_PERSON.contains(k.replaceFirst(_reSuffix, ''))) return true;
    }
    return false;
  }

  bool sexCueAt(int i, [int span = 3]) {
    for (var j = i - span < 0 ? 0 : i - span; j <= (i + span < toks.length - 1 ? i + span : toks.length - 1); j++) {
      if (j != i && _SEX_CUES.contains(toks[j].key)) return true;
    }
    return false;
  }

  // clinical or demographic uses of plain "sex" ("same sex", "sex education", "sex and gender")
  bool sexExempt(int i) =>
      (i > 0 && _SEX_PREV.contains(toks[i - 1].key)) ||
      (i + 1 < toks.length && _SEX_NEXT.contains(toks[i + 1].key)) ||
      (i > 1 && toks[i - 1].key == 'and' && toks[i - 2].key == 'gender');

  final solid = <int>{};
  hits.forEach((from, arr) {
    for (final h in arr) {
      if (!h.entry.contextual) solid.add(from);
    }
  });

  bool sentenceHasSecond(int i) {
    // second-person within the same sentence
    var a = i;
    while (a > 0 && !_SENT_BREAK.hasMatch(_slice(text, toks[a - 1].e, toks[a].s))) {
      a--;
    }
    var b = i;
    while (b < toks.length - 1 && !_SENT_BREAK.hasMatch(_slice(text, toks[b].e, toks[b + 1].s))) {
      b++;
    }
    for (var j = a; j <= b; j++) {
      if (_SECOND_PERSON.contains(toks[j].key.replaceAll(_quoteMarks, ''))) return true;
    }
    return false;
  }

  bool quoted(int from, int to) {
    final pre = _slice(text, toks[from].s - 2 < 0 ? 0 : toks[from].s - 2, toks[from].s);
    final post = _slice(text, toks[to].e, toks[to].e + 2);
    return (_QUOTES.hasMatch(pre) && _QUOTES.hasMatch(post)) || (_preQuote.hasMatch(pre) && _postQuote.hasMatch(post));
  }

  bool metaBefore(int from) {
    for (var j = from - 4 < 0 ? 0 : from - 4; j < from; j++) {
      if (_META_CUES.contains(toks[j].key)) return true;
    }
    return false;
  }

  hits.forEach((from, arr) {
    final best = arr.reduce((a, b) => _rank(b.entry.severity) > _rank(a.entry.severity) ? b : a);
    final entry = best.entry;
    final to = best.to;
    var ok = true;
    if (entry.contextual) {
      ok = secondAt(from) || sexCueAt(from) || solid.any((s) => (s - from).abs() <= 2);
    }
    if (ok && entry.term == 'sex' && sexExempt(from)) ok = false;
    if (ok && (quoted(from, to) || metaBefore(from)) && !sentenceHasSecond(from)) ok = false;
    if (!ok) return;
    flags.add(Flag(start: toks[from].s, end: toks[to].e, category: entry.category, severity: entry.severity, lang: entry.lang, term: entry.term, kind: 'word'));
  });

  // letters split by punctuation inside one word ("fu(k", "sh<t"): only when a piece is 1-2 letters and the joined form is an unambiguous, non-contextual term
  for (final m in _symRe.allMatches(text)) {
    final pieces = m[0]!.split(_symSplit);
    if (!pieces.any((p) => p.length <= 2)) continue;
    final joined = squash(fold(pieces.join()));
    if (joined.length < 3 || registry.allow.contains(joined)) continue;
    for (final k in <String>{joined, leet(joined), squeeze3(joined)}) {
      for (final e in idx.exact[k] ?? const <LexEntry>[]) {
        if (e.contextual) continue;
        extra.add(Flag(start: m.start, end: m.start + m[0]!.length, category: e.category, severity: e.severity, lang: e.lang, term: e.term, kind: 'word'));
      }
    }
  }

  // Chinese, Japanese and Korean have no spaces, so their terms are matched inside runs of text
  final cjk = _cjk();
  for (final term in cjk.terms) {
    for (var at = text.indexOf(term); at != -1; at = text.indexOf(term, at + term.length)) {
      final e = cjk.first[term]!;
      extra.add(Flag(start: at, end: at + term.length, category: e.category, severity: e.severity, lang: e.lang, term: term, kind: 'word'));
    }
  }

  flags
    ..addAll(extra)
    ..addAll(_findThreats(text))
    ..addAll(_findPhrases(text));

  final maxEnd = text.length;
  final settled = typing
      ? flags.where((f) {
          if (f.end < maxEnd || f.kind == 'threat') return true;
          final w = _plain(fold(_slice(text, f.start, f.end)));
          for (final a in registry.allow) {
            if (a.length > w.length && a.startsWith(w)) return false;
          }
          return true;
        }).toList()
      : flags;

  return mergeFlags(settled);
}
