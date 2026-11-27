// ignore_for_file: non_constant_identifier_names

part of '../moderation.dart';

// ---------- threats ----------
class _Rule {
  _Rule(this.re, this.severity, this.lang);
  final RegExp re;
  final Severity severity;
  final String lang;
}

_Rule _T(String src, String lang, [Severity severity = Severity.high]) => _Rule(RegExp(src, caseSensitive: false, unicode: true), severity, lang);

final List<_Rule> _THREATS = [
  _T(
    r"\b(?:i(?:'|’)?ll|i\s*will|i\s*am\s*going\s*to|i(?:'|’)?m\s*(?:going\s*to|gonna)|im\s*gonna|i\s*gonna|gonna|we(?:'|’)?ll|we\s*will|i\s*(?:wanna|want\s*to)|imma)\s+(?:fucking\s+|really\s+|just\s+|literally\s+)?(?:kill|murder|stab|shoot|rape|strangle|choke|behead|burn|bomb|torture|slaughter|lynch|beat\s+up|beat|hurt|destroy|end|find|hunt|ruin)\s+(?:you|u|ya|ur|your|yourself|him|her|them|ur\s+family|your\s+family)\b",
    "en",
    Severity.high,
  ),
  _T(r"\bk[\s.]+y[\s.]+s\b|\bkill\s+all\s+(?:the\s+)?(?:jews|muslims|blacks|gays|whites|women|immigrants|christians|hindus)\b", "en", Severity.high),
  _T(
    r"\b(?:kill|hang|shoot|stab)\s+(?:yourself|urself|ur\s*self)\b|\bkys\b|\bgo\s+(?:die|kill\s+yourself|hang\s+yourself)\b|\bhope\s+(?:you|u)\s+(?:die|get\s+(?:cancer|raped|killed))\b|\b(?:you|u)(?:'|’)?\s*(?:are|r|re)\s+(?:dead|going\s+to\s+die)\b|\b(?:you|u)\s+(?:will|gonna)\s+(?:die|pay|regret)\b|\bi\s+know\s+where\s+(?:you|u)\s+live\b|\brape\s+(?:you|u|her|him|them)\b|\byou\s+deserve\s+to\s+die\b",
    "en",
    Severity.high,
  ),
  _T(
    r"(?:তোকে|তোমাকে|তোদের|তোর\s+পরিবারকে|তোরে)\s*(?:মেরে\s*ফেলব(?:ো)?|খুন\s*করব(?:ো)?|কেটে\s*ফেলব(?:ো)?|মারব(?:ো)?|মেরে\s*দেব(?:ো)?|জানে\s*মারব(?:ো)?|ধর্ষণ\s*করব(?:ো)?|রেপ\s*করব(?:ো)?)|(?:মেরে\s*ফেলব(?:ো)?|খুন\s*করে\s*ফেলব(?:ো)?|কেটে\s*ফেলব(?:ো)?)\s*(?:তোকে|তোরে)|মর(?:ে\s*যা|গে\s*যা|গে)\s*তুই|আত্মহত্যা\s*কর(?:ো|ুন)?(?![\u0980-\u09FF])",
    "bn",
    Severity.high,
  ),
  _T(
    r"\b(?:tore|toke|tomake|tor|toder|tumake)\s+(?:ma+i?r[ae]?\s*fe+lb[oa]|mere?\s*fe+lb[oa]|ma+rb[oa]|ma+iro?\s*felbo|khun\s*korb[oa]|kete?\s*fe+lb[oa]|kete?\s*dibo|jane\s*mere?\s*dibo|jaan\s*(?:se\s*)?mar+b[oa]|rape\s*korb[oa])\b|\b(?:ma+i?re?\s*fe+lb[oa]|khun\s*korb[oa])\s+(?:tore|toke|tomake)\b|\bmor\s*(?:ge|je)\s*(?:ja|tui)\b|\batmohotta\s*(?:kor|koro)\b",
    "bn-latn",
    Severity.high,
  ),
  _T(
    r"\b(?:tujhe|tujhko|tumhe|tumko|tere\s+ko|usko)\s+(?:maar\s*dunga|maar\s*daalunga|jaan\s*se\s*maar|jaan\s*se\s*maar\s*dunga|kaat\s*dunga|khatam\s*kar\s*dunga|goli\s*maar\s*dunga|thok\s*dunga|rape\s*karunga)\b|\bmar\s*ja\b|\bmarr?\s*jaa\b|\bjaan\s*se\s*maar\s*dunga\b",
    "hi-latn",
    Severity.high,
  ),
  _T(r"(?:तुझे|तुमको|तेरे\s*को)\s*(?:मार\s*दूँगा|मार\s*दूंगा|जान\s*से\s*मार\s*दूंगा|काट\s*दूंगा|खत्म\s*कर\s*दूंगा)|मर\s*जा", "hi", Severity.high),
  _T(
    r"\b(?:te\s+voy\s+a\s+(?:matar|violar|romper\s+la\s+cara)|voy\s+a\s+matarte|te\s+voy\s+a\s+(?:cortar|reventar)|mu[eé]rete|m[aá]tate|ojal[aá]\s+te\s+mueras|te\s+mato)\b",
    "es",
    Severity.high,
  ),
  _T(
    r"\b(?:vou\s+te\s+(?:matar|estuprar|f[ou]der)|vou\s+matar\s+voc[eê]|morra\s+(?:logo|agora|seu|sua|desgra[cç]ad[oa]|vagabund[oa]|filh[oa]\s+da\s+puta)|se\s+mata|espero\s+que\s+(?:voc[eê]\s+)?morra)\b",
    "pt",
    Severity.high,
  ),
  _T(r"\b(?:je\s+vais\s+te\s+(?:tuer|violer|crever|buter)|cr[eè]ve|va\s+te\s+pendre|suicide-toi)\b", "fr", Severity.high),
  _T(r"\b(?:ich\s+(?:bring|werde)\s+dich\s+um|ich\s+(?:t[oö]te|ermorde|vergewaltige)\s+dich|stirb|bring\s+dich\s+um|ich\s+kill\s+dich)\b", "de", Severity.high),
  _T(r"(?:سأقتلك|ساقتلك|اقتلك|انتحر|موت\s+يا)|\b(?:hakatlak|hamoutak|ana\s+hakhodak)\b", "ar", Severity.high),
];

