import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/domain/player/player.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/domain/season/league_loading.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/career/career_league_planner.dart';
import 'package:tatica_manager/game/competition/competition_simulation_engine.dart';
import 'package:tatica_manager/game/competition/competition_state_engine.dart';
import 'package:tatica_manager/game/competition/competition_match_result_engine.dart';
import 'package:tatica_manager/game/competition/division_progression_engine.dart';
import 'package:tatica_manager/game/competition/national_cup_career_engine.dart';
import 'package:tatica_manager/game/competition/national_cup_engine.dart';
import 'package:tatica_manager/game/competition/staged_cup_rules.dart';
import 'package:tatica_manager/game/season/season_engine.dart';
import 'package:tatica_manager/game/season/daily_career_engine.dart';

const cupId = NationalCupCareerEngine.id;
CareerState create({bool cup = true, String userClubId = 'br-club-001'}) => CareerFactory.create(
  careerId: 'cup-test', careerName: 'Copa',
  manager: const ManagerProfile(displayName: 'Teste'), userClubId: userClubId,
  leagueSetup: CareerLeaguePlanner.forPreset(userClubId: userClubId, preset: CareerWorldPreset.broad),
  experimentalNationalCup: cup,
);
CareerState reload(CareerState state) => CareerState.fromJson(jsonDecode(jsonEncode(state.toJson())) as Map<String,dynamic>);

