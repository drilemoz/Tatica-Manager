import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/domain/season/league_loading.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/career/career_league_planner.dart';
import 'package:tatica_manager/game/competition/competition_match_result_engine.dart';
import 'package:tatica_manager/game/competition/competition_state_engine.dart';
import 'package:tatica_manager/game/competition/division_progression_engine.dart';
import 'package:tatica_manager/game/season/season_engine.dart';

CareerState finish(CareerState initial) {
  var state = initial;
  for (var step = 0; step < 10; step++) {
    final games = <MatchFixture>[];
    for (final f in state.fixtures) {
      games.add(f.played ? f : CompetitionMatchResultEngine.record(f,
        MatchResult(fixtureId: f.id, homeClubId: f.homeClubId, awayClubId: f.awayClubId,
          score: const MatchScore(0, 0), events: const [],
          statistics: MatchStatistics.fromJson({}), seed: 27), games));
    }
    state = state.copyWith(fixtures: games, competitionStates: CompetitionStateEngine.rebuildAll(
      states: state.competitionStates, clubs: state.clubs, fixtures: games));
    if (state.seasonComplete) return state;
    final scheduled = DivisionProgressionEngine.schedulePlayoffs(state);
    expect(scheduled.fixtures.length, greaterThan(state.fixtures.length));
    state = scheduled;
  }
  throw StateError('Fases não concluídas.');
}

void main() {
  test('nova carreira D: grupos, save, 610 jogos, duas expansões e manutenção C/D', () {
    final initial = CareerFactory.create(careerId: 'd-career', careerName: 'D',
      manager: const ManagerProfile(displayName: 'Teste'), userClubId: 'br-club-061',
      leagueSetup: CareerLeaguePlanner.forPreset(userClubId: 'br-club-061', preset: CareerWorldPreset.fast));
    expect(initial.clubs, hasLength(156));
    expect(initial.primaryCompetitionId, 'br-series-d');
    expect(initial.totalUserRounds, 10);
    expect(initial.standings, hasLength(96));
    expect(initial.fixturesForCompetition('br-series-d'), hasLength(480));
    expect(initial.competitionStateFor('br-series-d').stages.first.standingsByGroup, hasLength(16));
    var state = CareerState.fromJson(initial.toJson());
    for (final expected in [24, 28, 28]) {
      final finished = finish(state);
      expect(finished.fixturesForCompetition('br-series-d'), hasLength(610));
      final membership = DivisionProgressionEngine.nextMembership(finished);
      if (finished.season == 2028) {
        final c = finished.competitionStateFor('br-series-c');
        expect(c.stages.first.standingsByGroup, hasLength(2));
        final descending = c.stages.first.standingsByGroup.values.expand((rows) => rows.skip(11)).map((r) => r.clubId).toSet();
        expect(descending, hasLength(6));
        expect(membership['br-series-d']!.containsAll(descending), isTrue);
      }
      expect(membership['br-series-c'], hasLength(expected));
      expect(membership['br-series-d'], hasLength(96));
      expect(membership.values.expand((ids) => ids).toSet(), hasLength(136 + expected));
      state = SeasonEngine.advance(finished.copyWith(currentDate: DateTime(finished.season, 12, 31)));
      state = CareerState.fromJson(state.toJson());
      expect(state.clubs, hasLength(136 + expected));
      expect(state.clubs.map((c) => c.id).toSet(), hasLength(state.clubs.length));
      expect(state.clubIdsForCompetition('br-series-c'), hasLength(expected));
      expect(state.fixturesForCompetition('br-series-d'), hasLength(480));
      expect(state.competitionStateFor('br-series-d').stages.first.standingsByGroup, hasLength(16));
      expect(state.clubIdsForCompetition(state.primaryCompetitionId), contains(state.userClubId));
      expect(state.competitionHistory.where((r) => r.competitionId == 'br-series-d').last.promotedClubIds, hasLength(6));
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
