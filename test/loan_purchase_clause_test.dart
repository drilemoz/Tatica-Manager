import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/domain/player/player.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/domain/transfer/market_career.dart';
import 'package:tatica_manager/game/transfer/market_career_engine.dart';
import 'loan_finance_regression_test.dart' as loan_fixture;

CareerState prepared() => loan_fixture.fixture(userBorrows: true);

TransferNegotiation offer(CareerState state, LoanPurchaseKind kind) {
  final player = state.clubs.firstWhere((club) => club.id != state.userClubId).squad.first;
  return MarketCareerEngine.createLoanNegotiation(state: state,
    playerId: player.id, fee: 1000, borrowerSalaryPercent: 75,
    endDate: DateTime(2026, 12, 31), purchaseKind: kind,
    purchaseFee: player.marketValue);
}

CareerState sign(CareerState state, TransferNegotiation proposal) {
  final agreed = MarketCareerEngine.advanceDay(state.copyWith(
    currentDate: proposal.nextActionDate, transferNegotiations: [proposal])).state;
  expect(agreed.transferNegotiations.single.status, TransferNegotiationStatus.accepted);
  return MarketCareerEngine.completeLoan(agreed, proposal.id);
}

void main() {
  test('clausula facultativa persiste e não reserva dívida; compra única bilateral', () {
    final base = prepared();
    final proposal = offer(base, LoanPurchaseKind.option);
    final staged = base.copyWith(transferNegotiations: [proposal]);
    expect(MarketCareerEngine.reservedCash(staged, base.userClubId), proposal.fee);
    final signed = CareerState.fromJson(sign(base, proposal).toJson());
    expect(signed.transferNegotiations.single.purchaseKind, LoanPurchaseKind.option);
    expect(signed.transferInstallments, isEmpty);
    final player = signed.userClub.squad.singleWhere((p) => p.id == proposal.playerId);
    expect(player.loan!.purchaseFee, proposal.purchaseFee);
    final parent = signed.clubs.firstWhere((club) => club.id == proposal.fromClubId);
    final bought = MarketCareerEngine.exerciseLoanOption(signed, player.id);
    final moved = bought.userClub.squad.singleWhere((p) => p.id == player.id);
    expect(moved.loan, isNull);
    expect(moved.contract.endSeason, 2028);
    expect(moved.salary, proposal.salary);
    expect(bought.userClub.money, signed.userClub.money - proposal.purchaseFee);
    expect(bought.userClub.transferBudget, signed.userClub.transferBudget - proposal.purchaseFee);
    expect(bought.clubs.firstWhere((club) => club.id == parent.id).money, parent.money + proposal.purchaseFee);
    expect(bought.transferInstallments.single.paid, isTrue);
    expect(() => MarketCareerEngine.exerciseLoanOption(bought, player.id), throwsStateError);
    final advanced = MarketCareerEngine.advanceDay(bought.copyWith(currentDate: proposal.loanEndDate!)).state;
    expect(advanced.userClub.money, bought.userClub.money);
  });

  test('opção vencida retorna atleta sem cobrança; sem caixa não pode exercer', () {
    final base = prepared();
    final proposal = offer(base, LoanPurchaseKind.option);
    final signed = sign(base, proposal);
    final broke = signed.copyWith(clubs: signed.clubs.map((club) => club.id == signed.userClubId
      ? club.copyWith(money: 0, transferBudget: 0) : club).toList());
    expect(() => MarketCareerEngine.exerciseLoanOption(broke, proposal.playerId), throwsStateError);
    final due = signed.copyWith(currentDate: proposal.loanEndDate!);
    expect(() => MarketCareerEngine.exerciseLoanOption(due, proposal.playerId), throwsStateError);
    final returned = MarketCareerEngine.advanceDay(due).state;
    expect(returned.userClub.squad.any((p) => p.id == proposal.playerId), isFalse);
    expect(returned.transferInstallments, isEmpty);
    expect(returned.userClub.money, signed.userClub.money);
  });

  test('obrigação reserva desde proposta e liquida exatamente uma vez', () {
    final base = prepared();
    final proposal = offer(base, LoanPurchaseKind.obligation);
    final staged = base.copyWith(transferNegotiations: [proposal]);
    final total = proposal.fee + proposal.purchaseFee;
    expect(MarketCareerEngine.reservedCash(staged, base.userClubId), total);
    expect(MarketCareerEngine.reservedTransferBudget(staged, base.userClubId), total);
    final signed = CareerState.fromJson(sign(base, proposal).toJson());
    expect(signed.userClub.money, base.userClub.money - proposal.fee);
    expect(signed.userClub.transferBudget, base.userClub.transferBudget - total);
    expect(MarketCareerEngine.reservedCash(signed, base.userClubId), proposal.purchaseFee);
    expect(MarketCareerEngine.reservedTransferBudget(signed, base.userClubId), 0);
    final due = MarketCareerEngine.advanceDay(signed.copyWith(currentDate: proposal.loanEndDate!)).state;
    expect(due.transferInstallments.single.paid, isTrue);
    expect(due.userClub.money, signed.userClub.money - proposal.purchaseFee);
    expect(due.userClub.transferBudget, signed.userClub.transferBudget);
    expect(due.userClub.squad.singleWhere((p) => p.id == proposal.playerId).loan, isNull);
    final repeated = MarketCareerEngine.advanceDay(due).state;
    expect(repeated.userClub.money, due.userClub.money);
    expect(repeated.finances.length, due.finances.length);
  });

  test('obrigação sem caixa no vencimento não desaparece e é paga depois', () {
    final base = prepared();
    final proposal = offer(base, LoanPurchaseKind.obligation);
    final signed = sign(base, proposal);
    final due = MarketCareerEngine.advanceDay(signed.copyWith(
      currentDate: proposal.loanEndDate!, clubs: signed.clubs.map((club) =>
        club.id == signed.userClubId ? club.copyWith(money: 0) : club).toList())).state;
    expect(due.userClub.squad.singleWhere((p) => p.id == proposal.playerId).loan, isNull);
    expect(due.transferInstallments.single.paid, isFalse);
    expect(MarketCareerEngine.reservedCash(due, due.userClubId), proposal.purchaseFee);
    final funded = due.copyWith(currentDate: DateTime(2027, 1, 1), clubs: due.clubs.map((club) =>
      club.id == due.userClubId ? club.copyWith(money: proposal.purchaseFee) : club).toList());
    final settled = MarketCareerEngine.advanceDay(funded).state;
    expect(settled.transferInstallments.single.paid, isTrue);
    expect(settled.userClub.money, 0);
  });

  test('obrigação exige autorização financeira; legado não cria cláusula', () {
    final base = prepared();
    final limited = base.copyWith(clubs: base.clubs.map((club) => club.id == base.userClubId
      ? club.copyWith(transferBudget: 1000) : club).toList());
    expect(() => offer(limited, LoanPurchaseKind.obligation), throwsStateError);
    final legacy = PlayerLoan.fromJson({'parentClubId': 'origem', 'endsAt': '2026-12-31'});
    expect(legacy.purchaseKind, LoanPurchaseKind.none);
    expect(legacy.hasPurchaseClause, isFalse);
    final json = offer(base, LoanPurchaseKind.option).toJson()
      ..remove('purchaseKind')..remove('purchaseFee');
    expect(TransferNegotiation.fromJson(json).purchaseKind, LoanPurchaseKind.none);
  });
}
