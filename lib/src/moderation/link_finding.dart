part of '../moderation.dart';

// =====================================================================================================
// links.ts
// =====================================================================================================

enum LinkVerdict { ok, suspicious, blocked }

class LinkFinding {
  LinkFinding({
    required this.start,
    required this.end,
    required this.url,
    required this.host,
    required this.verdict,
    required this.reasons,
    required this.score,
  });

  final int start;
  final int end;
  final String url;
  final String host;
  LinkVerdict verdict;
  List<String> reasons;
  final int score;

  @override
  String toString() => 'LinkFinding($start-$end $url host=$host ${verdict.name} $reasons score=$score)';
}
