import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/finance/finance.dart';
import 'package:tatica_manager/domain/player/player.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/domain/transfer/market_career.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/finance/finance_engine.dart';
import 'package:tatica_manager/game/finance/finance_dashboard_engine.dart';
import 'package:tatica_manager/game/stadium/stadium_engine.dart';
import 'package:tatica_manager/game/transfer/market_career_engine.dart';

CareerState fixture({bool userBorrows = false}) {
  final state = CareerFactory.create(
    careerId: 'loan-finance', careerName: 'Empréstimos',
    manager: const ManagerProfile(displayName: 'Teste'),
    userClubId: clubSeeds.first.id, seed: 20260831,
  ).copyWith(currentDate: DateTime(2026, 4, 1));
  final other = state.clubs.firstWhere((club) => club.id != state.userClubId);
  final sellerId = userBorrows ? other.id : state.userClubId;
  return state.copyWith(clubs: state.clubs.map((club) {
    if (club.id == sellerId) {
      return club.copyWith(squad: [club.squad.first.copyWith(availableForLoan: true),
        ...club.squad.skip(1)]);
    }
    return club.copyWith(money: 100000000, transferBudget: 50000000);
  }).toList());
}

TransferNegotiation incoming(CareerState state, {int share = 75, int fee = 12345}) {
  final player = state.userClub.squad.first;
  final buyer = state.clubs.firstWhere((club) => club.id != state.userClubId);
  return MarketCareerEngine.createIncomingOffer(state: state,
    playerId: player.id, buyerClubId: buyer.id, fee: fee,
    salary: player.salary, years: 1, kind: TransferNegotiationKind.loan,
    borrowerSalaryPercent: share, loanEndDate: DateTime(2026, 12, 31));
}

CareerState finish(CareerState state, TransferNegotiation offer) =>
    MarketCareerEngine.completeLoan(MarketCareerEngine.acceptReceivedNegotiation(
      state.copyWith(transferNegotiations: [offer]), offer.id), offer.id);

