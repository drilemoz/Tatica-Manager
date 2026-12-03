import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/domain/player/player.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/domain/transfer/market_career.dart';
import 'package:tatica_manager/game/contract/contract_lifecycle_engine.dart';
import 'package:tatica_manager/game/contract/pre_contract_engine.dart';
import 'package:tatica_manager/game/cpu/cpu_pre_contract_engine.dart';
import 'package:tatica_manager/game/cpu/cpu_recruitment_engine.dart';
import 'package:tatica_manager/game/cpu/cpu_squad_needs_engine.dart';
import 'package:tatica_manager/game/cpu/cpu_selling_engine.dart';
import 'loan_finance_regression_test.dart' as fixture;

CareerState scenario() {
  final state = fixture.fixture();
  final user = state.userClub;
  final other = state.clubs.firstWhere((c) => c.id != user.id);
  final target = user.squad.first.copyWith(primaryPosition: PlayerPosition.gol,
    secondaryPositions: const [], age: 24, overall: 84, potential: 90,
    contract: user.squad.first.contract.copyWith(salary: 5000, endSeason: state.season));
  final seller = user.copyWith(squad: [target, ...user.squad.skip(1).map((p) =>
    p.copyWith(contract: p.contract.copyWith(endSeason: state.season + 2)))]);
  final buyer = other.copyWith(money: 1000000000, transferBudget: 100000000,
    squad: other.squad.where((p) => p.primaryPosition != PlayerPosition.gol).map((p) =>
      p.copyWith(contract: p.contract.copyWith(endSeason: state.season + 2))).toList());
  return state.copyWith(currentDate: DateTime(state.season, 10, 1), clubs: [seller, buyer]);
}

void main() {
  test('CPU assina fora da janela, paga luvas próprias e não altera livro do usuário', () {
    final base = scenario();
    final result = CpuPreContractEngine.review(base);
    final next = CareerState.fromJson(result.state.toJson());
    final agreement = next.preContracts.single;
    expect(agreement.fromClubId, base.userClubId);
    expect(agreement.toClubId, base.clubs.last.id);
    expect(next.clubs.last.money, base.clubs.last.money - agreement.signingBonus);
    expect(next.userClub.money, base.userClub.money);
    expect(next.finances.length, base.finances.length);
    expect(next.userClub.squad.any((p) => p.id == agreement.playerId), isTrue);
    expect(result.events.single.playerId, agreement.playerId);
    expect(result.events.single.clubId, base.userClubId);
    expect(CpuPreContractEngine.review(next).state.preContracts.length, 1);
    final arrived = ContractLifecycleEngine.reconcile(next.copyWith(
      season: base.season + 1, currentDate: DateTime(base.season + 1))).state;
    expect(arrived.preContracts.single.status, PreContractStatus.activated);
    expect(arrived.clubs.last.squad.any((p) => p.id == agreement.playerId), isTrue);
    expect(arrived.userClub.squad.any((p) => p.id == agreement.playerId), isFalse);
    expect(arrived.clubs.last.money, next.clubs.last.money);
  });

  test('pré-contrato não ocorre antes de julho nem com caixa insuficiente', () {
    final base = scenario();
    expect(CpuPreContractEngine.review(base.copyWith(currentDate: DateTime(base.season, 6, 1)))
      .state.preContracts, isEmpty);
    final poor = base.copyWith(clubs: [base.userClub, base.clubs.last.copyWith(money: 0)]);
    expect(CpuPreContractEngine.review(poor).state.preContracts, isEmpty);
  });

  test('projeção inclui reforço contratado e não presume renovação de vencidos', () {
    final base = scenario();
    final target = base.userClub.squad.first;
    final signed = PreContractEngine.signForClub(base, target.id,
      buyerId: base.clubs.last.id, salary: 10000, years: 2);
    final buyer = signed.clubs.last;
    expect(buyer.squad.any((p) => p.id == target.id), isFalse);
    expect(CpuPreContractEngine.projectedSquad(signed, buyer).squad.any((p) => p.id == target.id), isTrue);
    expect(CpuPreContractEngine.projectedSquad(signed, signed.userClub).squad.any((p) => p.id == target.id), isFalse);
  });

  test('posição secundária não preenche déficit de titulares naturais', () {
    final base = scenario();
    final target = base.userClub.squad.first;
    final need = CpuSquadNeedsEngine.assess(base.clubs.last).firstWhere((n) => n.position == PlayerPosition.gol);
    final secondary = target.copyWith(primaryPosition: PlayerPosition.zag,
      secondaryPositions: [PlayerPosition.gol]);
    expect(need.matches(secondary), isTrue);
    expect(CpuRecruitmentEngine.isUsefulUpgrade(secondary, need), isFalse);
    expect(CpuRecruitmentEngine.isUsefulUpgrade(target, need), isTrue);
  });

  test('atleta emprestado não pode ser vendido pelo receptor', () {
    final base = scenario();
    final club = base.clubs.last;
    final player = club.squad.first.copyWith(loan: PlayerLoan(parentClubId: base.userClubId,
      endsAt: DateTime(base.season, 12, 31)), listed: true);
    final loanClub = club.copyWith(squad: [player, ...club.squad.skip(1)]);
    expect(CpuSellingEngine.assess(club: loanClub, player: player, season: base.season).sellable, isFalse);
  });
}
