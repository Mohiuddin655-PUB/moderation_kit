// ignore_for_file: non_constant_identifier_names

part of '../moderation.dart';

// ---------- names and usernames ----------
// Handles and display names run words together ("BitchSlayer99", "ilovecumslut"), so they get three extra passes on top of the normal scan.

class _LongCache {
  _LongCache(this.version, this.terms);
  final int version;
  final List<LexEntry> terms;
}

_LongCache? _longCache;
final RegExp _longTermRe = RegExp(r'^[a-z]{5,}$');

// Substring matching is limited to long, unambiguous English terms: short or foreign terms occur inside real names (Dikshit, Wankhede, Maricar, Min-jun).
List<LexEntry> _longTerms() {
  final reg = getRegistry();
  final cur = _longCache;
  if (cur != null && cur.version == reg.version) return cur.terms;
  final terms = reg.entries
      .where(
        (e) =>
            e.lang == 'en' &&
            !e.contextual &&
            e.severity != Severity.low &&
            _longTermRe.hasMatch(e.term) &&
            (e.category != Category.hate || e.term.length >= 6),
      )
      .toList();
  _longCache = _LongCache(reg.version, terms);
  return terms;
}

/// Positions at which a camelCase, letter/digit or separator boundary can be made explicit by inserting a space.
final RegExp _BOUNDARY = RegExp(r'(?<=[a-z])(?=[A-Z])|(?<=[A-Za-z])(?=\d)|(?<=\d)(?=[A-Za-z])|(?<=[A-Z])(?=[A-Z][a-z])');

List<Flag> _spacedScan(String text, {bool typing = false}) {
  final cuts = _BOUNDARY.allMatches(text).map((m) => m.start).toList();
  if (cuts.isEmpty) return [];
  final spaced = StringBuffer();
  final origin = <int>[];
  var at = 0;
  for (final c in cuts) {
    for (; at < c; at++) {
      spaced.write(text[at]);
      origin.add(at);
    }
    spaced.write(' ');
    origin.add(-1);
  }
  for (; at < text.length; at++) {
    spaced.write(text[at]);
    origin.add(at);
  }
  int o(int i) => i >= 0 && i < origin.length ? origin[i] : -1;
  final out = <Flag>[];
  for (final f in findFlags(spaced.toString(), typing: typing)) {
    var s = f.start;
    while (s < f.end && o(s) < 0) {
      s++;
    }
    var e = f.end - 1;
    while (e > s && o(e) < 0) {
      e--;
    }
    if (o(s) >= 0 && o(e) >= 0) out.add(f.copyWith(start: o(s), end: o(e) + 1));
  }
  return out;
}

final RegExp _SEP = RegExp(r'[_.\-*\s]');
final RegExp _az = RegExp(r'[a-z]');

class _Reading {
  final StringBuffer sb = StringBuffer();
  final List<int> at = [];
}

/// The letters of a token in two readings: digits dropped, and digits read as look-alike letters. Each keeps the original index of every letter.
List<({String s, List<int> at})> _readings(String token, int base) {
  final plainR = _Reading();
  final leetR = _Reading();
  for (var i = 0; i < token.length; i++) {
    final ch = token[i].toLowerCase();
    if (_SEP.hasMatch(ch)) continue;
    if (_az.hasMatch(ch)) {
      plainR.sb.write(ch);
      plainR.at.add(base + i);
      leetR.sb.write(ch);
      leetR.at.add(base + i);
    } else {
      final l = leet(ch);
      if (_az.hasMatch(l)) {
        leetR.sb.write(l);
        leetR.at.add(base + i);
      }
    }
  }
  return [(s: plainR.sb.toString(), at: plainR.at), (s: leetR.sb.toString(), at: leetR.at)];
}

class _Step {
  _Step(this.from, this.prev, [this.piece]);
  final int from;
  final int prev;
  final List<LexEntry>? piece;
}

final RegExp _handleRe = RegExp(r'[A-Za-z0-9@$!+_.\-*]{5,}');

List<Flag> _runTogetherScan(String text) {
  final idx = _getIndex();
  final allow = getRegistry().allow;
  final out = <Flag>[];
  for (final m in _handleRe.allMatches(text)) {
    for (final r in _readings(m[0]!, m.start)) {
      final s = r.s;
      final at = r.at;
      if (s.length < 5 || allow.contains(s)) continue;
      // a long English term sitting anywhere inside the handle
      for (final e in _longTerms()) {
        final key = e.term;
        for (var p = s.indexOf(key); p != -1; p = s.indexOf(key, p + 1)) {
          var safe = true;
          for (final a in allow) {
            if (a.length > key.length && a.contains(key) && s.contains(a)) safe = false;
          }
          if (safe) {
            out.add(Flag(start: at[p], end: at[p + key.length - 1] + 1, category: e.category, severity: e.severity, lang: e.lang, term: e.term, kind: 'word'));
          }
        }
      }
      // otherwise the whole handle must be made of lexicon terms and filler ("ilovecumslut")
      final n = s.length;
      final reach = List<List<_Step?>>.generate(n + 1, (_) => List<_Step?>.filled(2, null));
      reach[0][0] = _Step(-1, 0);
      for (var i = 0; i < n; i++) {
        for (final have in const [0, 1]) {
          if (reach[i][have] == null) continue;
          final lim = n < i + 24 ? n : i + 24;
          for (var j = i + 1; j <= lim; j++) {
            final sub = s.substring(i, j);
            if (_FILLER.contains(sub) && reach[j][have] == null) reach[j][have] = _Step(i, have);
            // context-dependent terms ("dik", "ass") are not pieces: without context they are more likely part of a real name
            final ents = sub.length >= 3 && !allow.contains(sub) ? idx.exact[sub]?.where((e) => !e.contextual).toList() : null;
            if (ents != null && ents.isNotEmpty && reach[j][1] == null) reach[j][1] = _Step(i, have, ents);
          }
        }
      }
      if (reach[n][1] == null) continue;
      for (var j = n, f = 1; j > 0;) {
        final step = reach[j][f]!;
        final piece = step.piece;
        if (piece != null) {
          final best = piece.reduce((a, b) => _rank(b.severity) > _rank(a.severity) ? b : a);
          out.add(
            Flag(start: at[step.from], end: at[j - 1] + 1, category: best.category, severity: best.severity, lang: best.lang, term: best.term, kind: 'word'),
          );
        }
        j = step.from;
        f = step.prev;
      }
    }
  }
  return out;
}

/// Extra flags for display names and usernames. Combine with findFlags() and mergeFlags().
List<Flag> findIdentifierFlags(String text, {bool typing = false}) {
  if (text.isEmpty) return [];
  return [..._spacedScan(text, typing: typing), ..._runTogetherScan(text)];
}
