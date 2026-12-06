import 'dart:math';

import '../../domain/match/match_models.dart';
import 'promotion_group_engine.dart';
import 'staged_cup_rules.dart';
import 'group_knockout_progression_engine.dart';

abstract final class CompetitionMatchResultEngine {
  static MatchFixture record(MatchFixture fixture, MatchResult result,
      List<MatchFixture> fixtures) {
    final seriesC = fixture.competitionId == 'br-series-c';
    final seriesD = fixture.competitionId == 'br-series-d';
    final cup = fixture.competitionId == NationalCupRules.rules2026.competitionId;
    final played = fixture.copyWith(played: true, score: result.score,
        cardStatistics: (seriesC || seriesD || cup) ? result.statistics : null);
    if (cup) {
      final phases = NationalCupRules.forSeason(fixture.date.year).phases.where((p) => p.id == fixture.stageId);
      if (phases.length != 1) return played;
      if (phases.single.legs == 1) {
        return result.score.home == result.score.away
            ? played.copyWith(penaltyScore: shootout(result.seed)) : played;
      }
    }
    final knockout = cup || (seriesC && fixture.stageId == PromotionGroupEngine.finalStage) ||
        (seriesD && GroupKnockoutProgressionEngine.stages.contains(fixture.stageId) && fixture.stageId != 'access-playoff');
    if (!knockout || fixture.leg != 2) return played;
    final first = fixtures.where((f) => f.stageId == fixture.stageId &&
        f.competitionId == fixture.competitionId && f.tieId == fixture.tieId &&
        f.leg == 1 && f.played && f.score != null &&
        f.homeClubId == fixture.awayClubId && f.awayClubId == fixture.homeClubId).toList();
    if (first.length != 1) return played;
    final opening = first.single.score!;
    if (opening.home + result.score.away != opening.away + result.score.home) return played;
    return played.copyWith(penaltyScore: shootout(result.seed));
  }

  /// Simulated kicks, kept separate from the regulation-time score.
  static MatchScore shootout(int seed) {
    final random = Random(seed);
    int kick() => random.nextDouble() < .76 ? 1 : 0;
    var home = 0;
    var away = 0;
    for (var i = 0; i < 5; i++) {
      home += kick();
      if (home > away + 5 - i || away > home + 4 - i) return MatchScore(home, away);
      away += kick();
      if ((home - away).abs() > 4 - i) return MatchScore(home, away);
    }
    while (home == away) {
      home += kick();
      away += kick();
    }
    return MatchScore(home, away);
  }
}
