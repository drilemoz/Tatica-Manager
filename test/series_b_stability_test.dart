import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/domain/player/player.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/domain/season/league_loading.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/career/career_league_planner.dart';
import 'package:tatica_manager/game/competition/competition_state_engine.dart';
import 'package:tatica_manager/game/competition/division_progression_engine.dart';
import 'package:tatica_manager/game/league/league_engine.dart';
import 'package:tatica_manager/game/lineup/lineup_engine.dart';
import 'package:tatica_manager/game/match/match_career_impact_engine.dart';

void main() {
  test('playoffs never change a two-club regular-season tiebreak', () {
    final clubs = clubSeeds.take(2).map((seed) => seed.toClub()).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    final regular = MatchFixture(id: 'regular', round: 1,
      homeClubId: clubs.first.id, awayClubId: clubs.last.id,
      date: DateTime(2026, 4, 1), played: true, score: const MatchScore(0, 0));
    final playoff = MatchFixture(id: 'playoff', round: 39,
      homeClubId: clubs.last.id, awayClubId: clubs.first.id,
      date: DateTime(2026, 11, 1), played: true, score: const MatchScore(5, 0),
      stageId: DivisionProgressionEngine.playoffStage);
    final table = LeagueEngine.rebuildStandings(clubs, [regular, playoff]);
    expect(table.first.clubId, clubs.first.id);
    expect(table.map((row) => row.points), [1, 1]);
    expect(table.map((row) => row.played), [1, 1]);
  });

  test('future missing playoff leg is restored without duplicating results', () {
    final initial = CareerFactory.create(careerId: 'stability', careerName: 'Teste',
      manager: const ManagerProfile(displayName: 'Teste'), userClubId: 'br-club-021',
      leagueSetup: CareerLeaguePlanner.forPreset(userClubId: 'br-club-021', preset: CareerWorldPreset.fast));
    final regular = initial.fixtures.map((f) => f.copyWith(played: true, score: const MatchScore(0, 0))).toList();
    final scheduled = DivisionProgressionEngine.schedulePlayoffs(initial.copyWith(fixtures: regular));
    final missing = scheduled.fixtures.lastWhere((f) => f.stageId == DivisionProgressionEngine.playoffStage && f.leg == 2);
    final partial = CareerState.fromJson(scheduled.copyWith(fixtures: scheduled.fixtures.where((f) => f.id != missing.id).toList()).toJson());
    final repaired = DivisionProgressionEngine.schedulePlayoffs(partial);
    expect(repaired.fixtures.map((f) => f.id).toSet(), scheduled.fixtures.map((f) => f.id).toSet());
    expect(repaired.fixtures.singleWhere((f) => f.id == missing.id).date, missing.date);
    expect(DivisionProgressionEngine.schedulePlayoffs(repaired), same(repaired));
    final firstLegPlayed = repaired.fixtures.map((f) => f.stageId == DivisionProgressionEngine.playoffStage && f.leg == 1
        ? f.copyWith(played: true, score: const MatchScore(1, 0)) : f).toList();
    final b = CompetitionStateEngine.rebuild(state: repaired.competitionStateFor('br-series-b'), clubs: repaired.clubs, fixtures: firstLegPlayed);
    expect(b.stages.singleWhere((stage) => stage.id == DivisionProgressionEngine.playoffStage).roundIndex, 1);
    expect(b.completed, isFalse);
    final tie = firstLegPlayed.where((f) => f.tieId == missing.tieId).map((f) => f.copyWith(played: true, score: const MatchScore(0, 0))).toList();
    final higher = tie.singleWhere((f) => f.leg == 2).homeClubId;
    final lower = tie.singleWhere((f) => f.leg == 1).homeClubId;
    expect(DivisionProgressionEngine.playoffWinner(tie, higher, lower), higher);
    expect(DivisionProgressionEngine.playoffWinner([tie.first, tie.first], higher, lower), isNull);
  });

  test('suspension from regular phase is served in a playoff of the same league', () {
    final career = CareerFactory.create(careerId: 'discipline', careerName: 'Teste',
      manager: const ManagerProfile(displayName: 'Teste'), userClubId: 'br-club-021');
    final clubs = career.clubsForCompetition('br-series-b').take(2).toList();
    final home = clubs.first;
    final player = home.squad.first;
    final discipline = {player.id: const PlayerDiscipline(suspendedRounds: 1)};
    final starters = LineupEngine.autoSelect(home.squad, career.formation,
      competitionSuspendedPlayerIds: discipline.keys.toSet());
    expect(starters, isNot(contains(player.id)));
    final result = MatchResult(fixtureId: 'playoff', homeClubId: home.id,
      awayClubId: clubs.last.id, score: const MatchScore(0, 0), events: const [],
      statistics: MatchStatistics.fromJson({}), seed: 1);
    final impact = MatchCareerImpactEngine.apply(clubs: clubs, result: result,
      participantsByClub: {home.id: starters.toSet()}, startersByClub: {home.id: starters.toSet()},
      competitionPlayerStats: const {}, competitionPlayerDiscipline: discipline);
    expect(impact.competitionPlayerDiscipline[player.id]!.suspendedRounds, 0);
    expect(impact.competitionPlayerStats[player.id], isNull);
  });
}
