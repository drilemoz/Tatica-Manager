import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/contract/contract.dart';
import 'package:tatica_manager/domain/finance/finance.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/contract/contract_engine.dart';
import 'package:tatica_manager/game/finance/finance_engine.dart';
import 'package:tatica_manager/game/transfer/transfer_engine.dart';

void main() {
  final career = CareerFactory.create(careerId: 'terms-test',
    careerName: 'Contratos', manager: const ManagerProfile(displayName: 'Teste'),
    userClubId: clubSeeds.first.id);

  test('save legado não recebe novos custos; contrato preserva cláusulas no JSON', () {
    final old = PlayerContract.fromJson({'salary': 10000, 'endSeason': 2028});
    expect(old.winBonus, 0);
    expect(old.agentCommission, 0);
    expect(old.releaseFee, 0);
    final player = career.userClub.squad.first;
    final contract = ContractEngine.signedContract(player: player,
      salary: 10000, endSeason: 2029, package: 20000);
    expect(contract.agentCommission, 1000);
    expect(contract.winBonus, 100);
    expect(PlayerContract.fromJson(contract.toJson()).toJson(), contract.toJson());
    expect(contract.copyWith(endSeason: 2030).releaseFee, contract.releaseFee);
    expect(ContractEngine.agentName(player), ContractEngine.agentName(player.copyWith(morale: 1)));
  });

  test('compra cobra pacote uma vez e comissão não é débito adicional', () {
    final buyer = career.userClub.copyWith(money: 1000000000, transferBudget: 1000000000);
    final seller = career.clubs.firstWhere((club) => club.id != buyer.id);
    final player = seller.squad.first;
    final fee = TransferEngine.minimumFee(player: player, buyer: buyer, seller: seller);
    final salary = player.salary * 2;
    final package = ContractEngine.signingPackage(salary);
    final result = TransferEngine.execute(player: player, buyer: buyer, seller: seller,
      fee: fee, salary: salary, years: 2, season: career.season, signingBonus: package);
    expect(result.decision.accepted, isTrue);
    expect(result.buyer.money, buyer.money - fee - package);
    expect(result.seller!.money, seller.money + fee);
    expect(result.player.contract.agentCommission, package ~/ 20);
    final poor = TransferEngine.evaluate(player: player, buyer: buyer.copyWith(money: fee),
      seller: seller, fee: fee, salary: salary, years: 2, signingBonus: package);
    expect(poor.accepted, isFalse);
  });

  test('vitória paga apenas participante e não repete partida já registrada', () {
    final club = career.userClub;
    final player = club.squad.first;
    final signed = player.copyWith(contract: ContractEngine.signedContract(player: player,
      salary: 10000, endSeason: career.season + 2, package: 20000));
    final base = career.copyWith(clubs: career.clubs.map((c) => c.id == club.id
      ? c.copyWith(squad: [signed, ...c.squad.skip(1)]) : c).toList());
    final fixture = base.nextUserFixture!;
    final played = fixture.copyWith(played: true,
      score: fixture.homeClubId == club.id ? const MatchScore(1, 0) : const MatchScore(0, 1));
    final fixtures = base.fixtures.map((f) => f.id == fixture.id ? played : f).toList();
    final result = FinanceEngine.settlePlayedFixture(career: base, clubs: base.clubs,
      fixtures: fixtures, fixture: fixture, participantsByClub: {club.id: {player.id}});
    expect(result.transactions.singleWhere((t) => t.kind == FinanceKind.matchBonus).amount, -100);
    final noParticipants = FinanceEngine.settlePlayedFixture(career: base, clubs: base.clubs,
      fixtures: fixtures, fixture: fixture);
    expect(noParticipants.transactions.where((t) => t.kind == FinanceKind.matchBonus), isEmpty);
    final repeated = FinanceEngine.settlePlayedFixture(career: base.copyWith(fixtures: fixtures),
      clubs: result.clubs, fixtures: fixtures, fixture: fixture, participantsByClub: {club.id: {player.id}});
    expect(repeated.transactions, isEmpty);
    expect(repeated.clubs.map((c) => c.money), result.clubs.map((c) => c.money));
  });
}
