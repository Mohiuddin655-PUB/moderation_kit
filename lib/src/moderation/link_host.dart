// ignore_for_file: constant_identifier_names, non_constant_identifier_names

part of '../moderation.dart';

final RegExp _ADULT_LABEL = RegExp(r'porn|xvideo|xnxx|xhamster|hentai|redtube|youporn|nsfw-?cam|onlyfans');
final RegExp _wwwPrefix = RegExp(r'^www\.');

bool isAdultHost(String host) {
  final h = host.toLowerCase().replaceFirst(_wwwPrefix, '');
  final reg = registrable(h);
  final tld = h.substring(h.lastIndexOf('.') + 1);
  if (_ADULT.contains(h) || _ADULT.contains(reg) || _ADULT.any((d) => h.endsWith('.$d')) || _ADULT_TLDS.contains(tld)) return true;
  final label = reg.split('.')[0];
  final simple = label.replaceAll('0', 'o').replaceAll('1', 'i').replaceAll('3', 'e').replaceAll(r'$', 's');
  return [label, _leetFold(label), simple].any(_ADULT_LABEL.hasMatch);
}

/// Why [host] is blocked; null when it isn't.
String? _blockReason(String host) {
  if (_blocked.contains(host) || _blocked.contains(registrable(host)) || _blocked.any((b) => host.endsWith('.$b'))) return 'known-malicious';
  return isAdultHost(host) ? 'adult-content' : null;
}

final RegExp _hostEnd = RegExp(r'[/?#\\]');

/// The host written in [url] (http or https), for an address too broken to parse.
String _writtenHost(String url) {
  final authority = url.substring(url.indexOf('://') + 3).split(_hostEnd).first;
  return authority.split('@').last.split(':').first.toLowerCase().replaceFirst(_trailingDot, '').replaceFirst(_wwwPrefix, '');
}

String registrable(String host) {
  final p = host.split('.');
  if (p.length <= 2) return host;
  final last = p[p.length - 1];
  final sec = p[p.length - 2];
  return last.length == 2 && _SLD_SECOND.contains(sec) ? p.sublist(p.length - 3).join('.') : p.sublist(p.length - 2).join('.');
}

final RegExp _oneOrBar = RegExp(r'[1|]');
String _leetFold(String s) => s
    .replaceAll('0', 'o')
    .replaceAll(_oneOrBar, 'l')
    .replaceAll('3', 'e')
    .replaceAll('5', 's')
    .replaceAll('rn', 'm')
    .replaceAll('vv', 'w')
    .replaceAll('4', 'a');

String? _at(String s, int i) => i >= 0 && i < s.length ? s[i] : null;

bool _editDistance1(String a, String b) {
  if (a == b) return false;
  if ((a.length - b.length).abs() > 1) return false;
  var i = 0;
  while (i < a.length && i < b.length && a[i] == b[i]) {
    i++;
  }
  if (a.length == b.length) {
    return _slice(a, i + 1) == _slice(b, i + 1) || (_at(a, i) == _at(b, i + 1) && _at(a, i + 1) == _at(b, i) && _slice(a, i + 2) == _slice(b, i + 2));
  }
  final l = a.length > b.length ? a : b;
  final s = a.length > b.length ? b : a;
  return _slice(l, i + 1) == _slice(s, i);
}

final RegExp _defang = RegExp(r'\[\.\]|\(\.\)|\{\.\}');
final RegExp _hxxp = RegExp(r'^hxxp', caseSensitive: false);
final RegExp _hasScheme = RegExp(r'^[a-z][a-z0-9+.-]*:', caseSensitive: false);
final RegExp _trailingDot = RegExp(r'\.$');
final RegExp _ipv4 = RegExp(r'^\d{1,3}(\.\d{1,3}){3}$');
final RegExp _ipv6 = RegExp(r'^\[[0-9a-f:]+\]$', caseSensitive: false);
final RegExp _nonAscii = RegExp(r'[^\x00-\x7f]');
final RegExp _bidiControl = RegExp(r'[\u202a-\u202e\u2066-\u2069]');

/// Ordinary words that hold a brand's name (pineapple, purchase).
final RegExp _brandInWord = RegExp(r'pineapple|snapple|grapple|applebees|applesauce|purchase|steeplechase|anomal|esteem|steamboat|steamship');
/// Common words one letter from a brand: a site of that very name is no misspelling of it (stream.com, apply.com).
/// Only as written (str3am still is one), and rare words aren't here, nor goggle, a known copy of google.
const Set<String> _COMMON_WORDS = {
  'ample', 'apply', // apple
  'finance', // binance
  'seam', 'steak', 'steal', 'stem', 'stream', 'team', // steam
  'discard', // discord
  'twister', // twitter
  'bash', // bkash
  'case', 'cease', 'chaser', 'chose', 'phase', // chase
};
final RegExp _hostSeps = RegExp(r'[.-]');
final RegExp _haySeps = RegExp(r'[-_.]');
