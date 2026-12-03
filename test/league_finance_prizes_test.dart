import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/finance/finance.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/finance/finance_engine.dart';
import 'package:tatica_manager/game/finance/finance_dashboard_engine.dart';
import 'package:tatica_manager/game/league/league_engine.dart';

void main() {
  final career = CareerFactory.create(
    careerId: 'league-finance', careerName: 'Teste',
    manager: const ManagerProfile(displayName: 'Teste'),
    userClubId: clubSeeds.first.id,
  );
  test('TV variável com limites e classificação', () {
    final club = career.userClub;
    final first = FinanceEngine.televisionRevenue(club, 1, 20);
    final last = FinanceEngine.televisionRevenue(club, 20, 20);
    expect(first - last, 150000);
    expect(last, greaterThanOrEqualTo(250000));
    expect(first, lessThanOrEqualTo(500000));
    expect(FinanceEngine.televisionRevenue(club.copyWith(fanBase: 0), 20, 20), 250000);
  });
  test('premiação somente após a liga completa, para todos os clubes', () {
    expect(FinanceEngine.settleLeaguePrizes(career), same(career));
    final fixtures = career.fixtures.map((f) => f.copyWith(
      played: true, score: const MatchScore(0, 0),
    )).toList();
    final completed = career.copyWith(fixtures: fixtures);
    final paid = FinanceEngine.settleLeaguePrizes(completed);
    final standings = LeagueEngine.rebuildStandings(career.clubs, fixtures);
    for (var i = 0; i < standings.length; i++) {
      final id = standings[i].clubId;
      final before = career.clubs.firstWhere((c) => c.id == id);
      final after = paid.clubs.firstWhere((c) => c.id == id);
      expect(after.money - before.money, FinanceEngine.leaguePrize(i + 1, 20));
      expect(after.transferBudget, before.transferBudget);
    }
    final prize = paid.finances.singleWhere((t) => t.kind == FinanceKind.prizeMoney);
    expect(prize.amount, paid.userClub.money - completed.userClub.money);
    expect(FinanceEngine.leaguePrize(1, 20), 12000000);
    expect(FinanceEngine.leaguePrize(20, 20), 2000000);
  });
  test('premiação integra receita histórica, não previsão mensal', () {
    final dashboard = FinanceDashboardEngine.build(
      currentBalance: 12000000, currentDate: DateTime(2027, 1, 15), months: 2,
      transactions: [FinanceTransaction(id: 'prize', season: 2026, round: 38,
        kind: FinanceKind.prizeMoney, description: 'Prêmio', amount: 12000000,
        createdAt: DateTime(2026, 12, 21))],
    );
    expect(dashboard.previousMonth.income, 12000000);
    expect(dashboard.forecast.projectedIncome, 0);
  });
}
