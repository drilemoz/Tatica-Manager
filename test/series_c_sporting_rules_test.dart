import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/domain/player/player.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/competition/competition_match_result_engine.dart';
import 'package:tatica_manager/game/competition/division_progression_engine.dart';
import 'package:tatica_manager/game/competition/promotion_group_engine.dart';
import 'package:tatica_manager/game/league/league_engine.dart';

void main() {
  const id = 'br-series-c';
  final initial = CareerFactory.create(careerId: 'c-sport', careerName: 'Teste',
      manager: const ManagerProfile(displayName: 'Teste'), userClubId: 'br-club-041');
  final clean = MatchStatistics.fromJson({});
  CareerState finish(CareerState state) => state.copyWith(fixtures: state.fixtures.map((f) =>
      f.played ? f : f.copyWith(played: true, score: const MatchScore(0, 0),
          cardStatistics: f.competitionId == id ? clean : null)).toList());

  test('opening tiebreak uses red cards before yellow cards; legacy reads without stats', () {
    final clubs = initial.clubsForCompetition(id).take(2).toList();
    final fixture = MatchFixture(id: 'c-main', round: 1, homeClubId: clubs.first.id,
        awayClubId: clubs.last.id, date: DateTime(2026, 4, 1), competitionId: id,
        played: true, score: const MatchScore(0, 0),
        cardStatistics: MatchStatistics.fromJson({'homeRed': 1, 'awayYellow': 4}));
    expect(LeagueEngine.rebuildStandings(clubs, [fixture]).first.clubId, clubs.last.id);
    final yellow = fixture.copyWith(cardStatistics: MatchStatistics.fromJson({'awayYellow': 2}));
    expect(LeagueEngine.rebuildStandings(clubs, [yellow]).first.clubId, clubs.first.id);
    final restored = MatchFixture.fromJson(fixture.toJson());
    expect(restored.cardStatistics!.homeRed, 1);
    expect(MatchFixture.fromJson(fixture.toJson()..remove('cardStatistics')).cardStatistics, isNull);
  });

  test('quadrangular uses aggregate head-to-head before cards', () {
    final clubs = initial.clubsForCompetition(id).take(4).toList();
    MatchFixture match(int number, int home, int away, int hg, int ag, {int red = 0}) => MatchFixture(
      id: 'group-$number', round: number, homeClubId: clubs[home].id, awayClubId: clubs[away].id,
      date: DateTime(2026, 9, number), competitionId: id, stageId: PromotionGroupEngine.groupStage,
      played: true, score: MatchScore(hg, ag), cardStatistics: MatchStatistics.fromJson({'homeRed': red}));
    final games = [match(1, 0, 1, 2, 0, red: 1), match(2, 1, 0, 1, 0),
      match(3, 0, 2, 0, 2), match(4, 1, 2, 0, 1),
      match(5, 0, 3, 0, 0), match(6, 1, 3, 1, 1)];
    final table = LeagueEngine.rebuildStandings(clubs, games, stageId: PromotionGroupEngine.groupStage);
    expect(table[1].clubId, clubs[0].id);
    expect(table[2].clubId, clubs[1].id);
  });

  test('phase reset retains suspension and red count, does not repeat on repair', () {
    final player = initial.userClub.squad.first;
    final state = finish(initial);
    final current = state.competitionStateFor(id);
    final disciplined = state.withCompetitionState(current.copyWith(playerDiscipline: {
      player.id: const PlayerDiscipline(yellowCards: 2, redCards: 1, suspendedRounds: 1),
    }));
    final scheduled = DivisionProgressionEngine.schedulePlayoffs(disciplined);
    final after = scheduled.competitionStateFor(id).disciplineForPlayer(player.id);
    expect(after.yellowCards, 0);
    expect(after.redCards, 1);
    expect(after.suspendedRounds, 1);
    final missing = scheduled.fixtures.lastWhere((f) => f.stageId == PromotionGroupEngine.groupStage);
    final partial = scheduled.copyWith(fixtures: scheduled.fixtures.where((f) => f.id != missing.id).toList());
    final changed = partial.withCompetitionState(partial.competitionStateFor(id).copyWith(playerDiscipline: {
      player.id: after.copyWith(yellowCards: 1),
    }));
    final repaired = DivisionProgressionEngine.schedulePlayoffs(changed);
    expect(repaired.fixtures.map((f) => f.id).toSet(), scheduled.fixtures.map((f) => f.id).toSet());
    expect(repaired.fixtures.singleWhere((f) => f.id == missing.id).date, missing.date);
    expect(repaired.competitionStateFor(id).disciplineForPlayer(player.id).yellowCards, 1);
    expect(DivisionProgressionEngine.schedulePlayoffs(repaired), same(repaired));
    final historical = changed.copyWith(currentDate: missing.date.add(const Duration(days: 1)));
    expect(DivisionProgressionEngine.schedulePlayoffs(historical).fixtures.any((f) => f.id == missing.id), isFalse);
  });

  test('future final leg restored and tied final records penalties without extra goals', () {
    final groups = DivisionProgressionEngine.schedulePlayoffs(finish(initial));
    final finalState = DivisionProgressionEngine.schedulePlayoffs(finish(groups));
    final finals = finalState.fixturesForCompetition(id).where((f) => f.stageId == PromotionGroupEngine.finalStage).toList();
    final first = finals.singleWhere((f) => f.leg == 1).copyWith(played: true, score: const MatchScore(1, 1), cardStatistics: clean);
    final second = finals.singleWhere((f) => f.leg == 2);
    final partial = finalState.copyWith(fixtures: finalState.fixtures.where((f) => f.id != second.id).toList());
    final recovered = DivisionProgressionEngine.schedulePlayoffs(partial);
    expect(recovered.fixtures.singleWhere((f) => f.id == second.id).date, second.date);
    final result = MatchResult(fixtureId: second.id, homeClubId: second.homeClubId,
        awayClubId: second.awayClubId, score: const MatchScore(0, 0), events: const [], statistics: clean, seed: 123);
    final recorded = CompetitionMatchResultEngine.record(second, result, [first, second]);
    final restored = MatchFixture.fromJson(recorded.toJson());
    expect(restored.penaltyScore, isNotNull);
    expect(restored.penaltyScore!.home, isNot(restored.penaltyScore!.away));
    expect(restored.score!.display, '0 - 0');
    expect(PromotionGroupEngine.champion([restored, first]),
        restored.penaltyScore!.home > restored.penaltyScore!.away ? second.homeClubId : second.awayClubId);
    for (var seed = 0; seed < 100; seed++) {
      final score = CompetitionMatchResultEngine.shootout(seed);
      expect(score.home, isNot(score.away));
    }
  });
}
