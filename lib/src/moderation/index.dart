// ignore_for_file: non_constant_identifier_names

part of '../moderation.dart';

class _Keyed {
  _Keyed(this.key, this.entry);
  final String key;
  final LexEntry entry;
}

class _Index {
  _Index(this.version);
  final Map<String, List<LexEntry>> exact = {};
  final Map<String, List<LexEntry>> squeezed = {};
  final List<_Keyed> embedded = [];
  final Map<int, List<_Keyed>> wild = {};
  final int version;
}

_Index? _index;

final RegExp _isLatinRe = RegExp(r"^[\p{Script=Latin}\p{N}'’_-]+$", unicode: true);
final RegExp _azOnly = RegExp(r'^[a-z]+$');
final RegExp _azEnd = RegExp(r'[a-z]$');

_Index _build() {
  final reg = getRegistry();
  final idx = _Index(reg.version);
  void put(Map<String, List<LexEntry>> m, String k, LexEntry e) => (m[k] ??= []).add(e);
  for (final e in reg.entries) {
    final key = squash(fold(e.term));
    if (key.isEmpty) continue;
    final variants = <String>{key};
    if (e.inflect) {
      final sfx = _isLatinRe.hasMatch(key)
          ? _SUFFIX_LATIN
          : _azOnly.hasMatch(key)
          ? _SUFFIX_LATIN
          : _SUFFIX_INDIC;
      for (final x in sfx) {
        variants.add(key + x);
      }
      if (_azEnd.hasMatch(key)) {
        for (final x in _SUFFIX_BN_LATIN) {
          variants.add(key + x);
        }
      }
    }
    for (final v in variants) {
      put(idx.exact, v, e);
      final sq = squeeze(v);
      if (sq.length >= 3) put(idx.squeezed, sq, e);
      (idx.wild[v.length] ??= []).add(_Keyed(v, e));
    }
    if (e.embedded && key.length >= 4) idx.embedded.add(_Keyed(key, e));
  }
  return idx;
}

_Index _getIndex() {
  final cur = _index;
  if (cur != null && cur.version == getRegistry().version) return cur;
  return _index = _build();
}

List<_Hit> _lookup(_Index idx, _Tok t) {
  final registry = getRegistry();
  final word = _plain(t.key);
  if (registry.allow.contains(word) || registry.allow.contains(_plain(t.lk))) return const [];
  final cands = <String>[t.key];
  if (t.lk != t.key) cands.add(t.lk);
  final out = <_Hit>[];
  final seen = <LexEntry>{};
  void push(List<LexEntry>? arr, [bool embedded = false]) {
    if (arr == null) return;
    for (final e in arr) {
      if (seen.add(e)) out.add(_Hit(e, embedded));
    }
  }

  for (final c in cands) {
    push(idx.exact[c]);
    final s3 = squeeze3(c);
    if (s3 != c) push(idx.exact[s3]);
    final s1 = squeeze(c);
    if (s1 != c && s1.length >= 3) push(idx.squeezed[s1]);
  }
  if (out.isEmpty && _starUnderscore.hasMatch(t.key)) {
    final letters = t.key.replaceAll(_starUnderscore, '').length;
    if (letters >= 2 && t.key.length >= 3) {
      for (final w in idx.wild[t.key.length] ?? const <_Keyed>[]) {
        if (w.entry.contextual) continue;
        var ok = true;
        for (var i = 0; i < w.key.length; i++) {
          final c = t.key[i];
          if (c != '*' && c != '_' && c != w.key[i]) ok = false;
        }
        if (ok) push([w.entry]);
      }
    }
  }
  if (out.isEmpty && t.key.length >= 5) {
    for (final c in <String>{t.key, t.lk, squeeze(t.lk)}) {
      for (final w in idx.embedded) {
        if (c.length > w.key.length && c.contains(w.key)) push([w.entry], true);
      }
    }
  }
  return out;
}

final RegExp _CJK = RegExp(
  r"[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}\p{Script=Hangul}\p{Script=Thai}\p{Script=Lao}\p{Script=Khmer}\p{Script=Myanmar}]",
  unicode: true,
);

class _CjkCache {
  _CjkCache(this.version, this.terms, this.first);
  final int version;
  final List<String> terms;

  /// First registry entry for each term (what `entries.find(x => x.term === term)` returns).
  final Map<String, LexEntry> first;
}

_CjkCache? _cjkCache;

_CjkCache _cjk() {
  final reg = getRegistry();
  final cur = _cjkCache;
  if (cur != null && cur.version == reg.version) return cur;
  final terms = reg.entries.where((e) => !e.contextual && !e.term.contains(' ') && _CJK.hasMatch(e.term)).map((e) => e.term).toSet().toList();
  final first = <String, LexEntry>{};
  for (final e in reg.entries) {
    first.putIfAbsent(e.term, () => e);
  }
  return _cjkCache = _CjkCache(reg.version, terms, first);
}
