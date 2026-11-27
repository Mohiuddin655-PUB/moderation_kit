// ignore_for_file: constant_identifier_names

part of '../moderation.dart';

/// Real sites whose names are bad words in some language.
const Set<String> _CLEAN_SITES = {'magi.com', 'randi.org'};

// Marks are part of a word: Bangla, Hindi and Arabic write vowels with them.
final RegExp _notWordChar = RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true);
final RegExp _plainEnding = RegExp(r'^(?:s|es|ed|er|ers|in|ing)?$');

final RegExp _siteLead = RegExp(r'^(?:(?:https?|hxxps?):[/\\]*)?', caseSensitive: false);

/// The site's name written in [url], a link with a scheme or www. found at [start]: no username, www., port or path.
_Span? _siteNameIn(String url, int start) {
  var from = _siteLead.matchAsPrefix(url)?.end ?? 0;
  var to = url.indexOf(_authorityEnd, from);
  if (to < 0) to = url.length;
  final at = url.substring(from, to).lastIndexOf('@');
  if (at >= 0) from += at + 1;
  from += _wwwStart.firstMatch(url.substring(from, to))?.end ?? 0;
  final port = url.substring(from, to).indexOf(':');
  if (port >= 0) to = from + port;
  return from < to ? (start: start + from, end: start + to) : null;
}

/// The bad words in the site [names] of [text]. Only a word written as it is counts there (fuck.you), not one that a
/// name merely resembles or holds (shiite.org, bastardi.com).
List<Flag> _siteNameFlags(String text, List<_Span> names, {required bool typing}) {
  final out = <Flag>[];
  for (final (:start, :end) in names) {
    final name = text.substring(start, end);
    final host = name.replaceAll(_defang, '.').toLowerCase();
    if (_CLEAN_SITES.contains(registrable(host.replaceFirst(_wwwPrefix, '')))) continue;
    for (final flag in findFlags(name, typing: typing && end == text.length)) {
      if (_writtenPlainly(name.substring(flag.start, flag.end), flag.term)) {
        out.add(flag.copyWith(start: start + flag.start, end: start + flag.end));
      }
    }
  }
  return out;
}

bool _writtenPlainly(String written, String term) {
  // Pieces joined across the dots (sh.it) are a word only when the term itself is several words.
  if (_notWordChar.hasMatch(written) && !term.contains(' ')) return false;
  final word = fold(written).replaceAll(_notWordChar, '');
  final plain = fold(term).replaceAll(_notWordChar, '');
  return word.startsWith(plain) && _plainEnding.hasMatch(word.substring(plain.length));
}