CareerState finish(CareerState initial) {
  var state = initial;
  for (var step = 0; step < 16; step++) {
    final games = <MatchFixture>[];
    for (final f in state.fixtures) {
      games.add(f.played ? f : CompetitionMatchResultEngine.record(f,
        MatchResult(fixtureId:f.id, homeClubId:f.homeClubId, awayClubId:f.awayClubId,
          score: const MatchScore(0,0), events: const [],
          statistics: MatchStatistics.fromJson({}), seed: 123), games));
    }
    state = state.copyWith(fixtures: games, competitionStates: CompetitionStateEngine.rebuildAll(
      states: state.competitionStates, clubs: state.clubs, fixtures: games));
    if (state.seasonComplete) return state;
    final next = NationalCupCareerEngine.schedule(DivisionProgressionEngine.schedulePlayoffs(state));
    expect(next.fixtures.length, greaterThan(state.fixtures.length));
    state = reload(next);
  }
  throw StateError('Temporada incompleta.');
}
void main() {
  test('carreira antiga não recebe Copa; opção interna preserva clubes e sorteio', () {
    final legacy = create(cup: false);
    expect(NationalCupCareerEngine.schedule(reload(legacy)).fixturesForCompetition(cupId), isEmpty);
    final initial = create();
    final loaded = reload(initial);
    expect(initial.clubs.map((c) => c.id), legacy.clubs.map((c) => c.id));
    expect(loaded.clubIdsForCompetition(cupId), hasLength(126));
    expect(loaded.fixturesForCompetition(cupId), hasLength(14));
    expect(loaded.competitionStateFor(cupId).nationalCupQualification!.toJson(),
      initial.competitionStateFor(cupId).nationalCupQualification!.toJson());
    expect(NationalCupCareerEngine.schedule(loaded).fixtures.length, loaded.fixtures.length);
    expect(loaded.seasonComplete, isFalse);
  });
  test('reconcilia dados derivados da fase sem alterar sorteio ou disciplina', () {
    final initial = create();
    final cup = initial.competitionStateFor(cupId);
    final stage = cup.stages.single;
    final damaged = initial.withCompetitionState(cup.copyWith(
      stageIndex: 8,
      stages: [stage.copyWith(roundIndex: 1, participantClubIds: const [])],
    ));
    final repaired = NationalCupCareerEngine.schedule(reload(damaged));
    final result = repaired.competitionStateFor(cupId);
    expect(result.stageIndex, cup.stageIndex);
    expect(result.stages.single.toJson(), stage.toJson());
    expect(result.nationalCupQualification!.toJson(), cup.nationalCupQualification!.toJson());
    expect(repaired.fixtures.map((f) => f.id), initial.fixtures.map((f) => f.id));
    expect(NationalCupCareerEngine.schedule(repaired), same(repaired));
  });
  test('teste da Copa exige Mundo amplo, sem mudar presets regulares', () {
    for (final preset in CareerWorldPreset.values) {
      final setup = CareerLeaguePlanner.forPreset(userClubId: 'br-club-001', preset: preset);
      expect(CareerLeaguePlanner.supportsNationalCupTest(setup), preset == CareerWorldPreset.broad);
      expect(setup.isLoaded(cupId), isFalse);
    }
    expect(() => CareerFactory.create(careerId: 'invalid', careerName: 'Teste',
      manager: const ManagerProfile(displayName: 'Teste'), userClubId: 'br-club-001',
      experimentalNationalCup: true), throwsArgumentError);
  });
  test('CPU usa motor de partida e protege jogo do usuário', () {
    final initial = create();
    final opening = initial.fixturesForCompetition(cupId).first;
    // Exercise the normal user protection with a club already in the opening.
    final state = initial.copyWith(userClubId: opening.homeClubId, currentDate: opening.date);
    final result = CompetitionSimulationEngine.resolveCpuFixturesThroughDate(state,
      throughDate: opening.date, protectUserFixtures: true);
    expect(result.fixtures.singleWhere((f) => f.id == opening.id).played, isFalse);
    expect(result.fixturesForCompetition(cupId).any((f) => f.played), isTrue);
    final resolved = CompetitionSimulationEngine.resolveCpuFixturesThroughDate(result,
      throughDate: opening.date, protectUserFixtures: false);
    expect(resolved.fixtures.singleWhere((f) => f.id == opening.id).played, isTrue);
  });
  test('avanço diário real resolve CPU e persiste a partida do usuário', () {
    final initial = create();
    final opening = initial.fixturesForCompetition(cupId).first;
    final userCareer = create(userClubId: opening.homeClubId);
    final state = userCareer.copyWith(
      currentDate: DateTime(opening.date.year, opening.date.month, opening.date.day - 1));
    final advanced = DailyCareerEngine.advance(state).state;
    final restored = reload(advanced);
    expect(restored.currentDate, DateTime(opening.date.year, opening.date.month, opening.date.day));
    expect(restored.fixtures.singleWhere((f) => f.id == opening.id).played, isFalse);
    expect(restored.nextUserFixture?.id, opening.id);
    expect(restored.isMatchDay, isTrue);
    final cpuDay = DailyCareerEngine.advance(initial.copyWith(
      currentDate: DateTime(opening.date.year, opening.date.month, opening.date.day))).state;
    expect(cpuDay.fixtures.singleWhere((f) => f.id == opening.id).played, isTrue);
  }, timeout: const Timeout(Duration(minutes: 3)));
  test('2026 a 2028: calendário global, conclusão e virada sem duplicar clubes', () {
    var state = create();
    for (final year in [2026, 2027, 2028]) {
      final rules = NationalCupRules.forSeason(year)..validate();
      final done = finish(state);
      final games = done.fixturesForCompetition(cupId);
      expect(games, hasLength(year == 2026 ? 155 : 157));
      expect(done.clubIdsForCompetition(cupId), hasLength(year == 2026 ? 126 : 128));
      expect(games.map((f) => f.id).toSet(), hasLength(rules.totalMatches));
      expect(NationalCupEngine.champion(games), isNotNull);
      expect(games.singleWhere((f) => f.stageId == 'final').neutralVenue, isTrue);
      for (final c in done.clubs) {
        final fixtures = done.fixtures.where((f) => f.homeClubId == c.id || f.awayClubId == c.id).toList()
          ..sort((a,b) => a.date.compareTo(b.date));
        for (var i = 1; i < fixtures.length; i++) {
          final a = fixtures[i-1].date; final b = fixtures[i].date;
          expect(DateTime.utc(b.year,b.month,b.day).difference(DateTime.utc(a.year,a.month,a.day)).inDays,
            greaterThanOrEqualTo(3));
        }
      }
      state = reload(SeasonEngine.advance(done.copyWith(currentDate: DateTime(year,12,31))));
      expect(state.season, year+1);
      expect(state.fixturesForCompetition(cupId), hasLength(18));
      expect(state.competitionHistory.singleWhere((r) => r.competitionId == cupId && r.season == year).rankedClubIds,
        hasLength(rules.totalParticipants));
    }
  }, timeout: const Timeout(Duration(minutes: 8)));
  test('cartões zerados apenas na entrada da semifinal, suspensão preservada', () {
    var state = create();
    final playerId = state.clubs.first.squad.first.id;
    for (var phase = 0; phase <= 6; phase++) {
      final games = state.fixtures.map((f) => f.competitionId != cupId || f.played ? f :
        f.copyWith(played:true, score:const MatchScore(1,0), penaltyScore: const MatchScore(4,3))).toList();
      final cup = NationalCupEngine.rebuild(state.competitionStateFor(cupId), games);
      state = state.copyWith(fixtures:games, competitionStates:[for (final c in state.competitionStates)
        if (c.competitionId == cupId) cup.copyWith(playerDiscipline:{playerId:const PlayerDiscipline(yellowCards:2,suspendedRounds:1)}) else c]);
      state = NationalCupCareerEngine.schedule(state);
      final discipline = state.competitionStateFor(cupId).disciplineForPlayer(playerId);
      expect(discipline.yellowCards, phase == 6 ? 0 : 2);
      expect(discipline.suspendedRounds, 1);
    }
  });
}
