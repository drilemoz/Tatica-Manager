import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/domain/player/player.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/domain/transfer/market_career.dart';
import 'package:tatica_manager/game/contract/pre_contract_engine.dart';
import 'package:tatica_manager/game/cpu/cpu_loan_market_engine.dart';
import 'package:tatica_manager/game/transfer/market_career_engine.dart';
import 'loan_finance_regression_test.dart' as fixture;
import 'pre_contract_and_squad_capacity_test.dart' as pre;

CareerState scenario({int budget = 100000000}) {
  final base = fixture.fixture();
  final others = base.clubs.where((c) => c.id != base.userClubId).toList();
  final origin = others.first;
  final buyer = others[1];
  final seller = origin.copyWith(squad: [
    for (var i = 0; i < origin.squad.length; i++)
      origin.squad[i].copyWith(age: i == 0 ? 24 : 32,
        primaryPosition: i < 3 ? PlayerPosition.gol : origin.squad[i].primaryPosition,
        secondaryPositions: const [], overall: i == 0 ? 90 : origin.squad[i].overall,
        listed: i == 0, availableForLoan: i == 0,
        marketValue: i == 0 ? 1000000 : origin.squad[i].marketValue,
        contract: origin.squad[i].contract.copyWith(salary: 5000, endSeason: base.season + 1)),
  ]);
  return base.copyWith(currentDate: DateTime(base.season, 4, 8), clubs: [
    base.userClub, seller, buyer.copyWith(money: 1000000000, transferBudget: budget,
      squad: buyer.squad.where((p) => p.primaryPosition != PlayerPosition.gol)
          .map((p) => p.copyWith(age: 32)).toList()),
  ]);
}

void main() {
  test('CPU empresta com obrigação e registra caixa e dívida sem tocar usuário', () {
    final base = scenario();
    final result = CpuLoanMarketEngine.review(base);
    final next = CareerState.fromJson(result.state.toJson());
    final deal = next.transferNegotiations.single;
    expect(deal.status, TransferNegotiationStatus.completed);
    expect(deal.purchaseKind, LoanPurchaseKind.obligation);
    expect(next.clubs.last.money, base.clubs.last.money - deal.fee);
    expect(next.clubs[1].money, base.clubs[1].money + deal.fee);
    expect(next.transferInstallments.single.amount, deal.purchaseFee);
    expect(next.userClub.money, base.userClub.money);
    expect(next.finances.length, base.finances.length);
    expect(CpuLoanMarketEngine.review(next).events, isEmpty);
    final settled = MarketCareerEngine.advanceDay(next.copyWith(currentDate: deal.loanEndDate!)).state;
    expect(settled.transferInstallments.single.paid, isTrue);
    expect(settled.clubs.last.squad.singleWhere((p) => p.id == deal.playerId).loan, isNull);
    expect(MarketCareerEngine.advanceDay(settled).state.clubs.last.money, settled.clubs.last.money);
  });

  test('CPU usa opção quando a obrigação excede verba e não gera dívida', () {
    final result = CpuLoanMarketEngine.review(scenario(budget: 100000));
    expect(result.state.transferNegotiations.single.purchaseKind, LoanPurchaseKind.option);
    expect(result.state.transferInstallments, isEmpty);
  });

  test('opção CPU no vencimento preserva margem salarial dos pré-contratos', () {
    final signed = CpuLoanMarketEngine.review(scenario(budget: 100000)).state;
    final deal = signed.transferNegotiations.single;
    expect(deal.purchaseKind, LoanPurchaseKind.option);
    final due = signed.copyWith(currentDate: deal.loanEndDate!,
      clubs: signed.clubs.map((club) => club.id == deal.toClubId
        ? club.copyWith(money: 200000000, transferBudget: 100000000) : club).toList());
    final bought = MarketCareerEngine.advanceDay(due).state;
    expect(bought.transferInstallments.single.paid, isTrue);
    final target = due.userClub.squad.first;
    final committed = due.copyWith(preContracts: [PlayerPreContract(
      playerId: target.id, playerName: target.displayName,
      fromClubId: due.userClubId, toClubId: deal.toClubId,
      startSeason: due.season + 1, endSeason: due.season + 2,
      salary: 100000000, signingBonus: 0,
    )]);
    final returned = MarketCareerEngine.advanceDay(committed).state;
    expect(returned.transferInstallments, isEmpty);
    expect(returned.clubs.firstWhere((c) => c.id == deal.fromClubId)
      .squad.singleWhere((p) => p.id == deal.playerId).loan, isNull);
    expect(returned.clubs.firstWhere((c) => c.id == deal.toClubId).money,
      due.clubs.firstWhere((c) => c.id == deal.toClubId).money);
  });

  test('janela fechada e verba zero impedem empréstimo automático', () {
    final base = scenario();
    expect(CpuLoanMarketEngine.review(base.copyWith(currentDate: DateTime(base.season, 5, 8))).events, isEmpty);
    expect(CpuLoanMarketEngine.review(scenario(budget: 0)).events, isEmpty);
  });

  test('comissão integra pacote único, persiste e legado assume zero', () {
    final base = pre.prepared();
    final next = pre.sign(base);
    final deal = next.preContracts.single;
    expect(deal.agentCommission, PreContractEngine.agentCommission(deal.signingBonus));
    expect(deal.agentCommission, greaterThan(0));
    expect(next.userClub.money, base.userClub.money - deal.signingBonus);
    expect(CareerState.fromJson(next.toJson()).preContracts.single.agentCommission, deal.agentCommission);
    expect(PlayerPreContract.fromJson(deal.toJson()..remove('agentCommission')).agentCommission, 0);
    expect(deal.withStatus(PreContractStatus.activated).agentCommission, deal.agentCommission);
  });
}
