// ignore_for_file: constant_identifier_names, non_constant_identifier_names

part of '../moderation.dart';

// =====================================================================================================
// profile.ts
// =====================================================================================================

/// "name" covers display names, nicknames and usernames; the rest are free text.
enum FieldKind { name, text }

/// Field keys that hold a name or handle. Everything else is free text.
final RegExp _NAME_KEYS = RegExp(r'^(?:name|displayName|display_name|nickname|username|handle)$');
FieldKind kindOf(String key) => _NAME_KEYS.hasMatch(key) ? FieldKind.name : FieldKind.text;

/// Universal maximum length of the About You / bio text.
const int BIO_MAX = 140;
bool bioTooLong(String key, Object? value) => key == 'bio' && (value?.toString() ?? '').length > BIO_MAX;

/// Live check while typing: an unfinished last word is left alone.
Moderated censorTyping(String value, FieldKind kind) => moderate(value, identifier: kind == FieldKind.name, typing: true);

/// Full check used when saving. `ok` is false while anything uncensored remains.
({bool ok, String text, Moderated moderated}) checkField(String value, FieldKind kind) {
  final moderated = moderate(value, identifier: kind == FieldKind.name);
  return (ok: !moderated.changed, text: moderated.text, moderated: moderated);
}

final RegExp _letterOrNumber = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// A name that is nothing but censored text is not a usable name.
bool hasRealText(String value) => _letterOrNumber.hasMatch(value.split(MASK).join());

final RegExp _letter = RegExp(r'\p{L}', unicode: true);

/// A name has at least one letter, in any language (not only digits and symbols); the security rules check the same.
bool hasNameLetter(String value) => _letter.hasMatch(value.split(MASK).join());

/// A quote as it is kept: trimmed, with any run of blank lines one line break (todo bnd_l_71).
String tidyQuote(String value) => value.trim().replaceAll(RegExp(r'\n\s*\n'), '\n');

class FieldCheck {
  FieldCheck({required this.ok, required this.fields, required this.flagged, required this.serious});
  final bool ok;

  /// The censored text of every field.
  final Map<String, String> fields;

  /// Keys that still needed censoring (or a bio over [BIO_MAX]).
  final List<String> flagged;
  final bool serious;
}

/// Validates a set of profile fields. `fields` holds the censored text; `flagged` lists the keys that still needed censoring.
FieldCheck checkFields(Map<String, String?> input) {
  final fields = <String, String>{};
  final flagged = <String>[];
  var serious = false;
  input.forEach((key, value) {
    final r = checkField(value ?? '', kindOf(key));
    fields[key] = bioTooLong(key, r.text) ? r.text.substring(0, BIO_MAX) : r.text;
    if (!r.ok || bioTooLong(key, value)) flagged.add(key);
    if (r.moderated.serious) serious = true;
  });
  return FieldCheck(ok: flagged.isEmpty, fields: fields, flagged: flagged, serious: serious);
}
