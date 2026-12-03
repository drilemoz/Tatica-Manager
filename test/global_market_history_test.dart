import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/domain/transfer/market_career.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/cpu/cpu_manager_engine.dart';
import 'package:tatica_manager/game/cpu/cpu_market_news_engine.dart';
import 'package:tatica_manager/game/transfer/market_career_engine.dart';

CareerState makeCareer() => CareerFactory.create(
  careerId: 'history-173', careerName: 'Histórico',
  manager: const ManagerProfile(displayName: 'Teste'),
  userClubId: clubSeeds.first.id, seed: 20260826,
);

void main() {
  test('negócios CPU persistem sem duplicar e sem reservar caixa', () {
    final state = makeCareer();
    final buyer = state.clubs.firstWhere((c) => c.id != state.userClubId);
    final player = buyer.squad.first;
    final result = CpuMarketResult(clubs: state.clubs, freeAgents: state.freeAgents,
      moves: [CpuMarketMove(type: CpuMarketMoveType.freeAgentSigning,
        playerId: player.id, playerName: player.displayName, toClubId: buyer.id, fee: 0)]);
    final records = CpuMarketNewsEngine.recordMoves(result: result,
      date: state.currentDate, season: state.season, round: 2, existing: []);
    final repeated = CpuMarketNewsEngine.recordMoves(result: result,
      date: state.currentDate, season: state.season, round: 2, existing: records);
    expect(repeated, hasLength(1));
    expect(repeated.single.status, TransferNegotiationStatus.completed);
    expect(repeated.single.playerName, player.displayName);
    expect(repeated.single.completedAt, state.currentDate);
    final restored = TransferNegotiation.fromJson(repeated.single.toJson());
    expect(restored.playerName, player.displayName);
    expect(restored.completedAt, state.currentDate);
    expect(MarketCareerEngine.reservedCash(state.copyWith(
      transferNegotiations: repeated), buyer.id), 0);
  });

  test('histórico legado não inventa data de conclusão', () {
    final legacy = TransferNegotiation.fromJson({
      'id': 'old', 'playerId': 'p', 'toClubId': 'c', 'status': 'completed',
      'startedAt': '2026-01-01T00:00:00',
    });
    expect(legacy.completedAt, isNull);
    expect(legacy.playerName, isNull);
    expect(legacy.status.isOpen, isFalse);
  });

  test('relatório completo estabiliza e pode ser removido', () {
    var state = makeCareer();
    final player = state.clubs.firstWhere((c) => c.id != state.userClubId).squad.first;
    state = MarketCareerEngine.startScouting(state, player.id);
    for (var i = 0; i < 6; i++) {
      state = MarketCareerEngine.advanceDay(state.copyWith(
        currentDate: state.currentDate.add(const Duration(days: 1)),
      )).state;
    }
    expect(state.scoutingReports.single.level, ScoutingLevel.complete);
    expect(state.scoutingReports.single.daysObserved, 4);
    final stopped = MarketCareerEngine.stopScouting(state, player.id);
    expect(stopped.scoutingReports, isEmpty);
    expect(state.scoutingReports, hasLength(1));
  });
}
