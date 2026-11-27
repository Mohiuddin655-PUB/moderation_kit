// ignore_for_file: constant_identifier_names

part of '../moderation.dart';

// =====================================================================================================
// text.ts
// =====================================================================================================

class Flag {
  Flag({required this.start, required this.end, required this.category, required this.severity, required this.lang, required this.term, required this.kind});

  int start;
  int end;
  Category category;
  Severity severity;
  final String lang;
  final String term;

  /// 'word' or 'threat'.
  final String kind;

  Flag copyWith({int? start, int? end}) =>
      Flag(start: start ?? this.start, end: end ?? this.end, category: category, severity: severity, lang: lang, term: term, kind: kind);

  @override
  String toString() => 'Flag($start-$end ${category.name}/${severity.name} $lang "$term" $kind)';
}

/// JS-style String.prototype.slice for non-negative indices (clamps instead of throwing).
String _slice(String s, int a, [int? b]) {
  final n = s.length;
  var start = a < 0 ? 0 : (a > n ? n : a);
  var end = b == null ? n : (b > n ? n : b);
  if (end <= start) return '';
  return s.substring(start, end);
}

/// Stable sort (JS Array.prototype.sort is stable; Dart's List.sort is not guaranteed to be).
List<T> _stableSorted<T>(List<T> list, int Function(T a, T b) cmp) {
  final order = List<int>.generate(list.length, (i) => i);
  order.sort((x, y) {
    final c = cmp(list[x], list[y]);
    return c != 0 ? c : x - y;
  });
  return [for (final i in order) list[i]];
}

/// Sorts flags and folds overlapping ones into one, keeping the most severe category.
List<Flag> mergeFlags(List<Flag> list) {
  final sorted = _stableSorted<Flag>(list, (a, b) {
    final c = a.start - b.start;
    return c != 0 ? c : b.end - a.end;
  });
  final merged = <Flag>[];
  for (final f in sorted) {
    final last = merged.isEmpty ? null : merged.last;
    if (last != null && f.start < last.end) {
      if (f.end > last.end) last.end = f.end;
      if (_rank(f.severity) > _rank(last.severity)) {
        last.severity = f.severity;
        last.category = f.category;
      }
    } else {
      merged.add(f.copyWith());
    }
  }
  return merged;
}

const String MASK = '****';

String censor(String text, List<Flag> flags) {
  final out = StringBuffer();
  var at = 0;
  for (final f in flags) {
    out
      ..write(_slice(text, at, f.start))
      ..write(MASK);
    at = f.end;
  }
  out.write(_slice(text, at));
  return out.toString();
}
