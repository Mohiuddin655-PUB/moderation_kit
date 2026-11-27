/// Text moderation on the phone, for any app: `Moderation.i.detect(text)`. The word list comes as JSON
/// (`Moderation.i.load`), so an app keeps and grows its own.
library;

export 'src/moderation.dart'
    show Category, FieldCheck, FieldKind, Flag, LinkFinding, LinkOverride, LinkVerdict, Moderated, Moderation, Severity;
