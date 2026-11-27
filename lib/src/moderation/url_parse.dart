part of '../moderation.dart';

// ---------- minimal WHATWG URL emulation on top of dart:core Uri ----------

typedef _Url = ({String scheme, String hostname, String username, String password, String pathname, String search});

final RegExp _authorityEnd = RegExp(r'[/?#\\]');
final RegExp _queryOrFragment = RegExp(r'[?#]');

/// Parses [s] like `new URL(s)` for the parts analyzeUrl needs; null where `URL` would throw.
_Url? _parseUrl(String s) {
  final sep = s.indexOf('://');
  if (sep < 0) return null;
  final scheme = s.substring(0, sep).toLowerCase();
  final special = scheme == 'http' || scheme == 'https' || scheme == 'ftp' || scheme == 'ws' || scheme == 'wss';
  var rest = s.substring(sep + 3);
  if (special) {
    // backslashes act as slashes before the query in special URLs
    final q = rest.indexOf(_queryOrFragment);
    final head = q < 0 ? rest : rest.substring(0, q);
    rest = head.replaceAll('\\', '/') + (q < 0 ? '' : rest.substring(q));
  }
  // only the last "@" ends the userinfo
  final ae = rest.indexOf(_authorityEnd);
  var authority = ae < 0 ? rest : rest.substring(0, ae);
  final tail = ae < 0 ? '' : rest.substring(ae);
  final lastAt = authority.lastIndexOf('@');
  if (lastAt > 0) authority = authority.substring(0, lastAt).replaceAll('@', '%40') + authority.substring(lastAt);
  final Uri u;
  try {
    u = Uri.parse('$scheme://$authority$tail');
  } on FormatException {
    return null;
  }
  if (u.hasPort && u.port > 65535) return null;
  String host;
  try {
    host = Uri.decodeComponent(u.host).toLowerCase();
  } on ArgumentError {
    return null;
  }
  if (special && host.isEmpty) return null;
  if (host.contains(':')) {
    host = '[$host]'; // URL.hostname keeps IPv6 brackets
  } else if (host.isNotEmpty) {
    final ip = _ipv4Host(host);
    if (ip == '') return null;
    host = ip ?? host.split('.').map((l) => _nonAscii.hasMatch(l) ? 'xn--${_punycode(l)}' : l).join('.');
  }
  final userInfo = u.userInfo;
  final colon = userInfo.indexOf(':');
  return (
    scheme: scheme,
    hostname: host,
    username: colon < 0 ? userInfo : userInfo.substring(0, colon),
    password: colon < 0 ? '' : userInfo.substring(colon + 1),
    pathname: special && u.path.isEmpty ? '/' : u.path,
    search: u.query.isEmpty ? '' : '?${u.query}',
  );
}

final RegExp _decimal = RegExp(r'^\d+$');
final RegExp _hexNum = RegExp(r'^0[xX][0-9a-fA-F]*$');
final RegExp _octNum = RegExp(r'^0[0-7]+$');

/// WHATWG IPv4 host parsing: null when the host is not an IPv4 address, '' when it is an invalid one.
String? _ipv4Host(String host) {
  final parts = host.split('.');
  if (parts.last.isEmpty && parts.length > 1) parts.removeLast();
  final last = parts.last;
  if (!_decimal.hasMatch(last) && !_hexNum.hasMatch(last)) return null; // does not end in a number
  if (parts.length > 4) return '';
  final nums = <int>[];
  for (final p in parts) {
    int? n;
    if (p.isEmpty) {
      n = null;
    } else if (_hexNum.hasMatch(p)) {
      n = p.length == 2 ? 0 : int.tryParse(p.substring(2), radix: 16);
    } else if (p.length > 1 && p.startsWith('0')) {
      n = _octNum.hasMatch(p) ? int.tryParse(p.substring(1), radix: 8) : null;
    } else if (_decimal.hasMatch(p)) {
      n = int.tryParse(p);
    }
    if (n == null) return '';
    nums.add(n);
  }
  for (var i = 0; i < nums.length - 1; i++) {
    if (nums[i] > 255) return '';
  }
  var limit = 1;
  for (var i = 0; i < 5 - nums.length; i++) {
    limit *= 256;
  }
  if (nums.last >= limit) return '';
  var v = nums.last;
  for (var i = 0; i < nums.length - 1; i++) {
    v += nums[i] * (1 << (8 * (3 - i)));
  }
  return [for (var i = 3; i >= 0; i--) (v >> (8 * i)) & 0xFF].join('.');
}

/// RFC 3492 punycode encoding of one label (without the "xn--" prefix).
String _punycode(String label) {
  const base = 36, tMin = 1, tMax = 26, skew = 38, damp = 700;
  final cps = label.runes.toList();
  final out = StringBuffer();
  for (final c in cps) {
    if (c < 0x80) out.writeCharCode(c);
  }
  final b = out.length;
  var h = b;
  if (b > 0) out.write('-');
  int digit(int d) => d < 26 ? 97 + d : 22 + d;
  int adapt(int delta, int numPoints, bool first) {
    delta = first ? delta ~/ damp : delta ~/ 2;
    delta += delta ~/ numPoints;
    var k = 0;
    while (delta > ((base - tMin) * tMax) ~/ 2) {
      delta ~/= base - tMin;
      k += base;
    }
    return k + (base - tMin + 1) * delta ~/ (delta + skew);
  }

  var n = 128, delta = 0, bias = 72;
  while (h < cps.length) {
    var m = 0x7FFFFFFF;
    for (final c in cps) {
      if (c >= n && c < m) m = c;
    }
    delta += (m - n) * (h + 1);
    n = m;
    for (final c in cps) {
      if (c < n) delta++;
      if (c == n) {
        var q = delta;
        for (var k = base; ; k += base) {
          final t = k <= bias ? tMin : (k >= bias + tMax ? tMax : k - bias);
          if (q < t) break;
          out.writeCharCode(digit(t + (q - t) % (base - t)));
          q = (q - t) ~/ (base - t);
        }
        out.writeCharCode(digit(q));
        bias = adapt(delta, h + 1, h == b);
        delta = 0;
        h++;
      }
    }
    delta++;
    n++;
  }
  return out.toString();
}
