import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/domain/career/board_objective.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/finance/club_administration.dart';
import 'package:tatica_manager/domain/finance/finance.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/game/career/board_objective_engine.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/competition/division_progression_engine.dart';
import 'package:tatica_manager/game/finance/club_administration_engine.dart';
import 'package:tatica_manager/game/finance/finance_engine.dart';
import 'package:tatica_manager/game/finance/sponsorship_engine.dart';
import 'package:tatica_manager/game/league/league_engine.dart';

void main() {
  final career = CareerFactory.create(
    careerId: 'division-economy', careerName: 'Teste',
    manager: const ManagerProfile(displayName: 'Teste'),
    userClubId: 'br-club-030',
  );
  const a = 'br-series-a';
  const b = 'br-series-b';

  test('TV and sponsorship depend on current competition, not seed ID', () {
    final club = career.userClub.copyWith(fanBase: 1);
    expect(FinanceEngine.televisionRevenue(club, 1, 20, competitionId: a), 500000);
    expect(FinanceEngine.televisionRevenue(club, 1, 20, competitionId: b), 200000);
    expect(FinanceEngine.televisionRevenue(club.copyWith(fanBase: 0), 20, 20,
        competitionId: b), 100000);
    final first = SponsorshipEngine.defaultContracts(club, season: 2026, competitionId: a);
    final second = SponsorshipEngine.defaultContracts(club, season: 2026, competitionId: b);
    for (var i = 0; i < first.length; i++) {
      expect(second[i].annualValue, first[i].annualValue * 45 ~/ 100);
      expect(second[i].performanceBonus, first[i].performanceBonus * 45 ~/ 100);
    }
    final fixture = career.fixturesForCompetition(b).firstWhere((f) =>
        f.homeClubId == club.id || f.awayClubId == club.id);
    final round = FinanceEngine.settleUserRound(club: club, fixture: fixture,
        season: career.season, round: fixture.round, home: false, tablePosition: 1);
    expect(round.transactions.singleWhere((t) => t.kind == FinanceKind.tvRights).amount, 200000);
    final playoff = FinanceEngine.settleAdditionalCompetitionMatch(
      club: club, fixture: fixture, season: career.season, home: true, tablePosition: 1,
    );
    expect(playoff.transactions.any((t) => t.kind == FinanceKind.tvRights ||
        t.kind == FinanceKind.sponsorship), isFalse);
  });

  test('both divisions receive regular-table prizes after required phases', () {
    expect(FinanceEngine.settleLeaguePrizes(career), same(career));
    final regular = career.fixtures.map((f) => f.copyWith(
      played: true, score: const MatchScore(0, 0),
    )).toList();
    final regularEnd = career.copyWith(fixtures: regular);
    final pending = FinanceEngine.settleLeaguePrizes(regularEnd);
    expect(pending.userClub.money, career.userClub.money);
    final scheduled = DivisionProgressionEngine.schedulePlayoffs(regularEnd);
    expect(scheduled.fixtures, hasLength(978));
    final complete = scheduled.copyWith(fixtures: scheduled.fixtures.map((f) => f.copyWith(
      played: true, score: f.stageId == 'main' ? const MatchScore(0, 0) : const MatchScore(5, 0),
    )).toList());
    final paid = FinanceEngine.settleLeaguePrizes(complete);
    for (final id in [a, b]) {
      final table = LeagueEngine.rebuildStandings(career.clubsForCompetition(id),
          complete.fixturesForCompetition(id));
      for (var i = 0; i < table.length; i++) {
        final before = career.clubs.firstWhere((c) => c.id == table[i].clubId);
        final after = paid.clubs.firstWhere((c) => c.id == before.id);
        expect(after.money - before.money,
            FinanceEngine.leaguePrize(i + 1, 20, competitionId: id));
        expect(after.transferBudget, before.transferBudget);
      }
    }
    expect(FinanceEngine.leaguePrize(1, 20, competitionId: b), 3000000);
    expect(FinanceEngine.leaguePrize(20, 20, competitionId: b), 500000);
    expect(paid.finances.singleWhere((t) => t.kind == FinanceKind.prizeMoney).id,
        contains(b));
  });

  test('initial budget and board targets use division and preserve signed deals', () {
    final club = career.userClub;
    expect(club.transferBudget, lessThanOrEqualTo(club.money * 35 ~/ 100));
    final budget = career.clubAdministration.budgetPlan;
    final remaining = club.money - club.transferBudget;
    expect(budget.forDepartment(ClubDepartment.payroll), remaining * 45 ~/ 100);
    final favorite = career.copyWith(clubs: career.clubs.map((c) => c.id == club.id
        ? c.copyWith(reputation: 100) : c).toList());
    final goal = BoardObjectiveEngine.create(favorite);
    expect(goal.targetPosition, 2);
    expect(goal.targetLabel, 'Conquistar o acesso direto');
    expect(BoardObjective.fromJson(goal.toJson()).targetLabel, goal.targetLabel);
    final contracts = club.sponsorships.map((s) => s.annualValue).toList();
    final changed = ClubAdministrationEngine.ensureInitialized(career.copyWith(primaryCompetitionId: a));
    expect(changed.userClub.sponsorships.map((s) => s.annualValue).toList(), contracts);
  });
}
