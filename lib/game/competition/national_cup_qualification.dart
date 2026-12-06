import 'staged_cup_rules.dart';

/// Frozen season qualification and ranking. IDs point to the shared club registry.
/// Persist this payload together with fixtures before activating the competition.
class NationalCupQualification {
  NationalCupQualification({required List<String> rankedClubIds,
    required Map<String, List<String>> entries, required this.seed, this.season = 2026})
      : rankedClubIds = List.unmodifiable(rankedClubIds),
        entries = Map.unmodifiable({for (final e in entries.entries)
          e.key: List<String>.unmodifiable(e.value)}) {
    if (this.rankedClubIds.toSet().length != this.rankedClubIds.length ||
        this.rankedClubIds.any((id) => id.isEmpty)) {
      throw ArgumentError('Ranking inválido.');
    }
    NationalCupRules.forSeason(season).validateEntries(this.entries, this.rankedClubIds.toSet());
  }
  final List<String> rankedClubIds;
  final Map<String, List<String>> entries;
  final int seed;
  final int season;

  /// Without state/regional leagues, use an explicit ranking supplied by the
  /// caller (best first), never club names. Prior C/D winners can be supplied
  /// first in specialCandidates; missing regional slots use the ranking.
  factory NationalCupQualification.provisional({required List<String> rankedClubIds,
    required List<String> seriesAIds, List<String> specialCandidates = const [],
    required int seed, int season = 2026}) {
    final rules = NationalCupRules.forSeason(season);
    final specialCount = rules.phases[2].newEntrants;
    final secondCount = rules.phases[1].newEntrants;
    final known = rankedClubIds.toSet();
    if (known.length != rankedClubIds.length || known.length < rules.totalParticipants ||
        seriesAIds.length != 20 || seriesAIds.toSet().length != 20 ||
        !known.containsAll(seriesAIds) || !known.containsAll(specialCandidates)) {
      throw ArgumentError('Universo ou vagas da Série A inválidos.');
    }
    final used = seriesAIds.toSet();
    final special = <String>[];
    for (final id in [...specialCandidates, ...rankedClubIds]) {
      if (used.add(id)) special.add(id);
      if (special.length == specialCount) break;
    }
    final order = {for (var i = 0; i < rankedClubIds.length; i++) rankedClubIds[i]: i};
    special.sort((a, b) => order[a]!.compareTo(order[b]!));
    final state = rankedClubIds.where((id) => !used.contains(id)).take(102).toList();
    return NationalCupQualification(rankedClubIds: rankedClubIds, seed: seed, season: season,
      entries: {'phase-1': state.sublist(secondCount), 'phase-2': state.sublist(0, secondCount),
        'phase-3': special, 'phase-5': seriesAIds});
  }

  NationalCupQualification remapIds(String Function(String) mapId) => NationalCupQualification(
    season: season, seed: seed, rankedClubIds: rankedClubIds.map(mapId).toList(),
    entries: {for (final e in entries.entries) e.key: e.value.map(mapId).toList()},
  );

  Map<String, dynamic> toJson() => {'rankedClubIds': rankedClubIds, 'entries': entries, 'seed': seed, 'season': season};
  factory NationalCupQualification.fromJson(Map<String, dynamic> json) => NationalCupQualification(
    rankedClubIds: List<String>.from(json['rankedClubIds'] as List), seed: json['seed'] as int, season: json['season'] as int? ?? 2026,
    entries: {for (final e in (json['entries'] as Map).entries)
      (e.key as String): List<String>.from(e.value as List)});
}
