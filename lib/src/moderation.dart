/// Text moderation on the phone, with no server and no cost: bad words in many languages (spelling tricks, look-alike
/// letters and spacing folded), threats, unsafe or adult links, and real names kept safe. The word list is given as
/// JSON ([Moderation.load]); everything is reached through [Moderation.i].
///
/// A pure-Dart port of the web app's moderation (lexicon.ts, normalize.ts, text.ts, links.ts, index.ts, profile.ts).
/// Offsets are UTF-16 code units, as in the TypeScript, so flags and link positions can be exchanged with a server
/// unchanged. Split into parts so the private tables stay shared; names keep the TypeScript spelling (SCREAMING_CASE
/// tables) so the two can be compared line by line, hence the naming ignores at the top of each part.
library;

import 'dart:convert' show jsonDecode;

part 'moderation/lexicon.dart';
part 'moderation/allow_data.dart';
part 'moderation/normalise.dart';
part 'moderation/lookalike_data.dart';
part 'moderation/fold_runs_data.dart';
part 'moderation/fold_multi_data.dart';
part 'moderation/indic_compose_data.dart';
part 'moderation/flag.dart';
part 'moderation/cue_data.dart';
part 'moderation/index.dart';
part 'moderation/tokenise.dart';
part 'moderation/threats.dart';
part 'moderation/find_flags.dart';
part 'moderation/identifiers.dart';
part 'moderation/link_finding.dart';
part 'moderation/link_address.dart';
part 'moderation/link_data.dart';
part 'moderation/link_site_data.dart';
part 'moderation/link_scan.dart';
part 'moderation/link_words.dart';
part 'moderation/link_host.dart';
part 'moderation/url_parse.dart';
part 'moderation/links.dart';
part 'moderation/names_data.dart';
part 'moderation/names.dart';
part 'moderation/moderate.dart';
part 'moderation/profile_fields.dart';
part 'moderation/facade.dart';
