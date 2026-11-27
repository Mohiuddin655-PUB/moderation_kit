// ignore_for_file: constant_identifier_names, non_constant_identifier_names

part of '../moderation.dart';

final RegExp _webScheme = RegExp(r'^https?://', caseSensitive: false);

/// Scores a single URL. The returned finding has `start` 0 and `end` equal to the length of [raw].
///
/// `new URL()` is emulated with dart:core [Uri] plus WHATWG-style IPv4 parsing, punycode for
/// non-ASCII host labels and last-"@" userinfo splitting. Full UTS #46 IDNA mapping is not done
/// (labels are only lowercased before punycode), so exotic hosts may differ from a browser.
LinkFinding analyzeUrl(String raw) {
  LinkFinding res(String host, LinkVerdict verdict, List<String> reasons, int score) =>
      LinkFinding(start: 0, end: raw.length, url: raw, host: host, verdict: verdict, reasons: reasons, score: score);

  final reasons = <String>[];
  var score = 0;
  final url = linkAddress(raw);
  if (!_webScheme.hasMatch(url)) return res('', LinkVerdict.blocked, ['dangerous-scheme'], 10);
  final u = _parseUrl(url);
  if (u == null) {
    // What can't be read can't be vouched for: doubtful, or blocked by the host written in it.
    final written = _writtenHost(url);
    final why = _blockReason(written);
    return why == null ? res(written, LinkVerdict.suspicious, ['unreadable'], 3) : res(written, LinkVerdict.blocked, [why], 10);
  }
  final host = u.hostname.replaceFirst(_trailingDot, '').replaceFirst(_wwwPrefix, '');
  final reg = registrable(host);
  if (_blockReason(host) case final why?) return res(host, LinkVerdict.blocked, [why], 10);

  final trusted = _TRUSTED.contains(reg);
  final labels = host.split('.');
  final tld = labels[labels.length - 1];
  void add(int n, String why) {
    score += n;
    reasons.add(why);
  }

  if (u.username.isNotEmpty || u.password.isNotEmpty) add(3, 'credentials-in-url');
  if (_ipv4.hasMatch(host) || _ipv6.hasMatch(host)) add(3, 'ip-address-host');
  // Only the host can imitate another site (a path may be in any language), or marks that reverse how it reads.
  if (labels.any((l) => l.startsWith('xn--')) || _bidiControl.hasMatch(raw)) add(3, 'idn-homograph');
  if (_SHORTENERS.contains(reg)) add(3, 'url-shortener');
  if (!trusted) {
    final sld = reg.split('.')[0];
    final compact = _leetFold(host.replaceAll(_brandInWord, '_').replaceAll(_hostSeps, ''));
    for (final MapEntry(key: brand, value: official) in _BRANDS.entries) {
      if ([...official, ...?_OFFICIAL_SITES[brand]].any((o) => reg == o || host.endsWith('.$o'))) continue;
      if (brand.length >= 4 && compact.contains(brand)) {
        add(4, 'brand-impersonation:$brand');
        break;
      }
      if (brand.length >= 5 && !_COMMON_WORDS.contains(sld) && _editDistance1(_leetFold(sld), brand)) {
        add(4, 'typosquat:$brand');
        break;
      }
    }
    if (_RISKY_TLDS.contains(tld)) add(1, 'risky-tld');
    final hay = (host + u.pathname + u.search).toLowerCase().replaceAll(_haySeps, '');
    final hits = _PHISH_WORDS.where(hay.contains).length;
    if (hits > 0) add(hits < 2 ? hits : 2, 'phishing-keywords');
    if (labels.length >= 5) add(1, 'many-subdomains');
    if ('-'.allMatches(sld).length >= 3) add(1, 'many-hyphens');
    if (sld.length > 30) add(1, 'long-domain');
  }
  return res(host, score >= 3 ? LinkVerdict.suspicious : LinkVerdict.ok, reasons, score);
}

// A bare domain's letters are Latin, Cyrillic or Greek, so one is never cut at its first accent (münchen.de);
// Arabic or Chinese words written against a domain stay out of it.
const String _hostLetter = r'a-z0-9\p{Script=Latin}\p{Script=Cyrillic}\p{Script=Greek}\u0300-\u036f';

// An address ends at a space, a quote, Arabic punctuation, or an ANOM emoji's token (what follows that is read again).
const String _addressChar = r'''(?:(?!:anom-[a-z0-9\-]+:)[^\s<>"'`“”«»،؛؟])''';

final RegExp _URL_RE = RegExp(
  '(?<![\\w@/.\\-])'
  '(?:(?:https?|hxxps?|ftp|javascript|data|vbscript):$_addressChar+'
  '|www\\d?\\.$_addressChar+'
  '|(?<![$_hostLetter])(?:[$_hostLetter](?:[$_hostLetter\\-]{0,61}[$_hostLetter])?(?:\\[\\.\\]|\\(\\.\\)|\\.))+'
  '(?:xn--[a-z0-9\\-]+|[a-z]{2,24})'
  '(?::\\d{2,5})?(?:[/?#]$_addressChar*)?)',
  caseSensitive: false,
  unicode: true,
);

const _closers = {')': '(', ']': '[', '}': '{'};
const _sentenceEnds = '.,;:!?۔…。，！？‘’\u200e\u200f';

/// [url] without the punctuation that ends the sentence around it. A closing bracket stays when it
/// closes one opened inside the link (`wiki/Foo_(bar)`), and goes when it doesn't (`(see x.com)`)
/// (LINK_LOSES_CLOSING_PAREN).
String _trimTrail(String url, String ends) {
  var end = url.length;
  while (end > 0) {
    final c = url[end - 1];
    final open = _closers[c];
    if (open != null) {
      final part = url.substring(0, end);
      if (open.allMatches(part).length >= c.allMatches(part).length) break;
    } else if (!ends.contains(c)) {
      break;
    }
    end--;
  }
  return url.substring(0, end);
}

final RegExp _schemePrefix = RegExp(r'^[a-z]+:', caseSensitive: false);
final RegExp _wwwStart = RegExp(r'^www\d?\.', caseSensitive: false);
final RegExp _schemeOnly = RegExp(r'^(?:https?|hxxps?)(?::[/\\]*)?$', caseSensitive: false);
final RegExp _afterHost = RegExp(r'[/?#:].*$');
final RegExp _labelSplit = RegExp(r'\.|\[\.\]|\(\.\)');
final RegExp _pathChars = RegExp(r'[/?#]');

/// Short human-readable explanation of the strongest reason a link was flagged.
String describeReasons(List<String> reasons) {
  for (final (re, text) in _WHY) {
    for (final r in reasons) {
      if (re.hasMatch(r)) {
        return r.replaceFirstMapped(re, (m) => m.groupCount >= 1 ? text.replaceAll(r'$1', m[1] ?? '') : text);
      }
    }
  }
  return '';
}

const String LINK_REMOVED = '[link removed]';
