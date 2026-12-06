import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/domain/season/league_loading.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/career/career_league_planner.dart';
import 'package:tatica_manager/game/competition/competition_state_engine.dart';
import 'package:tatica_manager/game/competition/division_progression_engine.dart';
import 'package:tatica_manager/game/competition/promotion_group_engine.dart';
import 'package:tatica_manager/data/competition_catalog.dart';
import 'package:tatica_manager/game/season/season_engine.dart';

void main() {
  test('B jogável, calendário, playoffs, persistência e troca de quatro clubes', () {
    final initial = CareerFactory.create(
      careerId: 'division-test', careerName: 'Teste',
      manager: const ManagerProfile(displayName: 'Teste'),
      userClubId: 'br-club-021',
      leagueSetup: CareerLeaguePlanner.forPreset(userClubId: 'br-club-021', preset: CareerWorldPreset.fast),
    );
    expect(initial.primaryCompetitionId, 'br-series-b');
    expect(initial.clubs, hasLength(60));
    expect(initial.fixtures, hasLength(950));
    expect(initial.leagueSetup.levelFor('br-series-a'), LeagueLoadLevel.background);
    final regular = initial.fixtures.map((f) => f.copyWith(played: true, score: const MatchScore(0, 0))).toList();
    final state = initial.copyWith(fixtures: regular, competitionStates: CompetitionStateEngine.rebuildAll(states: initial.competitionStates, clubs: initial.clubs, fixtures: regular));
    expect(state.seasonComplete, isFalse);
    final scheduled = DivisionProgressionEngine.schedulePlayoffs(state);
    expect(scheduled.fixtures, hasLength(978));
    expect(DivisionProgressionEngine.schedulePlayoffs(scheduled).fixtures, hasLength(978));
    final b = scheduled.standingsFor('br-series-b');
    final playoffs = scheduled.fixtures.where((f) => f.stageId == DivisionProgressionEngine.playoffStage).toList();
    expect(playoffs.where((f) => f.leg == 2).map((f) => f.homeClubId).toSet(), {b[2].clubId, b[3].clubId});
    expect(playoffs.every((f) => f.date.year == initial.season), isTrue);
    final groupsComplete = scheduled.copyWith(fixtures: scheduled.fixtures.map((f) => f.copyWith(played: true, score: const MatchScore(0, 0))).toList());
    expect(groupsComplete.seasonComplete, isFalse);
    final withFinal = DivisionProgressionEngine.schedulePlayoffs(groupsComplete);
    expect(withFinal.fixtures, hasLength(980));
    final all = withFinal.fixtures.map((f) => f.copyWith(played: true, score: const MatchScore(0, 0))).toList();
    final finished = CareerState.fromJson(withFinal.copyWith(fixtures: all, competitionStates: CompetitionStateEngine.rebuildAll(states: withFinal.competitionStates, clubs: withFinal.clubs, fixtures: all)).toJson());
    expect(finished.seasonComplete, isTrue);
    expect(finished.standingsFor('br-series-b').every((row) => row.played == 38), isTrue);
    final membership = DivisionProgressionEngine.nextMembership(finished);
    final promoted = b.take(4).map((row) => row.clubId).toSet();
    final relegated = finished.standingsFor('br-series-a').reversed.take(4).map((row) => row.clubId).toSet();
    expect(membership['br-series-a'], hasLength(20));
    expect(membership['br-series-b'], hasLength(20));
    expect(membership['br-series-c'], hasLength(20));
    final cState = finished.competitionStateFor('br-series-c');
    final groups = cState.stages.singleWhere((s) => s.id == PromotionGroupEngine.groupStage);
    expect(groups.completed, isTrue);
    expect(groups.roundIndex, 6);
    expect(groups.standingsByGroup.values.expand((rows) => rows).every((r) => r.played == 6 && r.points == 6), isTrue);
    final cPromoted = PromotionGroupEngine.promoted(CompetitionCatalog.seriesById('br-series-c').divisionRules!.promotionGroups!, groups);
    expect(cPromoted, hasLength(4));
    expect(membership['br-series-b']!.containsAll(cPromoted), isTrue);
    expect(membership['br-series-c']!.containsAll(b.reversed.take(4).map((r) => r.clubId)), isTrue);
    expect(membership.values.expand((ids) => ids).toSet(), hasLength(60));
    expect(cState.standings.every((r) => r.played == 19), isTrue);
    expect(PromotionGroupEngine.champion(finished.fixturesForCompetition('br-series-c').where((f) => f.stageId == PromotionGroupEngine.finalStage).toList()), isNotNull);
    expect(membership['br-series-a']!.containsAll(promoted), isTrue);
    expect(membership['br-series-b']!.containsAll(relegated), isTrue);
    expect(membership['br-series-a']!.intersection(membership['br-series-b']!), isEmpty);
    final endDate = all.map((fixture) => fixture.date).reduce((a, b) => a.isAfter(b) ? a : b);
    final next = SeasonEngine.advance(finished.copyWith(currentDate: endDate));
    expect(next.season, initial.season + 1);
    expect(next.fixtures, hasLength(950));
    expect(next.clubIdsForCompetition('br-series-a'), membership['br-series-a']);
    expect(next.clubIdsForCompetition('br-series-b'), membership['br-series-b']);
    expect(next.clubIdsForCompetition('br-series-c'), membership['br-series-c']);
    expect(next.primaryCompetitionClubIds, contains(initial.userClubId));
    expect(next.leagueSetup.levelFor(next.primaryCompetitionId), LeagueLoadLevel.full);
    expect(next.clubs.map((club) => club.id).toSet(), initial.clubs.map((club) => club.id).toSet());
    // Repeat the transition using the promoted/relegated membership from the
    // save, not the original 2026 catalogue. Synthetic scores isolate rollover.
    final nextRegular = next.fixtures.map((f) => f.copyWith(played: true, score: const MatchScore(0, 0))).toList();
    final nextScheduled = DivisionProgressionEngine.schedulePlayoffs(next.copyWith(fixtures: nextRegular));
    final nextGroupsComplete = nextScheduled.copyWith(fixtures: nextScheduled.fixtures.map((f) => f.copyWith(played: true, score: const MatchScore(0, 0))).toList());
    final nextFinal = DivisionProgressionEngine.schedulePlayoffs(nextGroupsComplete);
    final nextAll = nextFinal.fixtures.map((f) => f.copyWith(played: true, score: const MatchScore(0, 0))).toList();
    final nextFinished = nextFinal.copyWith(fixtures: nextAll,
      currentDate: nextAll.map((f) => f.date).reduce((a, b) => a.isAfter(b) ? a : b),
      competitionStates: CompetitionStateEngine.rebuildAll(states: nextFinal.competitionStates, clubs: nextFinal.clubs, fixtures: nextAll));
    final secondMembership = DivisionProgressionEngine.nextMembership(nextFinished);
    final third = SeasonEngine.advance(CareerState.fromJson(nextFinished.toJson()));
    expect(third.season, initial.season + 2);
    expect(third.competitionHistory.where((r) => r.competitionId == 'br-series-c').map((r) => r.season).toList(), [initial.season, initial.season + 1]);
    expect(third.competitionHistory, hasLength(6));
    expect(third.clubIdsForCompetition('br-series-a'), secondMembership['br-series-a']);
    expect(third.clubIdsForCompetition('br-series-b'), secondMembership['br-series-b']);
    expect(third.clubIdsForCompetition('br-series-c'), secondMembership['br-series-c']);
    expect(third.primaryCompetitionClubIds, contains(initial.userClubId));
    expect(third.fixtures.map((f) => f.id).toSet(), hasLength(950));
  });
}
