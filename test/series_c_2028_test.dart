import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/competition_catalog.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/domain/season/competition_state.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/competition/competition_schedule_engine.dart';
import 'package:tatica_manager/game/competition/competition_state_engine.dart';
import 'package:tatica_manager/game/competition/opening_group_engine.dart';
import 'package:tatica_manager/game/competition/promotion_group_engine.dart';
import 'package:tatica_manager/game/league/league_engine.dart';

void main() {
  test('Série C 2028: calendário, save, quadrangulares e seis descensos', () {
    final career = CareerFactory.create(careerId: 'c28', careerName: 'C28',
      manager: const ManagerProfile(displayName: 'Teste'), userClubId: 'br-club-041');
    final clubs = career.clubs.take(28).toList();
    final definition = CompetitionCatalog.seriesById('br-series-c');
    final generated = CompetitionScheduleEngine.generate(competition: definition,
      clubs: clubs, season: 2028);
    expect(generated, hasLength(364));
    expect(generated.map((f) => f.id).toSet(), hasLength(364));
    expect(generated.map((f) => f.round).toSet(), hasLength(26));
    expect(generated.map((f) => f.groupId).toSet(), {'C-A', 'C-B'});
    expect(generated.every((f) => f.competitionId == definition.id && f.stageId == 'main'), isTrue);
    List<MatchFixture> play(List<MatchFixture> games) => games.map((f) =>
      MatchFixture.fromJson(f.copyWith(played: true, score: const MatchScore(1, 0)).toJson())).toList();
    final main = play(generated);
    final initial = CompetitionSeasonState(competitionId: definition.id,
      participantClubIds: clubs.map((c) => c.id).toList());
    CompetitionSeasonState rebuild(List<MatchFixture> fixtures) => CompetitionStateEngine.rebuild(
      state: initial, clubs: clubs, fixtures: fixtures);
    final opened = rebuild(main);
    expect(opened.stages.first.completed, isTrue);
    expect(opened.completed, isFalse);
    expect(opened.standings.every((r) => r.played == 26), isTrue);
    final tables = opened.stages.first.standingsByGroup;
    expect(tables.values.map((r) => r.length), everyElement(14));
    final relegated = opened.standings.reversed.take(6).map((r) => r.clubId).toSet();
    expect(relegated, {for (final rows in tables.values) ...rows.skip(11).map((r) => r.clubId)});
    final rules = definition.divisionRules!.promotionGroups!;
    List<MatchFixture> next(List<MatchFixture> games) => PromotionGroupEngine.nextFixtures(
      rules: rules, season: 2028, competitionId: definition.id, currentDate: DateTime(2028, 8, 20),
      clubs: clubs, table: rebuild(games).standings, fixtures: games);
    expect(next(main.skip(1).toList()), isEmpty);
    final groups = next(main);
    expect(groups, hasLength(24));
    expect(groups.expand((f) => [f.homeClubId, f.awayClubId]).toSet(),
      {for (final rows in tables.values) ...rows.take(4).map((r) => r.clubId)});
    final phase2 = [...main, ...play(groups)];
    final finals = next(phase2);
    expect(finals, hasLength(2));
    final all = [...phase2, ...play(finals)];
    final closed = rebuild(all);
    expect(closed.completed, isTrue);
    final stage = closed.stages.singleWhere((s) => s.id == PromotionGroupEngine.groupStage);
    final ranking = PromotionGroupEngine.finalRanking(rules, stage, closed.standings, play(finals), fixtures: all);
    expect(ranking, hasLength(28));
    expect(ranking.toSet(), hasLength(28));
    expect(ranking.reversed.take(6).toSet(), relegated);
    expect(PromotionGroupEngine.promoted(rules, stage), hasLength(4));
    expect(CompetitionSeasonState.fromJson(closed.toJson()).completed, isTrue);
    // Existing 28-club single-round schedules remain valid when reopened.
    final legacy = LeagueEngine.generateDoubleRoundRobin(clubs, season: 2028, competitionId: definition.id)
      .where((f) => f.round <= 27).toList();
    expect(OpeningGroupEngine.isGrouped(legacy), isFalse);
    expect(rebuild(play(legacy)).standings.every((r) => r.played == 27), isTrue);
  });
}
