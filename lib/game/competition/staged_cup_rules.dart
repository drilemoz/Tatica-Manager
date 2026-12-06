/// Configurable single-elimination phases with staggered entry. A cup uses
/// existing club IDs, never a second copy of a club or its finances.
class CupPhaseRule {
  const CupPhaseRule(this.id, this.newEntrants, this.participants, this.legs);
  final String id;
  final int newEntrants, participants, legs;
  int get ties => participants ~/ 2;
  int get matches => ties * legs;
}

class StagedCupRules {
  const StagedCupRules({required this.competitionId, required this.season,
    required this.phases});
  final String competitionId;
  final int season;
  final List<CupPhaseRule> phases;
  int get totalParticipants => phases.fold(0, (sum, p) => sum + p.newEntrants);
  int get totalMatches => phases.fold(0, (sum, p) => sum + p.matches);

  void validate() {
    var survivors = 0;
    final phaseIds = <String>{};
    if (phases.isEmpty) throw StateError('Copa sem fases.');
    for (final p in phases) {
      if (p.id.isEmpty || !phaseIds.add(p.id) || p.newEntrants < 0 ||
          p.participants < 2 || p.participants.isOdd ||
          p.participants != survivors + p.newEntrants ||
          (p.legs != 1 && p.legs != 2)) {
        throw StateError('Composição inválida na fase ${p.id}.');
      }
      survivors = p.ties;
    }
    if (survivors != 1) throw StateError('Copa sem decisão única.');
  }

  /// Validates slots supplied by a qualification provider. No automatic
  /// substitution or fictional qualification is performed by this class.
  void validateEntries(Map<String, List<String>> entries, Set<String> knownClubIds) {
    validate();
    final used = <String>{};
    if (entries.keys.any((id) => !phases.any((p) => p.id == id))) {
      throw ArgumentError('Fase de entrada desconhecida.');
    }
    for (final p in phases) {
      final ids = entries[p.id] ?? const <String>[];
      if (ids.length != p.newEntrants || ids.any((id) => !knownClubIds.contains(id) || !used.add(id))) {
        throw ArgumentError('Vagas inválidas ou duplicadas: ${p.id}.');
      }
    }
  }

  /// Roster of a phase: preceding winners and newly qualified clubs only.
  /// Draw, home advantage and calendar are intentionally separate concerns.
  List<String> participantsFor(int index, List<String> winners, Map<String, List<String>> entries) {
    validate();
    final phase = phases[index];
    final newcomers = entries[phase.id] ?? const <String>[];
    final ids = [...winners, ...newcomers];
    if (newcomers.length != phase.newEntrants ||
        winners.length != phase.participants - phase.newEntrants ||
        ids.toSet().length != phase.participants || ids.any((id) => id.isEmpty)) {
      throw ArgumentError('Participantes inválidos: ${phase.id}.');
    }
    return List.unmodifiable(ids);
  }
}

/// REC Copa do Brasil 2026, arts. 2 e 10–22. Later years use an explicitly
/// provisional game format until their full regulations are verified.
abstract final class NationalCupRules {
  static const plannedParticipants2027 = 128;
  static const rules2026 = StagedCupRules(competitionId: 'br-national-cup', season: 2026, phases: [
    CupPhaseRule('phase-1', 28, 28, 1),
    CupPhaseRule('phase-2', 74, 88, 1),
    CupPhaseRule('phase-3', 4, 48, 1),
    CupPhaseRule('phase-4', 0, 24, 1),
    CupPhaseRule('phase-5', 20, 32, 2),
    CupPhaseRule('round-16', 0, 16, 2),
    CupPhaseRule('quarterfinal', 0, 8, 2),
    CupPhaseRule('semifinal', 0, 4, 2),
    CupPhaseRule('final', 0, 2, 1),
  ]);

  /// Six special berths from 2027 are confirmed by REC 2026 art. 2 §17.
  /// The opening distribution and draws below are provisional game rules.
  static StagedCupRules forSeason(int season) {
    if (season == 2026) return rules2026;
    if (season < 2026) throw ArgumentError('Temporada da Copa inválida.');
    return StagedCupRules(competitionId: rules2026.competitionId, season: season, phases: [
      const CupPhaseRule('phase-1', 36, 36, 1),
      const CupPhaseRule('phase-2', 66, 84, 1),
      const CupPhaseRule('phase-3', 6, 48, 1),
      ...rules2026.phases.skip(3),
    ]);
  }

  /// First phase: sorted by ranking (best to worst among these 28 entrants),
  /// pair first against last. Home assignment is a separate draw.
  static List<(String, String)> openingPairs(List<String> rankedIds) {
    if (rankedIds.length != 28 || rankedIds.toSet().length != 28 || rankedIds.any((id) => id.isEmpty)) {
      throw ArgumentError('A primeira fase requer 28 IDs distintos.');
    }
    return [for (var i = 0; i < 14; i++) (rankedIds[i], rankedIds[27-i])];
  }
}