void main() {
  test('saves legados preservam 100% no receptor e divisão não perde salário', () {
    final legacy = PlayerLoan.fromJson({'parentClubId': 'a', 'endsAt': '2026-12-31'});
    expect(legacy.borrowerSalaryPercent, 100);
    expect(legacy.borrowerSalary(10001), 10001);
    final split = PlayerLoan(parentClubId: 'a', endsAt: DateTime(2026, 12, 31),
      borrowerSalaryPercent: 75);
    expect(split.borrowerSalary(10001), 7500);
    expect(split.parentSalary(10001), 2501);
    expect(PlayerLoan.fromJson(split.toJson()).borrowerSalaryPercent, 75);
    final offer = incoming(fixture());
    final json = offer.toJson()..remove('borrowerSalaryPercent');
    expect(TransferNegotiation.fromJson(json).borrowerSalaryPercent, 100);
  });

  test('taxa reserva caixa e verba, movimenta ambos os clubes uma única vez', () {
    final state = fixture();
    final offer = incoming(state);
    final buyer = state.clubs.firstWhere((club) => club.id == offer.toClubId);
    final staged = state.copyWith(transferNegotiations: [offer]);
    expect(MarketCareerEngine.reservedCash(staged, buyer.id), offer.fee);
    expect(MarketCareerEngine.reservedTransferBudget(staged, buyer.id), offer.fee);
    final completed = finish(state, offer);
    final nextBuyer = completed.clubs.firstWhere((club) => club.id == buyer.id);
    expect(nextBuyer.money, buyer.money - offer.fee);
    expect(nextBuyer.transferBudget, buyer.transferBudget - offer.fee);
    expect(completed.userClub.money, state.userClub.money + offer.fee);
    expect(completed.userClub.transferBudget, state.userClub.transferBudget + offer.fee);
    expect(completed.finances.singleWhere((row) => row.id == 'loan-fee-${offer.id}').amount, offer.fee);
    expect(MarketCareerEngine.reservedCash(completed, buyer.id), 0);
    expect(() => MarketCareerEngine.completeLoan(completed, offer.id), throwsStateError);
  });

  test('folha dividida, previsão, débito diário e retorno são simétricos', () {
    final base = fixture();
    final offer = incoming(base, fee: 0);
    final buyer = base.clubs.firstWhere((club) => club.id == offer.toClubId);
    final player = base.userClub.squad.first;
    final share = player.salary * 75 ~/ 100;
    final next = CareerState.fromJson(finish(base, offer).toJson());
    final borrower = next.clubs.firstWhere((club) => club.id == buyer.id);
    final moved = borrower.squad.singleWhere((item) => item.id == player.id);
    expect(moved.salary, player.salary);
    expect(next.userClub.payroll, base.userClub.payroll - share);
    expect(borrower.payroll, buyer.payroll + share);
    expect(next.userClub.outgoingLoanPayroll, player.salary - share);
    expect(next.clubs.fold<int>(0, (sum, club) => sum + club.payroll),
        base.clubs.fold<int>(0, (sum, club) => sum + club.payroll));
    var accounted = next;
    for (var day = 1; day <= 30; day++) {
      accounted = FinanceEngine.settleCalendarDay(accounted.copyWith(currentDate: DateTime(2026, 4, day)));
    }
    for (final club in next.clubs) {
      final settled = accounted.clubs.firstWhere((item) => item.id == club.id);
      expect(settled.money, club.money - club.payroll - StadiumEngine.operatingCost(club.stadium));
    }
    final wages = accounted.finances.where((item) => item.kind == FinanceKind.wages);
    expect(wages.fold<int>(0, (sum, row) => sum - row.amount), next.userClub.payroll);
    final forecast = FinanceDashboardEngine.build(
      transactions: accounted.finances, currentBalance: accounted.userClub.money,
      currentDate: DateTime(2026, 5, 1), currentPayroll: next.userClub.payroll,
      monthlyOperations: StadiumEngine.operatingCost(next.userClub.stadium),
    ).forecast;
    final expected = List.generate(30, (index) => DateTime(2026, 5, index + 1))
        .fold<int>(0, (sum, date) => sum + FinanceEngine.dailyWageCost(next.userClub.payroll, date) +
            FinanceEngine.dailyWageCost(StadiumEngine.operatingCost(next.userClub.stadium), date));
    expect(forecast.projectedExpenses, expected);
    final returned = MarketCareerEngine.advanceDay(next.copyWith(currentDate: offer.loanEndDate!)).state;
    expect(returned.userClub.outgoingLoanPayroll, 0);
    expect(returned.userClub.payroll, base.userClub.payroll);
    expect(returned.clubs.firstWhere((club) => club.id == buyer.id).payroll, buyer.payroll);
    expect(returned.userClub.squad.singleWhere((item) => item.id == player.id).loan, isNull);
  });

  test('usuário consegue pedir atleta e concluir após resposta da CPU', () {
    final state = fixture(userBorrows: true);
    final seller = state.clubs.firstWhere((club) => club.id != state.userClubId);
    final player = seller.squad.first;
    final offer = MarketCareerEngine.createLoanNegotiation(state: state,
      playerId: player.id, fee: 1000, borrowerSalaryPercent: 50,
      endDate: DateTime(2026, 12, 31));
    final answered = MarketCareerEngine.advanceDay(state.copyWith(
      currentDate: offer.nextActionDate, transferNegotiations: [offer])).state;
    expect(answered.transferNegotiations.single.status, TransferNegotiationStatus.accepted);
    final completed = MarketCareerEngine.completeLoan(answered, offer.id);
    expect(completed.userClub.squad.singleWhere((item) => item.id == player.id).loan?.borrowerSalaryPercent, 50);
    expect(completed.userClub.money, state.userClub.money - 1000);
  });

  test('impede prazo além do contrato e acordo com caixa indisponível', () {
    final state = fixture(userBorrows: true);
    final seller = state.clubs.firstWhere((club) => club.id != state.userClubId);
    final player = seller.squad.first;
    expect(() => MarketCareerEngine.createLoanNegotiation(state: state,
      playerId: player.id, fee: 0, borrowerSalaryPercent: 75,
      endDate: DateTime(player.contract.endSeason + 1, 1, 1)), throwsStateError);
    final limited = state.copyWith(clubs: state.clubs.map((club) => club.id == state.userClubId
      ? club.copyWith(money: 0, transferBudget: 0) : club).toList());
    expect(() => MarketCareerEngine.createLoanNegotiation(state: limited,
      playerId: player.id, fee: 1000, borrowerSalaryPercent: 75,
      endDate: DateTime(2026, 12, 31)), throwsStateError);
  });
}
