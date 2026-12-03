import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/finance/finance.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/finance/finance_engine.dart';
import 'package:tatica_manager/game/stadium/stadium_engine.dart';
import 'package:tatica_manager/game/transfer/market_career_engine.dart';

void main() {
  test('24 meses de folha fixa conciliam todos os clubes, inclusive ano bissexto', () {
    final initial = CareerFactory.create(
      careerId: 'long-term-finance', careerName: 'Teste',
      manager: const ManagerProfile(displayName: 'Teste'),
      userClubId: clubSeeds.first.id,
    );
    var state = initial;
    // Exercício contábil isolado, sem receitas ou alterações de contratos.
    for (var date = DateTime(2027); date.isBefore(DateTime(2029));
        date = DateTime(date.year, date.month, date.day + 1)) {
      state = FinanceEngine.settleCalendarDay(state.copyWith(
        currentDate: date, season: date.year,
      ));
      state = MarketCareerEngine.reconcileTransferBudgets(state);
    }
    for (final before in initial.clubs) {
      final after = state.clubs.firstWhere((club) => club.id == before.id);
      expect(after.money, before.money - (before.payroll + StadiumEngine.operatingCost(before.stadium)) * 24);
      expect(after.transferBudget, greaterThanOrEqualTo(0));
      expect(after.transferBudget, lessThanOrEqualTo(before.transferBudget));
      expect(after.transferBudget, lessThanOrEqualTo(after.money < 0 ? 0 : after.money));
    }
    final wages = state.finances.where((item) => item.kind == FinanceKind.wages);
    expect(wages.fold<int>(0, (sum, item) => sum + item.amount),
        -initial.userClub.payroll * 24);
    expect(wages.map((item) => item.id).toSet().length, wages.length);
    final operations = state.finances.where((item) => item.kind == FinanceKind.operations);
    expect(operations.fold<int>(0, (sum, item) => sum + item.amount),
        -StadiumEngine.operatingCost(initial.userClub.stadium) * 24);
    expect(operations.map((item) => item.id).toSet().length, operations.length);
  });
}
