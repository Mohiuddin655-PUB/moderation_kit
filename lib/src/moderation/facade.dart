part of '../moderation.dart';

/// The moderation, all in one place: `Moderation.i.detect(text)` and the rest.
class Moderation {
  Moderation._();

  /// The one instance.
  static final Moderation i = Moderation._();

  /// What a censored word is written as.
  static const String mask = MASK;

  /// The longest a bio may be.
  static const int bioMax = BIO_MAX;

  /// The word list from [json] (groups of lang, category, severity and terms), in place of the one before. Until then
  /// no word is flagged; links and threats still are.
  void load(String json) => loadLexicon(json);

  /// Whether a word list has been loaded.
  bool get loaded => getRegistry().entries.isNotEmpty;

  /// [text] checked: its flags, links and categories, and the text with bad words masked. [typing]: an unfinished last
  /// word is left alone. [identifier]: a display name or username, whose words may run together. [overrides]: a
  /// server's verdicts on links, by the link as written.
  Moderated detect(String text, {bool typing = false, bool identifier = false, Map<String, LinkOverride>? overrides}) =>
      moderate(text, typing: typing, identifier: identifier, overrides: overrides);

  /// [text] checked while it is typed in a field of [kind].
  Moderated typing(String text, FieldKind kind) => censorTyping(text, kind);

  /// [text] of a field of [kind] checked as it is saved: ok when nothing needed masking, and its masked text.
  ({bool ok, String text, Moderated moderated}) field(String text, FieldKind kind) => checkField(text, kind);

  /// Profile fields checked together, by key (name keys are names, the rest free text).
  FieldCheck fields(Map<String, String?> input) => checkFields(input);

  /// The links in [text], each with its verdict.
  List<LinkFinding> links(String text) => findLinks(text);

  /// One link's verdict.
  LinkFinding link(String url) => analyzeUrl(url);

  /// [raw] as a link's address to open.
  String address(String raw) => linkAddress(raw);

  /// Whether [text] has a letter or digit beyond masked words.
  bool hasText(String text) => hasRealText(text);

  /// Whether [text] has a letter, in any language, beyond masked words.
  bool hasLetter(String text) => hasNameLetter(text);

  /// A quote as it is kept: trimmed, blank lines folded into one break.
  String tidy(String text) => tidyQuote(text);
}