List<Flag> _findThreats(String text) {
  final out = <Flag>[];
  for (final r in _THREATS) {
    for (final m in r.re.allMatches(text)) {
      final s = m[0]!;
      if (s.isEmpty) continue;
      out.add(
        Flag(start: m.start, end: m.start + s.length, category: Category.threat, severity: r.severity, lang: r.lang, term: s.toLowerCase(), kind: 'threat'),
      );
    }
  }
  return out;
}

// ---------- degrading and hateful phrases ----------
// Generalisations that no single word gives away ("women are property", "get back in the kitchen").
final List<_Rule> _PHRASES = [
  _T(
    r"\b(?:all\s+|most\s+)?(?:women|girls|females|chicks|feminists|wives)\s+(?:are|r)\s+(?:all\s+|just\s+|only\s+|so\s+)?(?:good\s+for\s+nothing|only\s+good\s+for\s+(?:sex|cooking|cleaning)|sluts?|whores?|bitches|hoes|stupid|dumb|inferior|worthless|trash|garbage|property|objects?|sex\s+objects?|cattle|animals|useless|subhuman)\b",
    "en",
    Severity.medium,
  ),
  _T(
    r"\b(?:women|girls|females|chicks|feminists|wives)\s+(?:belong|should\s+(?:stay|be))\s+(?:in|to)\s+(?:the\s+)?(?:kitchen|bedroom)\b|\b(?:get|go)\s+back\s+(?:in|to)\s+(?:the\s+)?kitchen\b|\bbarefoot\s+and\s+pregnant\b|\b(?:women|girls|females)\s+(?:don'?t|do\s+not|shouldn'?t|should\s+not)\s+deserve\s+(?:rights|to\s+vote|opinions)\b|\bwomen\s+(?:should|must)\s+(?:obey|submit\s+to|serve)\s+(?:men|their\s+husbands?|me)\b|\bshut\s+(?:up|ur\s+mouth|your\s+mouth)\s+(?:woman|girl|female)\b",
    "en",
    Severity.medium,
  ),
  _T(
    r"\b(?:jews|muslims|blacks|asians|gays|lesbians|trans\s+people|transgender\s+people|immigrants|mexicans|arabs|christians|hindus|whites|disabled\s+people)\s+(?:are|r)\s+(?:all\s+|just\s+)?(?:animals|vermin|subhuman|filth|scum|a\s+disease|cancer|parasites|rats|cockroaches|savages|inferior|trash)\b|\bgo\s+back\s+to\s+(?:your|ur)\s+(?:own\s+)?(?:country|continent)\b",
    "en",
    Severity.high,
  ),
];

List<Flag> _findPhrases(String text) {
  final out = <Flag>[];
  for (final r in _PHRASES) {
    for (final m in r.re.allMatches(text)) {
      final s = m[0]!;
      if (s.isEmpty) continue;
      out.add(Flag(start: m.start, end: m.start + s.length, category: Category.hate, severity: r.severity, lang: r.lang, term: s.toLowerCase(), kind: 'word'));
    }
  }
  return out;
}
