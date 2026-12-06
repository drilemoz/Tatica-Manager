import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/competition_catalog.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/finance/finance.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/career/board_objective_engine.dart';
import 'package:tatica_manager/game/competition/division_progression_engine.dart';
import 'package:tatica_manager/game/competition/promotion_group_engine.dart';
import 'package:tatica_manager/game/finance/finance_engine.dart';

void main() {
  const id = 'br-series-c';
  final initial = CareerFactory.create(careerId: 'c-admin', careerName: 'Teste',
      manager: const ManagerProfile(displayName: 'Teste'), userClubId: 'br-club-041');
  CareerState playAll(CareerState s) => s.copyWith(fixtures: s.fixtures.map((f) =>
      f.copyWith(played: true, score: const MatchScore(0, 0))).toList());

  test('C pays phase TV without duplicating sponsorship, including away matches', () {
    final club = initial.userClub;
    final fixture = initial.fixturesForCompetition(id).first.copyWith(stageId: PromotionGroupEngine.groupStage);
    final result = FinanceEngine.settleAdditionalCompetitionMatch(club: club,
        fixture: fixture, season: initial.season, home: false, tablePosition: 1);
    expect(result.club.money - club.money, 75000);
    expect(result.transactions.single.kind, FinanceKind.tvRights);
    final finalResult = FinanceEngine.settleAdditionalCompetitionMatch(club: club,
        fixture: fixture.copyWith(stageId: PromotionGroupEngine.finalStage),
        season: initial.season, home: false, tablePosition: 1);
    expect(finalResult.club.money - club.money, 125000);
  });

  test('C final ranking, cumulative awards, history and idempotent settlement', () {
    final groups = DivisionProgressionEngine.schedulePlayoffs(playAll(initial));
    final beforeFinal = playAll(groups);
    expect(FinanceEngine.settleLeaguePrizes(beforeFinal).competitionHistory.any((r) => r.competitionId == id), isFalse);
    final completed = playAll(DivisionProgressionEngine.schedulePlayoffs(beforeFinal));
    final paid = FinanceEngine.settleLeaguePrizes(completed);
    final record = paid.competitionHistory.singleWhere((r) => r.competitionId == id);
    final finals = completed.fixturesForCompetition(id).where((f) => f.stageId == PromotionGroupEngine.finalStage).toList();
    expect(record.championId, PromotionGroupEngine.champion(finals));
    expect(record.rankedClubIds.toSet(), completed.clubIdsForCompetition(id));
    expect(record.promotedClubIds.toSet(), record.rankedClubIds.take(4).toSet());
    final economy = CompetitionCatalog.economyFor(id);
    for (var i = 0; i < record.rankedClubIds.length; i++) {
      final clubId = record.rankedClubIds[i];
      final before = completed.clubs.singleWhere((c) => c.id == clubId);
      final after = paid.clubs.singleWhere((c) => c.id == clubId);
      expect(after.money - before.money, FinanceEngine.leaguePrize(i + 1, 20, competitionId: id)
          + (i < 8 ? economy.groupPrize : 0) + (i < 4 ? economy.promotionPrize : 0)
          + (i < 2 ? economy.finalPrize : 0) + (i == 0 ? economy.titlePrize : 0));
      expect(after.transferBudget, before.transferBudget);
    }
    final restored = CareerState.fromJson(paid.toJson());
    expect(restored.competitionHistory.singleWhere((r) => r.competitionId == id).toJson(), record.toJson());
    expect(FinanceEngine.settleLeaguePrizes(restored), same(restored));
    final legacy = initial.toJson()..remove('competitionHistory');
    expect(CareerState.fromJson(legacy).competitionHistory, isEmpty);
  });

  test('goals and expansion planning are division specific', () {
    final favorite = initial.copyWith(clubs: initial.clubs.map((c) => c.id == initial.userClubId
        ? c.copyWith(reputation: 100) : c).toList());
    expect(BoardObjectiveEngine.create(favorite).targetLabel, 'Conquistar o acesso');
    final definition = CompetitionCatalog.seriesById(id);
    expect(definition.plannedLowerDivisionAccess[2026], 6);
    expect(definition.plannedRelegationCounts[2028], 6);
    expect(definition.plannedParticipantCount(2028), 28);
    expect(initial.clubIdsForCompetition(id), hasLength(20));
  });
}
