import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/finance/finance.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/domain/transfer/market_career.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/finance/finance_engine.dart';
import 'package:tatica_manager/game/stadium/stadium_engine.dart';
import 'package:tatica_manager/game/season/calendar_engine.dart';
import 'package:tatica_manager/game/transfer/market_career_engine.dart';

CareerState makeCareer() => CareerFactory.create(
  careerId: 'daily-payroll-reservations',
  careerName: 'Teste financeiro',
  manager: const ManagerProfile(displayName: 'Teste'),
  userClubId: clubSeeds.first.id,
  seed: 20260826,
);

void main() {
  test('folha mensal constante fecha exatamente em meses de 28 a 31 dias', () {
    const payroll = 4000001;
    for (final month in [DateTime(2026, 2), DateTime(2028, 2), DateTime(2026, 4), DateTime(2026, 7)]) {
      final days = DateTime(month.year, month.month + 1, 0).day;
      var total = 0;
      for (var day = 1; day <= days; day++) {
        total += FinanceEngine.dailyWageCost(payroll, DateTime(month.year, month.month, day));
      }
      expect(total, payroll);
    }
  });

  test('avanço diário debita todos os clubes e persiste a data do lançamento', () {
    final before = makeCareer();
    final after = CareerCalendarEngine.advanceDay(before);
    for (final club in before.clubs) {
      final updated = after.clubs.firstWhere((item) => item.id == club.id);
      expect(updated.money, club.money - FinanceEngine.dailyWageCost(club.payroll, before.currentDate) -
          FinanceEngine.dailyWageCost(StadiumEngine.operatingCost(club.stadium), before.currentDate));
    }
    final wages = after.finances.where((item) => item.kind == FinanceKind.wages).toList();
    expect(wages, hasLength(1));
    expect(wages.single.createdAt, before.currentDate);
    final operations = after.finances.where((item) => item.kind == FinanceKind.operations);
    expect(operations.single.createdAt, before.currentDate);
    expect(operations.single.amount, -FinanceEngine.dailyWageCost(
      StadiumEngine.operatingCost(before.userClub.stadium), before.currentDate,
    ));
    final restored = CareerState.fromJson(after.toJson());
    final following = CareerCalendarEngine.advanceDay(restored);
    final history = following.finances.where((item) => item.kind == FinanceKind.wages).toList();
    expect(history, hasLength(2));
    expect(history.map((item) => item.id).toSet(), hasLength(2));
  });

  test('parcelas existentes e propostas abertas comprometem caixa integral', () {
    final initial = makeCareer();
    final seller = initial.clubs.firstWhere((item) => item.id != initial.userClubId);
    final buyer = initial.userClub.copyWith(money: 1000000, transferBudget: 1000000);
    final payment = TransferInstallmentPayment(
      id: 'pending', negotiationId: 'old-deal', playerId: seller.squad.first.id,
      fromClubId: buyer.id, toClubId: seller.id, amount: 600000,
      dueDate: initial.currentDate.add(const Duration(days: 30)),
    );
    final state = initial.copyWith(
      clubs: initial.clubs.map((item) => item.id == buyer.id ? buyer : item).toList(),
      transferInstallments: [payment],
    );
    expect(MarketCareerEngine.availableCash(state, buyer.id), 400000);
    final target = seller.squad.last;
    expect(() => MarketCareerEngine.createNegotiation(
      state: state, playerId: target.id, fee: 500000, salary: target.salary,
      years: 2, signingBonus: 0, installments: 4,
    ), throwsStateError);
    final proposal = MarketCareerEngine.createNegotiation(
      state: state, playerId: target.id, fee: 300000, salary: target.salary,
      years: 2, signingBonus: 20000, installments: 4,
    );
    final reserved = state.copyWith(transferNegotiations: [proposal]);
    expect(MarketCareerEngine.availableCash(reserved, buyer.id), 80000);
    expect(MarketCareerEngine.availableCash(reserved, buyer.id,
      excludingNegotiationId: proposal.id), 400000);
    expect(MarketCareerEngine.reservedTransferBudget(reserved, buyer.id), 300000);
    final paid = reserved.copyWith(transferInstallments: [payment.copyWith(paid: true)]);
    expect(MarketCareerEngine.reservedCash(paid, buyer.id), 320000);
  });
}
