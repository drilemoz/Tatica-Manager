import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/data/competition_catalog.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/domain/season/competition_state.dart';
import 'package:tatica_manager/domain/season/competition_season_record.dart';
import 'package:tatica_manager/game/competition/competition_match_result_engine.dart';
import 'package:tatica_manager/game/competition/competition_state_engine.dart';
import 'package:tatica_manager/game/competition/group_knockout_progression_engine.dart';
import 'package:tatica_manager/game/competition/group_knockout_schedule_engine.dart';
import 'package:tatica_manager/game/competition/lower_division_transition_plan.dart';

void main() {
  final d = CompetitionCatalog.seriesById('br-series-d');
  final c = CompetitionCatalog.seriesById('br-series-c');
  final clubs = seriesDClubSeeds2026.map((s) => s.toClub()).toList();
  final cards = MatchStatistics.fromJson({});
  final opening = GroupKnockoutScheduleEngine.opening(competition: d,
    orderedClubIds: d.clubIds, clubs: clubs, season: 2026);
  MatchFixture draw(MatchFixture f, List<MatchFixture> previous) =>
    CompetitionMatchResultEngine.record(f, MatchResult(fixtureId: f.id,
      homeClubId: f.homeClubId, awayClubId: f.awayClubId, score: const MatchScore(0, 0),
      events: const [], statistics: cards, seed: 27), previous);
  List<MatchFixture> next(List<MatchFixture> games) => GroupKnockoutProgressionEngine.nextFixtures(
    competition: d, orderedClubIds: d.clubIds, clubs: clubs, fixtures: games,
    season: 2026, currentDate: DateTime(2026, 4, 5));

  test('temporada completa: 610 partidas, chaves, seis acessos e JSON', () {
    final games = opening.map((f) => draw(f, [])).toList();
    for (final count in [64, 32, 16, 8, 8, 2]) {
      final scheduled = next(games);
      expect(scheduled, hasLength(count));
      expect(next([...games, ...scheduled]), isEmpty);
      for (final f in scheduled) {
        games.add(draw(f, games));
      }
    }
    expect(games, hasLength(610));
    expect(games.map((f) => f.id).toSet(), hasLength(610));
    expect(next(games), isEmpty);
    expect(games.where((f) => f.stageId == 'access-playoff' && f.penaltyScore != null), isEmpty);
    expect(games.where((f) => f.stageId != 'groups' && f.stageId != 'access-playoff' && f.leg == 2 && f.penaltyScore != null), hasLength(63));
    final restored = games.map((f) => MatchFixture.fromJson(f.toJson())).toList();
    final result = GroupKnockoutProgressionEngine.outcome(competition: d, orderedClubIds: d.clubIds,
      clubs: clubs, fixtures: restored, season: 2026)!;
    expect(result.rankedClubIds.toSet(), d.clubIds.toSet());
    expect(result.promotedClubIds, result.rankedClubIds.take(6).toList());
    final state = CompetitionStateEngine.rebuild(state: CompetitionSeasonState(competitionId: d.id,
      participantClubIds: d.clubIds), clubs: clubs, fixtures: restored);
    expect(state.completed, isTrue);
    expect(state.stages, hasLength(8));
    expect(state.standings.first.clubId, result.championId);
    expect(state.stages.first.standingsByGroup, hasLength(16));
    expect(next(games.skip(1).toList()), isEmpty);
    expect(GroupKnockoutProgressionEngine.outcome(competition: d, orderedClubIds: d.clubIds,
      clubs: clubs, fixtures: games.skip(1).toList(), season: 2026), isNull);
  });

  test('campanha considera jogos contra clubes fora da lista de ranqueamento', () {
    final f = opening.first.copyWith(played: true, score: const MatchScore(3, 1));
    final selected = clubs.where((club) => club.id == f.homeClubId).toList();
    final row = GroupKnockoutProgressionEngine.rank(selected, [f], seed: 'test').single;
    expect(row.points, 3);
    expect(row.goalDifference, 2);
    expect(row.played, 1);
  });

  test('playoff empatado favorece mandante da volta, mata-mata exige pênaltis', () {
    final games = opening.map((f) => draw(f, [])).toList();
    final legs = next(games).take(2).map((f) => f.copyWith(played: true, score: const MatchScore(1, 1))).toList();
    expect(GroupKnockoutProgressionEngine.winner(legs), isNull);
    expect(GroupKnockoutProgressionEngine.winner(legs, playoffAdvantage: true), legs.last.homeClubId);
    expect(GroupKnockoutProgressionEngine.winner([legs.first, legs.last.copyWith(penaltyScore: const MatchScore(4, 5))]), legs.last.awayClubId);
    expect(GroupKnockoutProgressionEngine.winner([legs.first, legs.first]), isNull);
  });

  test('transição C/D exige reposição de clubes registrados e não altera entradas', () {
    final upper = CompetitionSeasonRecord(season: 2026, competitionId: c.id,
      rankedClubIds: c.clubIds, promotedClubIds: c.clubIds.take(4).toList());
    final lower = CompetitionSeasonRecord(season: 2026, competitionId: d.id,
      rankedClubIds: d.clubIds, promotedClubIds: d.clubIds.take(6).toList());
    final reserve = ['reserve-1', 'reserve-2', 'reserve-3', 'reserve-4'];
    ({Set<String> upper, Set<String> lower}) plan(List<String> ids) => LowerDivisionTransitionPlan.plan(
      upperDefinition: c, lowerDefinition: d, upperOutcome: upper, lowerOutcome: lower,
      upperMembers: c.clubIds.toSet(), lowerMembers: d.clubIds.toSet(),
      registeredReserveIds: reserve.toSet(), qualifiedReserveIds: ids);
    expect(() => plan([]), throwsStateError);
    expect(() => plan([reserve.first, reserve.first, ...reserve.skip(2)]), throwsStateError);
    final membership = plan(reserve);
    expect(membership.upper, hasLength(24));
    expect(membership.lower, hasLength(96));
    expect(membership.upper.intersection(membership.lower), isEmpty);
    expect(membership.lower, containsAll(reserve));
    expect(c.clubIds, hasLength(20));
  });
}
