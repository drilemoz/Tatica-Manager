import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/game/competition/national_cup_engine.dart';
import 'package:tatica_manager/game/competition/national_cup_progress.dart';
import 'package:tatica_manager/game/competition/national_cup_qualification.dart';
import 'package:tatica_manager/game/season/calendar_engine.dart';

void main() {
  final ids = List.generate(156, (i) => 'club-$i');
  final plan = NationalCupQualification.provisional(rankedClubIds: ids,
    seriesAIds: ids.take(20).toList(), seed: 195);
  final start = DateTime(2026, 1, 1);
  final opening = NationalCupEngine.nextPhase(plan, [], notBefore: start);
  test('fase completa em quantidade não aceita ID de confronto repetido', () {
    final malformed = [...opening];
    malformed[1] = malformed[1].copyWith(tieId: malformed.first.tieId);
    expect(() => NationalCupEngine.nextPhase(plan, malformed, notBefore: start), throwsStateError);
  });
  test('rejeita fixture de fase desconhecida ou ano errado', () {
    for (final bad in [opening.first.copyWith(stageId: 'unknown'),
      opening.first.copyWith(date: DateTime(2027, 1, 1))]) {
      expect(() => NationalCupEngine.nextPhase(plan, [bad, ...opening.skip(1)],
        notBefore: start), throwsStateError);
    }
  });
  test('não apresenta vencedor antes da volta e orienta agregado pelo mando da volta', () {
    final first = MatchFixture(id: 'first', round: 5, homeClubId: 'a', awayClubId: 'b',
      date: DateTime(2026, 4, 22), competitionId: 'br-national-cup', stageId: 'phase-5',
      tieId: 'G001', played: true, score: const MatchScore(2, 0));
    final second = MatchFixture(id: 'second', round: 5, homeClubId: 'b', awayClubId: 'a',
      date: DateTime(2026, 4, 29), competitionId: 'br-national-cup', stageId: 'phase-5',
      tieId: 'G001', leg: 2, played: true, score: const MatchScore(2, 0),
      penaltyScore: const MatchScore(3, 4));
    expect(NationalCupProgress.decidedTie(first, [first, second]), isNull);
    final decision = NationalCupProgress.decidedTie(second, [first, second])!;
    expect(decision.aggregate.display, '2 - 2');
    expect(decision.winnerId, 'a');
    expect(NationalCupProgress.decidedTie(second, [second]), isNull);
  });
  test('preparação não invade ano anterior, mesmo sem jogo do usuário', () {
    final first = opening.first.copyWith(date: DateTime(2026, 1, 2));
    expect(CareerCalendarEngine.initialDateFor(fixtures: [first],
      userClubId: first.homeClubId, season: 2026), start);
    expect(CareerCalendarEngine.initialDateFor(fixtures: [first],
      userClubId: 'not-in-fixture', season: 2026), start);
  });
}
