import 'dart:math';

import '../../domain/match/match_models.dart';

abstract final class CompetitionTiebreak {
  static int drawKey(String value) => value.codeUnits.fold<int>(17,
      (hash, char) => ((hash * 31) ^ char) & 0x7fffffff);

  static int draw(String a, String b, String seed) {
    // Mix the club ID before the season seed to avoid alphabetical order.
    final x = Random(drawKey('$a|$seed|$a')).nextInt(0x7fffffff);
    final y = Random(drawKey('$b|$seed|$b')).nextInt(0x7fffffff);
    final result = x.compareTo(y);
    return result == 0 ? a.compareTo(b) : result;
  }

  static bool hasCompleteCards(Iterable<MatchFixture> fixtures) =>
      fixtures.where((f) => f.played).every((f) => f.cardStatistics != null);

  static Map<String, (int, int)> cards(Iterable<MatchFixture> fixtures) {
    final totals = <String, (int, int)>{};
    void add(String id, int red, int yellow) {
      final old = totals[id] ?? (0, 0);
      totals[id] = (old.$1 + red, old.$2 + yellow);
    }
    for (final f in fixtures) {
      final s = f.cardStatistics;
      if (!f.played || s == null) continue;
      add(f.homeClubId, s.homeRed, s.homeYellow);
      add(f.awayClubId, s.awayRed, s.awayYellow);
    }
    return totals;
  }

  static int compareCards(String a, String b, Map<String, (int, int)> totals) {
    final x = totals[a] ?? (0, 0);
    final y = totals[b] ?? (0, 0);
    final red = x.$1.compareTo(y.$1);
    return red != 0 ? red : x.$2.compareTo(y.$2);
  }
}
