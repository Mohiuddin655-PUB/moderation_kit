part of '../moderation.dart';

// =====================================================================================================
// lexicon.ts
// =====================================================================================================

/// What a flagged word is; [promotion] is commercial or marketing text (selling, ads, money-making, gambling).
enum Category { profanity, insult, hate, threat, sexual, promotion }

enum Severity { low, medium, high }

int _rank(Severity s) => s.index + 1;

class LexEntry {
  LexEntry({
    required this.term,
    required this.lang,
    required this.category,
    required this.severity,
    this.embedded = false,
    this.contextual = false,
    this.inflect = false,
  });

  /// Normalized form (lowercase, Latin folded; Indic scripts NFC).
  final String term;
  final String lang;
  final Category category;
  final Severity severity;
  final bool embedded;
  final bool contextual;
  final bool inflect;

  @override
  String toString() => 'LexEntry($term, $lang, ${category.name}, ${severity.name})';
}

final RegExp _ws = RegExp(r'\s+');

List<LexEntry> parseTerms(String terms, String lang, Category category, Severity severity) {
  final out = <LexEntry>[];
  for (final raw in terms.split(_ws)) {
    if (raw.isEmpty) continue;
    var t = raw;
    var embedded = false, contextual = false, inflect = false;
    while (t.isNotEmpty) {
      final c = t[t.length - 1];
      if (c == '+') {
        embedded = true;
      } else if (c == '?') {
        contextual = true;
      } else if (c == '~') {
        inflect = true;
      } else {
        break;
      }
      t = t.substring(0, t.length - 1);
    }
    final term = _nfc(t.replaceAll('_', ' ')).toLowerCase();
    if (term.isNotEmpty) {
      out.add(LexEntry(term: term, lang: lang, category: category, severity: severity, embedded: embedded, contextual: contextual, inflect: inflect));
    }
  }
  return out;
}

class LexRegistry {
  LexRegistry(this.entries, this.allow);
  List<LexEntry> entries;
  final Set<String> allow;
  int version = 1;
}

/// Empty until [loadLexicon] is given the word list (assets/security/text_nsfw.json).
final LexRegistry _registry = LexRegistry([], {...BASE_ALLOW});

/// The word list from [json] (assets/security/text_nsfw.json) in place of the one before.
void loadLexicon(String json) {
  final doc = jsonDecode(json) as Map<String, Object?>;
  final entries = <LexEntry>[];
  for (final group in (doc['groups']! as List).cast<Map<String, Object?>>()) {
    final terms = (group['terms']! as List).join(' ');
    final category = Category.values.byName(group['category']! as String);
    entries.addAll(parseTerms(terms, group['lang']! as String, category, Severity.values.byName(group['severity']! as String)));
  }
  _registry
    ..entries = entries
    ..version += 1;
}

LexRegistry getRegistry() => _registry;
