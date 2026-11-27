# moderation_kit

Text moderation on the phone, for any app: no server, no cost, no limit.

```dart
Moderation.i.load(json);                 // the word list (the app's own JSON)
final found = Moderation.i.detect(text); // flags, links, categories, masked text
if (found.language) { /* a bad word */ }
```

The word list is JSON: `{"groups": [{"lang", "category", "severity", "terms": [...]}]}`. A term is lowercase, `_` for a
space; ending `+` also inside a longer run-together word, `?` only when aimed at someone or used sexually, `~` with its
inflections. Real names that are also bad words stay allowed where they are written as names (`names_data.dart`).

The word list in the ANOM app was cross-checked against the [LDNOOBW](https://github.com/LDNOOBW/List-of-Dirty-Naughty-Obscene-and-Otherwise-Bad-Words) list (CC BY 4.0) and [FrequencyWords](https://github.com/hermitdave/FrequencyWords) lists, so that words that are everyday words in another language are left out.
