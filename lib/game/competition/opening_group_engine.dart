import '../../domain/club/club.dart';
import '../../domain/league/standing.dart';
import '../../domain/match/match_models.dart';
import '../league/league_engine.dart';

/// Série C ampliada: mantém 'main' para os consumidores financeiros e de
/// calendário. O grupo persistido distingue o formato de saves legados.
abstract final class OpeningGroupEngine {
  static const groupA = 'C-A';
  static const groupB = 'C-B';
  static const size = 14;
  static const rounds = 26;
  static const matches = 364;

  static bool applies(String id, int season, int count) =>
      id == 'br-series-c' && season >= 2028 && count == 28;

  static bool isGrouped(Iterable<MatchFixture> fixtures) => fixtures.any((f) =>
      f.competitionId == 'br-series-c' && f.stageId == 'main' &&
      (f.groupId == groupA || f.groupId == groupB));

  // Provisional deterministic seeding; no dependence on mutable club names.
  static Map<String, List<Club>> split(List<Club> clubs) {
    final sorted = [...clubs]..sort((a, b) => a.id.compareTo(b.id));
    if (sorted.length != size * 2 || sorted.map((c) => c.id).toSet().length != size * 2) {
      throw ArgumentError('Série C ampliada requer 28 clubes distintos.');
    }
    return {groupA: [for (var i = 0; i < sorted.length; i += 2) sorted[i]],
      groupB: [for (var i = 1; i < sorted.length; i += 2) sorted[i]]};
  }

  static List<MatchFixture> generate(List<Club> clubs, int season, DateTime start) => [
    for (final entry in split(clubs).entries)
      for (final f in LeagueEngine.generateDoubleRoundRobin(entry.value,
          season: season, competitionId: 'br-series-c-${entry.key}',
          startDate: start, roundGapDays: const [5]))
        f.copyWith(competitionId: 'br-series-c', groupId: entry.key,
          leg: f.round <= size - 1 ? 1 : 2),
  ]..sort((a,b) => a.round == b.round ? a.id.compareTo(b.id) : a.round.compareTo(b.round));

  static Map<String, List<Standing>> tables(List<Club> clubs, List<MatchFixture> fixtures) => {
    for (final entry in split(clubs).entries) entry.key: LeagueEngine.rebuildStandings(
      entry.value, fixtures.where((f) => f.groupId == entry.key && f.stageId == 'main').toList()),
  };

  /// Interleave corresponding group positions. This is a qualification order,
  /// not a unified league table. Top eight and bottom six have balanced slots.
  static List<Standing> qualificationOrder(Map<String, List<Standing>> tables) => [
    for (var i = 0; i < size; i++) ...[tables[groupA]![i], tables[groupB]![i]],
  ];

  static bool complete(List<Club> clubs, List<MatchFixture> fixtures) {
    if (clubs.length != size * 2 || clubs.map((c) => c.id).toSet().length != size * 2) return false;
    final main = fixtures.where((f) => f.stageId == 'main').toList();
    if (main.length != matches || main.map((f) => f.id).toSet().length != matches ||
        main.any((f) => !f.played || f.score == null)) {
      return false;
    }
    for (final entry in split(clubs).entries) {
      final ids = entry.value.map((c) => c.id).toSet();
      final games = main.where((f) => f.groupId == entry.key).toList();
      if (games.length != matches ~/ 2 || games.any((f) => !ids.contains(f.homeClubId) ||
          !ids.contains(f.awayClubId) || f.homeClubId == f.awayClubId) ||
          games.map((f) => '${f.homeClubId}|${f.awayClubId}').toSet().length != matches ~/ 2) {
        return false;
      }
      for (var round = 1; round <= rounds; round++) {
        final batch = games.where((f) => f.round == round).toList();
        if (batch.length != size ~/ 2 || batch.expand((f) => [f.homeClubId, f.awayClubId]).toSet().length != size) return false;
      }
    }
    return true;
  }
}
