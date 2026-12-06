import '../../domain/match/match_models.dart';
import '../../domain/season/career_state.dart';
import '../../domain/season/competition_season_record.dart';
import 'national_cup_engine.dart';
import 'staged_cup_rules.dart';

/// Read-only competition summary. The target is based on the frozen season
/// ranking, so transfers and reputation changes cannot move the goalposts.
abstract final class NationalCupProgress {
  static String label(String id) => switch (id) {
    'phase-1' => 'Primeira fase', 'phase-2' => 'Segunda fase',
    'phase-3' => 'Terceira fase', 'phase-4' => 'Quarta fase',
    'phase-5' => 'Quinta fase', 'round-16' => 'Oitavas de final',
    'quarterfinal' => 'Quartas de final', 'semifinal' => 'Semifinais',
    'final' => 'Final', _ => id,
  };

  /// Score of a completed tie, in the orientation of the displayed fixture.
  /// An opening leg never decides a two-leg tie, even after the return is saved.
  static ({MatchScore aggregate, String winnerId})? decidedTie(
      MatchFixture fixture, List<MatchFixture> fixtures) {
    if (fixture.competitionId != NationalCupEngine.rules.competitionId ||
        fixture.tieId == null || !fixture.played) {
      return null;
    }
    final phases = NationalCupRules.forSeason(fixture.date.year).phases;
    final index = phases.indexWhere((p) => p.id == fixture.stageId);
    if (index < 0 || fixture.leg != phases[index].legs) return null;
    final games = fixtures.where((f) => f.competitionId == fixture.competitionId &&
        f.stageId == fixture.stageId && f.tieId == fixture.tieId &&
        f.date.year == fixture.date.year).toList();
    final winner = NationalCupEngine.winner(games, phases[index].legs);
    if (winner == null) return null;
    var home = 0;
    var away = 0;
    for (final f in games) {
      final sameHome = f.homeClubId == fixture.homeClubId;
      home += sameHome ? f.score!.home : f.score!.away;
      away += sameHome ? f.score!.away : f.score!.home;
    }
    return (aggregate: MatchScore(home, away), winnerId: winner);
  }

  static int? targetPhase(CareerState career, String clubId) {
    final plan = career.competitionStateOrNull(NationalCupEngine.rules.competitionId)?.nationalCupQualification;
    if (plan == null) return null;
    final phases = NationalCupRules.forSeason(plan.season).phases;
    final entry = phases.indexWhere((p) => plan.entries[p.id]?.contains(clubId) ?? false);
    if (entry < 0) return null;
    final rank = plan.rankedClubIds.indexOf(clubId) + 1;
    final target = rank <= 4 ? 8 : rank <= 8 ? 7 : rank <= 16 ? 6 :
      rank <= 32 ? 5 : rank <= 64 ? 4 : entry + 1;
    return target.clamp(entry + 1, 8).toInt();
  }

  static String objectiveStatus(CareerState career, String clubId) {
    final target = targetPhase(career, clubId);
    if (target == null) return 'Não classificado';
    final stages = career.competitionStateFor(NationalCupEngine.rules.competitionId).stages;
    final entered = stages.where((s) => s.participantClubIds.contains(clubId)).toList();
    if (entered.isEmpty) return 'Aguardando estreia';
    final last = entered.last;
    if (last.index >= target) return 'Meta atingida';
    final phase = NationalCupRules.forSeason(career.season).phases[last.index];
    final games = career.fixturesForCompetition(NationalCupEngine.rules.competitionId)
        .where((f) => f.stageId == last.id && (f.homeClubId == clubId || f.awayClubId == clubId)).toList();
    final winner = NationalCupEngine.winner(games, phase.legs);
    if (winner != null && winner != clubId) return 'Meta não atingida';
    return 'Em disputa';
  }

  /// Small, non-cumulative adjustment to the primary league assessment.
  static int confidenceAdjustment(CareerState career, String clubId) =>
      switch (objectiveStatus(career, clubId)) {
        'Meta atingida' => 5,
        'Meta não atingida' => -5,
        _ => 0,
      };

  /// Historical ranking stores elimination bands, not exact league positions.
  static String historicalPhase(CompetitionSeasonRecord record, String clubId) {
    final index = record.rankedClubIds.indexOf(clubId);
    if (index < 0) return 'Não participou';
    if (index == 0) return 'Campeão';
    if (index == 1) return 'Vice-campeão';
    var end = 2;
    for (final phase in NationalCupRules.forSeason(record.season).phases.reversed.skip(1)) {
      end += phase.ties;
      if (index < end) return label(phase.id);
    }
    return 'Participou';
  }
}
