import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/competition_catalog.dart';
import 'package:tatica_manager/game/competition/competition_schedule_engine.dart';
import 'package:tatica_manager/game/competition/staged_cup_rules.dart';

void main() {
  test('Copa Nacional 2026: fases, entradas, confrontos e IDs únicos', () {
    const rules = NationalCupRules.rules2026;
    rules.validate();
    expect(rules.totalParticipants, 126);
    expect(rules.totalMatches, 155);
    expect(rules.phases.map((p) => p.participants), [28, 88, 48, 24, 32, 16, 8, 4, 2]);
    expect(rules.phases.map((p) => p.legs), [1, 1, 1, 1, 2, 2, 2, 2, 1]);
    final known = CompetitionCatalog.allSeries.expand((s) => s.clubIds).toList();
    var cursor = 0;
    final entries = <String, List<String>>{};
    for (final phase in rules.phases) {
      entries[phase.id] = known.sublist(cursor, cursor + phase.newEntrants);
      cursor += phase.newEntrants;
    }
    rules.validateEntries(entries, known.toSet());
    final first = entries['phase-1']!;
    expect(NationalCupRules.openingPairs(first).first, (first.first, first.last));
    var winners = <String>[];
    for (var i = 0; i < rules.phases.length; i++) {
      final roster = rules.participantsFor(i, winners, entries);
      expect(roster, hasLength(rules.phases[i].participants));
      winners = roster.take(rules.phases[i].ties).toList();
    }
    expect(winners, hasLength(1));
    entries['phase-2']![0] = first.first;
    expect(() => rules.validateEntries(entries, known.toSet()), throwsArgumentError);
    expect(CompetitionScheduleEngine.canGenerate(CompetitionCatalog.plannedNationalCup), isFalse);
    expect(NationalCupRules.plannedParticipants2027, 128);
  });
}
