part of '../moderation.dart';

final RegExp _webStart = RegExp(r'^(https?):[/\\]*', caseSensitive: false);
final RegExp _schemeSlashes = RegExp(r'^[a-z][a-z0-9+.-]*://', caseSensitive: false);
final RegExp _hostPort = RegExp(r'^[^\s/?#:@]+\.[^\s/?#:@]+:\d{1,5}(?:[/?#]|$)');

/// [raw] as the one address that is checked, fetched and opened: "[.]" and "hxxp" put right, the slashes after
/// http(s) as a browser reads them (`https:host` and `https:///host` are both `https://host`), and https:// when it
/// has no scheme (`host.com:8080` has a port, not a scheme).
String linkAddress(String raw) {
  final url = raw.replaceAll(_defang, '.').replaceFirst(_hxxp, 'http');
  if (_webStart.hasMatch(url)) return url.replaceFirstMapped(_webStart, (m) => '${m[1]}://');
  final schemeless = (_wwwStart.hasMatch(url) && !_schemeSlashes.hasMatch(url)) || _hostPort.hasMatch(url) || !_hasScheme.hasMatch(url);
  return schemeless ? 'https://$url' : url;
}
