import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/domain/transfer/market_career.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/transfer/market_career_engine.dart';
import 'package:tatica_manager/game/transfer/transfer_engine.dart';

CareerState makeCareer() => CareerFactory.create(
      careerId: 'market-165', careerName: 'Regressão',
      manager: const ManagerProfile(displayName: 'Teste'),
      userClubId: clubSeeds.first.id,
      seed: 20260826,
    ).copyWith(currentDate: DateTime(2026, 4, 20));

TransferNegotiation propose(CareerState state) {
  final target = state.freeAgents.first;
  return MarketCareerEngine.createNegotiation(
    state: state, playerId: target.id, fee: 0,
    salary: target.salary * 2, years: 2, signingBonus: 1000,
    installments: 1,
  );
}

void main() {
  test('motor rejeita proposta fora da janela, mesmo sem controlador', () {
    expect(() => propose(makeCareer().copyWith(currentDate: DateTime(2026, 5, 1))),
        throwsStateError);
  });

  test('encerramento da janela libera reserva e impede reabertura de proposta', () {
    final base = makeCareer();
    final proposal = propose(base);
    final state = base.copyWith(transferNegotiations: [proposal]);
    expect(MarketCareerEngine.reservedCash(state, base.userClubId), 1000);
    final advanced = MarketCareerEngine.advanceDay(
      state.copyWith(currentDate: DateTime(2026, 7, 1)),
    ).state;
    expect(advanced.transferNegotiations.single.status, TransferNegotiationStatus.withdrawn);
    expect(MarketCareerEngine.reservedCash(advanced, base.userClubId), 0);
  });

  test('nova tentativa no mesmo dia recebe identificador diferente', () {
    final base = makeCareer();
    final first = propose(base);
    final closed = MarketCareerEngine.closeNegotiation(
      base.copyWith(transferNegotiations: [first]), first.id,
    );
    expect(propose(closed).id, isNot(first.id));
  });

  test('acordo aceito expira sem conclusão e libera luvas reservadas', () {
    final base = makeCareer();
    final proposal = propose(base);
    final answered = MarketCareerEngine.advanceDay(base.copyWith(
      transferNegotiations: [proposal], currentDate: proposal.nextActionDate,
    )).state;
    final agreement = answered.transferNegotiations.single;
    expect(agreement.status, TransferNegotiationStatus.accepted);
    expect(agreement.nextActionDate.difference(answered.currentDate).inDays, 5);
    final expired = MarketCareerEngine.advanceDay(answered.copyWith(
      currentDate: agreement.nextActionDate.add(const Duration(days: 1)),
    )).state;
    expect(expired.transferNegotiations.single.status, TransferNegotiationStatus.withdrawn);
    expect(MarketCareerEngine.reservedCash(expired, base.userClubId), 0);
  });

  test('mudança de vínculo invalida oferta por agente livre', () {
    final base = makeCareer();
    final proposal = propose(base);
    final target = base.freeAgents.first;
    final other = base.clubs.firstWhere((item) => item.id != base.userClubId);
    final updated = other.copyWith(squad: [...other.squad, target.copyWith(clubId: other.id)]);
    final changed = base.copyWith(
      transferNegotiations: [proposal], freeAgents: base.freeAgents.skip(1).toList(),
      clubs: base.clubs.map((item) => item.id == other.id ? updated : item).toList(),
    );
    expect(MarketCareerEngine.advanceDay(changed).state.transferNegotiations.single.status,
        TransferNegotiationStatus.withdrawn);
  });

  test('execução não aceita vendedor incorreto nem agente livre com taxa', () {
    final base = makeCareer();
    final buyer = base.userClub;
    final seller = base.clubs.firstWhere((item) => item.id != buyer.id);
    final target = base.freeAgents.first;
    expect(TransferEngine.evaluate(player: target, buyer: buyer, seller: seller,
        fee: 0, salary: target.salary * 2, years: 2).accepted, isFalse);
    expect(TransferEngine.evaluate(player: target, buyer: buyer, fee: 1,
        salary: target.salary * 2, years: 2).accepted, isFalse);
  });
}
