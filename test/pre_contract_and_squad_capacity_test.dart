import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/domain/player/player.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/domain/transfer/market_career.dart';
import 'package:tatica_manager/game/contract/contract_engine.dart';
import 'package:tatica_manager/game/contract/contract_lifecycle_engine.dart';
import 'package:tatica_manager/game/contract/pre_contract_engine.dart';
import 'package:tatica_manager/game/cpu/cpu_user_offer_engine.dart';
import 'package:tatica_manager/game/transfer/market_career_engine.dart';
import 'package:tatica_manager/game/transfer/transfer_engine.dart';
import 'loan_finance_regression_test.dart' as loan_fixture;

CareerState prepared() {
  final base = loan_fixture.fixture(userBorrows: true);
  final seller = base.clubs.firstWhere((c) => c.id != base.userClubId);
  final player = seller.squad.first;
  return base.copyWith(currentDate: DateTime(base.season, 10, 1), clubs: base.clubs.map((c) =>
    c.id == seller.id ? c.copyWith(squad: [player.copyWith(age: 25,
      contract: player.contract.copyWith(endSeason: base.season)), ...c.squad.skip(1)]) : c).toList());
}

String targetId(CareerState state) => state.clubs.firstWhere((c) => c.id != state.userClubId).squad.first.id;
Player target(CareerState state) => state.clubs.firstWhere((c) => c.id != state.userClubId).squad.first;
CareerState sign(CareerState state) => PreContractEngine.sign(state, targetId(state),
  salary: ContractEngine.expectedSalary(target(state)) * 2, years: 2);

