// ignore_for_file: constant_identifier_names

part of '../moderation.dart';

// =====================================================================================================
// index.ts
// =====================================================================================================

const String WARNING_CENSORED = 'Some language was censored to keep ANOM respectful.';
const String WARNING_LINK = 'Be careful! This link may be unsafe. Verify the website before continuing.';
const String WARNING_LINK_BLOCKED = 'This link has been blocked to help protect your safety.';

/// Verdict from a backend or threat-intelligence check. Passed to [moderate] keyed by the link text as written.
class LinkOverride {
  const LinkOverride({required this.verdict, this.reasons});
  final LinkVerdict verdict;
  final List<String>? reasons;
}

class Moderated {
  Moderated({
    required this.text,
    required this.changed,
    required this.flags,
    required this.links,
    required this.categories,
    required this.severity,
    required this.language,
    required this.promotion,
    required this.suspiciousLink,
    required this.blockedLink,
    required this.serious,
  });

  final String text;
  final bool changed;
  final List<Flag> flags;
  final List<LinkFinding> links;
  final List<Category> categories;
  final Severity? severity;
  final bool language;

  /// Commercial or marketing text: selling, ads, money-making offers, gambling.
  final bool promotion;
  final bool suspiciousLink;
  final bool blockedLink;

  /// Hate, threats, high-severity sexual content or a blocked link: always worth a moderator's attention.
  final bool serious;

  /// Whether any of its flags is one of [chosen]: each app refuses the categories it chooses (Anom's chats: hate and
  /// threats only), as the words were used in their sentence.
  bool any(Set<Category> chosen) => flags.any((f) => chosen.contains(f.category));

  @override
  String toString() =>
      'Moderated(text: $text, changed: $changed, categories: ${categories.map((c) => c.name).toList()}, '
      'severity: ${severity?.name}, suspiciousLink: $suspiciousLink, blockedLink: $blockedLink, serious: $serious)';
}

/// The single moderation entry point shared by the composer, the app and the server.
/// Pass [typing] while the user is still typing so an unfinished last word is left alone.
/// Pass [identifier] for display names and usernames: handles run words together, and link-like text is scanned as words.
Moderated moderate(String input, {bool typing = false, Map<String, LinkOverride>? overrides, bool identifier = false}) {
  final (:links, :blanks, :names) = _scanLinks(input);
  for (final l in links) {
    final o = overrides?[l.url];
    if (o != null) {
      l.verdict = o.verdict;
      l.reasons = [...l.reasons, ...?o.reasons];
    }
  }
  // URLs are blanked out before word scanning so their paths never trigger word matches; each one's site name is
  // read on its own ([_siteNameFlags]), as "word.word" may be only words and a name may be a bad one.
  final hidden = [
    ...blanks,
    for (final l in links)
      if (l.verdict == LinkVerdict.blocked) (start: l.start, end: l.end),
  ];
  var masked = input;
  for (final (:start, :end) in hidden) {
    masked = _slice(masked, 0, start) + ' ' * (end - start) + _slice(masked, end);
  }
  final found = identifier
      ? [...findFlags(masked, typing: typing), ...findFlags(input, typing: typing), ...findIdentifierFlags(input, typing: typing)]
      : [...findFlags(masked, typing: typing), ..._siteNameFlags(input, names, typing: typing)];
  final flags = mergeFlags(_withoutNames(input, found, identifier: identifier, typing: typing));

  final edits = _stableSorted<({int s, int e, String to})>([
    for (final f in flags) (s: f.start, e: f.end, to: MASK),
    for (final l in links)
      if (l.verdict == LinkVerdict.blocked) (s: l.start, e: l.end, to: LINK_REMOVED),
  ], (a, b) => a.s - b.s);
  final text = StringBuffer();
  var at = 0;
  for (final ed in edits) {
    if (ed.s < at) continue;
    text
      ..write(_slice(input, at, ed.s))
      ..write(ed.to);
    at = ed.e;
  }
  text.write(_slice(input, at));
  final result = text.toString();

  Severity? severity;
  for (final f in flags) {
    if (severity == null || _rank(f.severity) > _rank(severity)) severity = f.severity;
  }
  final blockedLink = links.any((l) => l.verdict == LinkVerdict.blocked);
  return Moderated(
    text: result,
    changed: result != input,
    flags: flags,
    links: links,
    categories: flags.map((f) => f.category).toSet().toList(),
    severity: severity,
    language: flags.any((f) => f.category != Category.promotion),
    promotion: flags.any((f) => f.category == Category.promotion),
    suspiciousLink: links.any((l) => l.verdict == LinkVerdict.suspicious),
    blockedLink: blockedLink,
    serious:
        flags.any((f) => f.category == Category.hate || f.category == Category.threat || (f.category == Category.sexual && f.severity == Severity.high)) ||
        blockedLink,
  );
}

/// A censored draft keeps its language warning until the mask is removed or edited away.
bool showsLanguageWarning(String draft, Moderated m) => m.language || draft.contains(MASK);
