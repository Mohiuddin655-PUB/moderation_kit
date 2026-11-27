// ignore_for_file: non_constant_identifier_names

part of '../moderation.dart';

/// The looser ASCII finder: [_URL_RE] reads addresses better, but what this one reaches is never let through (what
/// it finds blocked stays blocked, and a doubtful address only it finds still warns).
final RegExp _REACH_RE = RegExp(
  r'''(?<![\w@/.-])(?:(?:https?|hxxps?|ftp|javascript|data|vbscript):[^\s<>"'`]+|www\d?\.[^\s<>"'`]+|(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\[\.\]|\(\.\)|\.))+(?:[a-z]{2,24}|xn--[a-z0-9-]+)(?::\d{2,5})?(?:[/?#][^\s<>"'`]*)?)''',
  caseSensitive: false,
);
const _reachEnds = '.,;:!?';

/// The rest of an email after the dotted start of its name (first.last@gmail.com).
final RegExp _emailRest = RegExp('[\\w.+\\-$_hostLetter]{0,64}@[$_hostLetter\\-]+\\.[$_hostLetter]', caseSensitive: false, unicode: true);

typedef _Span = ({int start, int end});

/// [links]: the text's links. [blanks]: what the word scan doesn't read. [names]: the links' site names, read by
/// [_siteNameFlags] instead.
typedef _LinkScan = ({List<LinkFinding> links, List<_Span> blanks, List<_Span> names});

List<LinkFinding> findLinks(String text) => _scanLinks(text).links;

_LinkScan _scanLinks(String text) {
  var links = <LinkFinding>[];
  final blanks = <_Span>[];
  final names = <_Span>[];
  final named = <_Span>[]; // the bare domains that are links
  for (final m in _URL_RE.allMatches(text)) {
    final url = _trimTrail(m[0]!, _sentenceEnds);
    if (_schemeOnly.hasMatch(url) || _isFileName(url)) continue; // "https://" still being typed, notes.txt
    final link = _findingAt(url, m.start);
    if (_isBare(url)) {
      final name = url.replaceFirst(_afterHost, '');
      final nameEnd = m.start + name.length;
      // Blanked when ASCII; an accented one only as far as the looser finder reaches (сукаexample.com holds a word).
      if (!_nonAscii.hasMatch(name)) blanks.add((start: link.start, end: link.end));
      if (link.verdict != LinkVerdict.blocked) {
        if (_emailRest.matchAsPrefix(text, nameEnd) != null) continue;
        names.add((start: m.start, end: nameEnd));
      }
      named.add((start: link.start, end: link.end));
    } else {
      blanks.add((start: link.start, end: link.end));
      if (link.verdict != LinkVerdict.blocked) {
        if (_siteNameIn(url, m.start) case final name?) names.add(name);
      }
    }
    links.add(link);
  }
  for (final m in _REACH_RE.allMatches(text)) {
    final url = _trimTrail(m[0]!, _reachEnds);
    if (_isFileName(url)) continue;
    if (_isBare(url)) {
      var end = m.start + url.length;
      // Not past the domain's own end: a word after its Arabic comma is read.
      for (final n in named) {
        if (n.start <= m.start && m.start < n.end && n.end < end) end = n.end;
      }
      blanks.add((start: m.start, end: end));
    }
    if (_schemeOnly.hasMatch(url)) continue;
    links = _withReached(text, links, _findingAt(url, m.start));
  }
  return (links: links, blanks: blanks, names: names);
}

/// [links] with what the looser finder [reached]: blocked, or hiding its site behind a username (google.com”@evil.com,
/// which a browser opens as evil.com), it takes in every link it overlaps; else doubtful, it is added where there is none.
List<LinkFinding> _withReached(String text, List<LinkFinding> links, LinkFinding reached) {
  if (reached.verdict == LinkVerdict.ok) return links;
  final over = links.where((l) => l.start < reached.end && reached.start < l.end).toList();
  if (over.isNotEmpty) {
    if (over.any((l) => l.verdict == LinkVerdict.blocked) && reached.verdict != LinkVerdict.blocked) return links;
    if (reached.verdict != LinkVerdict.blocked && !reached.reasons.contains('credentials-in-url')) return links;
  }
  var (start, end) = (reached.start, reached.end);
  for (final l in over) {
    if (l.start < start) start = l.start;
    if (l.end > end) end = l.end;
  }
  final found = LinkFinding(
    start: start,
    end: end,
    url: text.substring(start, end),
    host: reached.host,
    verdict: reached.verdict,
    reasons: reached.reasons,
    score: reached.score,
  );
  return [...links.where((l) => !over.contains(l)), found]..sort((a, b) => a.start - b.start);
}

LinkFinding _findingAt(String url, int start) {
  final a = analyzeUrl(url);
  return LinkFinding(start: start, end: start + url.length, url: a.url, host: a.host, verdict: a.verdict, reasons: a.reasons, score: a.score);
}

bool _isBare(String url) => !_schemePrefix.hasMatch(url) && !_wwwStart.hasMatch(url);

bool _isFileName(String url) =>
    _isBare(url) && !_pathChars.hasMatch(url) && _FILE_EXT.contains(url.replaceFirst(_afterHost, '').split(_labelSplit).last.toLowerCase());