void main() {
  test('pré-contrato fora da janela, luvas uma vez e mudança só na virada', () {
    final base = prepared();
    final id = targetId(base);
    final signed = CareerState.fromJson(sign(base).toJson());
    final agreement = signed.preContracts.single;
    expect(agreement.pending, isTrue);
    expect(signed.userClub.money, base.userClub.money - agreement.signingBonus);
    expect(signed.userClub.squad.any((p) => p.id == id), isFalse);
    expect(signed.pendingPreContractSlots(base.userClubId), 1);
    expect(signed.pendingPreContractPayroll(base.userClubId), agreement.salary);
    expect(signed.clubs.firstWhere((c) => c.id == agreement.fromClubId).squad.any((p) => p.id == id), isTrue);
    expect(ContractLifecycleEngine.reconcile(signed).state.preContracts.single.pending, isTrue);
    final arrived = ContractLifecycleEngine.reconcile(signed.copyWith(
      season: base.season + 1, currentDate: DateTime(base.season + 1))).state;
    expect(arrived.preContracts.single.status, PreContractStatus.activated);
    expect(arrived.pendingPreContractSlots(base.userClubId), 0);
    final player = arrived.userClub.squad.singleWhere((p) => p.id == id);
    expect(player.contract.endSeason, base.season + 2);
    expect(player.salary, agreement.salary);
    expect(arrived.freeAgents.any((p) => p.id == id), isFalse);
    expect(arrived.userClub.money, signed.userClub.money);
    expect(arrived.finances.where((f) => f.id == agreement.id).length, 1);
    expect(ContractLifecycleEngine.reconcile(arrived).changed, isFalse);
  });

  test('bloqueia antes de julho, salário baixo, caixa insuficiente e duplicação', () {
    final base = prepared();
    expect(() => sign(base.copyWith(currentDate: DateTime(base.season, 6, 30))), throwsStateError);
    expect(() => PreContractEngine.sign(base, targetId(base), salary: 1, years: 2), throwsStateError);
    final poor = base.copyWith(clubs: base.clubs.map((c) => c.id == base.userClubId
      ? c.copyWith(money: 0) : c).toList());
    expect(() => sign(poor), throwsStateError);
    final signed = sign(base);
    expect(() => sign(signed), throwsStateError);
    expect(() => MarketCareerEngine.createNegotiation(state: signed.copyWith(currentDate: DateTime(base.season, 9, 1)),
      playerId: targetId(base), fee: target(base).marketValue, salary: target(base).salary,
      years: 2, signingBonus: 0, installments: 1), throwsStateError);
  });

  test('reserva vaga do retorno, mas não de obrigação válida; opção continua reservada', () {
    final base = loan_fixture.fixture();
    final seller = base.userClub;
    final buyer = base.clubs.firstWhere((c) => c.id != seller.id);
    final player = seller.squad.first;
    final remaining = seller.copyWith(squad: seller.squad.skip(1).toList());
    final onLoan = player.copyWith(clubId: buyer.id, loan: PlayerLoan(parentClubId: seller.id,
      endsAt: DateTime(base.season, 12, 31), purchaseKind: LoanPurchaseKind.option,
      purchaseFee: 1000, purchaseSalary: 2000, negotiationId: 'test-option'));
    final receiver = buyer.copyWith(squad: [...buyer.squad, onLoan]);
    expect(TransferEngine.occupiedSlots(remaining, [remaining, receiver]), seller.squad.length);
    final obligation = onLoan.copyWith(loan: PlayerLoan(parentClubId: seller.id,
      endsAt: DateTime(base.season, 12, 31), purchaseKind: LoanPurchaseKind.obligation,
      purchaseFee: 1000, purchaseSalary: 2000, negotiationId: 'test-obligation'));
    final obligated = receiver.copyWith(squad: [...buyer.squad, obligation]);
    expect(TransferEngine.occupiedSlots(remaining, [remaining, obligated]), remaining.squad.length);
  });

  test('pré-contrato ocupa última vaga e save legado continua sem compromissos', () {
    final base = prepared();
    final user = base.userClub;
    final squad = [for (var i = 0; i < 29; i++) user.squad[i % user.squad.length].copyWith(id: 'capacity-$i')];
    final nearFull = base.copyWith(clubs: base.clubs.map((c) => c.id == user.id ? c.copyWith(squad: squad) : c).toList());
    final signed = sign(nearFull);
    expect(MarketCareerEngine.hasSquadSpace(signed, signed.userClub), isFalse);
    final legacy = CareerState.fromJson(base.toJson()..remove('preContracts'));
    expect(legacy.preContracts, isEmpty);
  });

  test('CPU gera cláusula quando atleta e preço atendem necessidade e caixa', () {
    final base = loan_fixture.fixture();
    final user = base.userClub;
    final other = base.clubs.firstWhere((c) => c.id != user.id);
    final buyer = other.copyWith(reputation: 80, money: 1000000000, transferBudget: 1000000000,
      squad: other.squad.where((p) => p.primaryPosition != PlayerPosition.gol).toList());
    final seller = user.copyWith(squad: user.squad.map((p) => p.primaryPosition == PlayerPosition.gol
      ? p.copyWith(age: 23, overall: 90, potential: 92, marketValue: 1000000,
          availableForLoan: true, contract: p.contract.copyWith(salary: 5000, endSeason: base.season + 1))
      : p).toList());
    final state = base.copyWith(clubs: [seller, buyer]);
    final offer = CpuUserOfferEngine.chooseOffer(state: state)!;
    expect(offer.kind, TransferNegotiationKind.loan);
    expect(offer.purchaseKind, isNot(LoanPurchaseKind.none));
    expect(offer.purchaseFee, offer.player.marketValue);
    final negotiation = MarketCareerEngine.createIncomingOffer(state: state,
      playerId: offer.player.id, buyerClubId: offer.buyer.id, fee: offer.fee,
      salary: offer.salary, years: offer.years, kind: offer.kind, loanEndDate: offer.loanEndDate,
      borrowerSalaryPercent: offer.borrowerSalaryPercent, purchaseKind: offer.purchaseKind,
      purchaseFee: offer.purchaseFee);
    expect(negotiation.purchaseKind, offer.purchaseKind);
  });
}
