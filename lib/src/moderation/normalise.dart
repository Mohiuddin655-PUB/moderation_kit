// ignore_for_file: non_constant_identifier_names

part of '../moderation.dart';

// =====================================================================================================
// normalize.ts
// =====================================================================================================

/// Invisible characters used to split words.
final RegExp INVISIBLE = RegExp('[­​-‍⁠﻿]');

final Map<int, int> _foldSingle = () {
  final m = <int, int>{};
  for (var i = 0; i < _FOLD_RUNS.length; i += 4) {
    final src = _FOLD_RUNS[i], dst = _FOLD_RUNS[i + 1], len = _FOLD_RUNS[i + 2], step = _FOLD_RUNS[i + 3];
    for (var k = 0; k < len; k++) {
      m[src + k] = dst + k * step;
    }
  }
  return m;
}();

String _compat(String s) {
  var plainAscii = true;
  for (var i = 0; i < s.length; i++) {
    if (s.codeUnitAt(i) >= 0xA0) {
      plainAscii = false;
      break;
    }
  }
  if (plainAscii) return s;
  final sb = StringBuffer();
  for (final r in s.runes) {
    if (r < 0xA0) {
      sb.writeCharCode(r);
    } else if (r >= 0xFF01 && r <= 0xFF5E) {
      sb.writeCharCode(r - 0xFEE0);
    } else {
      final multi = _FOLD_MULTI[r];
      if (multi != null) {
        sb.write(multi);
      } else {
        sb.writeCharCode(_foldSingle[r] ?? r);
      }
    }
  }
  return sb.toString();
}

/// Minimal NFC for the Indic sequences that matter here (Bengali vowel signs O/AU, Devanagari nukta).
String _nfc(String s) {
  var indic = false;
  for (var i = 0; i < s.length; i++) {
    final c = s.codeUnitAt(i);
    if (c >= 0x0900 && c <= 0x09FF) {
      indic = true;
      break;
    }
  }
  if (!indic) return s;
  final out = <int>[];
  for (final r in s.runes) {
    final ex = _DECOMPOSE_EXCLUDED[r];
    if (ex != null) {
      out
        ..add(ex)
        ..add(r < 0x0980 ? 0x093C : 0x09BC);
      continue;
    }
    if (out.isNotEmpty) {
      final last = out.last;
      if (r == 0x093C && _NUKTA_COMPOSE.containsKey(last)) {
        out[out.length - 1] = _NUKTA_COMPOSE[last]!;
        continue;
      }
      if (last == 0x09C7 && r == 0x09BE) {
        out[out.length - 1] = 0x09CB;
        continue;
      }
      if (last == 0x09C7 && r == 0x09D7) {
        out[out.length - 1] = 0x09CC;
        continue;
      }
    }
    out.add(r);
  }
  return String.fromCharCodes(out);
}

final RegExp _latinMarks = RegExp(r'(\p{Script=Latin})\p{M}+', unicode: true);
final RegExp _arabicMarks = RegExp('[ـً-ٰٟ]');
final RegExp _arabicAlef = RegExp('[أإآٱ]');

/// Canonical comparison form: width/case folded, accents stripped from Latin only, lookalike letters mapped, Arabic marks dropped.
String fold(String s) {
  var t = _compat(s.replaceAll(INVISIBLE, ''));
  t = t.replaceAllMapped(_latinMarks, (m) => m[1]!);
  t = _nfc(t).toLowerCase();
  t = t.replaceAll(_arabicMarks, '').replaceAll(_arabicAlef, 'ا');
  var ascii = true;
  for (var i = 0; i < t.length; i++) {
    if (t.codeUnitAt(i) >= 0x80) {
      ascii = false;
      break;
    }
  }
  if (ascii) return t;
  final sb = StringBuffer();
  for (final r in t.runes) {
    final ch = String.fromCharCode(r);
    sb.write(_HOMOGLYPHS[ch] ?? ch);
  }
  return sb.toString();
}

final RegExp _leetRe = RegExp(r'[013457@$!€+¡]');
String leet(String s) => s.replaceAllMapped(_leetRe, (m) => _LEET[m[0]!] ?? m[0]!);

final RegExp _squeezeRe = RegExp(r'(.)\1+', unicode: true);
final RegExp _squeeze3Re = RegExp(r'(.)\1{2,}', unicode: true);

/// Collapses runs of the same character to one.
String squeeze(String s) => s.replaceAllMapped(_squeezeRe, (m) => m[1]!);

/// Collapses runs of 3 or more to two.
String squeeze3(String s) => s.replaceAllMapped(_squeeze3Re, (m) => '${m[1]}${m[1]}');

final RegExp _squashRe = RegExp(r"[\s'’`-]+");
String squash(String s) => s.replaceAll(_squashRe, '');

final RegExp _letterRe = RegExp(r'\p{L}', unicode: true);
