import '../../data/competition_catalog.dart';
import '../../domain/club/club.dart';
import '../../domain/match/match_models.dart';
import '../league/league_engine.dart';

/// Pure schedule builder. Does not activate careers or advance phases.
abstract final class GroupKnockoutScheduleEngine {
  /// Initial order encodes the regional grouping. Later seasons must supply
  /// a newly seeded order instead of reusing the 2026 membership.
  static Map<String, List<String>> groups(CompetitionSeries competition,
      List<String> orderedClubIds) {
    final rules = competition.groupKnockoutRules;
    if (rules == null || rules.groupSize < 2 || rules.groupSize.isOdd ||
        rules.groupCount < 1 || rules.roundTrips < 1 || rules.roundTrips > 2 ||
        rules.qualifiersPerGroup < 1 || rules.qualifiersPerGroup > rules.groupSize ||
        orderedClubIds.length != rules.groupCount * rules.groupSize ||
        orderedClubIds.toSet().length != orderedClubIds.length) {
      throw ArgumentError('Composição de grupos inválida.');
    }
    return {
      for (var i = 0; i < rules.groupCount; i++)
        'A${i + 1}': List.unmodifiable(orderedClubIds.sublist(
            i * rules.groupSize, (i + 1) * rules.groupSize)),
    };
  }

  static List<MatchFixture> opening({required CompetitionSeries competition,
      required List<String> orderedClubIds, required List<Club> clubs,
      required int season}) {
    final grouped = groups(competition, orderedClubIds);
    final rules = competition.groupKnockoutRules!;
    final byId = {for (final club in clubs) club.id: club};
    if (byId.length != clubs.length || !orderedClubIds.every(byId.containsKey)) {
      throw ArgumentError('Clube ausente ou duplicado no calendário.');
    }
    final fixtures = <MatchFixture>[];
    for (final group in grouped.entries) {
      final generated = LeagueEngine.generateDoubleRoundRobin(
        group.value.map((id) => byId[id]!).toList(), season: season,
        competitionId: competition.id, roundGapDays: const [7],
        startDate: DateTime(season, competition.calendarStartMonth,
            competition.calendarStartDay),
      );
      for (final f in generated.where((f) => f.round <= rules.openingRounds)) {
        fixtures.add(MatchFixture(
          id: '${f.id}-${group.key}', round: f.round, homeClubId: f.homeClubId,
          awayClubId: f.awayClubId, date: f.date, competitionId: competition.id,
          stageId: 'groups', groupId: group.key,
          leg: f.round < rules.groupSize ? 1 : 2,
          kickoffHour: f.kickoffHour, kickoffMinute: f.kickoffMinute,
        ));
      }
    }
    fixtures.sort((a, b) => a.round.compareTo(b.round) != 0
        ? a.round.compareTo(b.round) : a.id.compareTo(b.id));
    return fixtures;
  }

  /// Pair adjacent regional groups, first against last qualified, etc.
  /// The lists must contain the already validated final rankings.
  static List<(String, String)> firstKnockoutPairs({
    required CompetitionSeries competition,
    required Map<String, List<String>> rankedGroups,
    required List<String> orderedClubIds,
  }) {
    final expected = groups(competition, orderedClubIds);
    final rules = competition.groupKnockoutRules!;
    if (rules.groupCount.isOdd || rankedGroups.length != expected.length) {
      throw ArgumentError('Chaves regionais incompletas.');
    }
    for (final entry in expected.entries) {
      final ranked = rankedGroups[entry.key];
      if (ranked == null || ranked.length != entry.value.length ||
          ranked.toSet().length != ranked.length ||
          !ranked.every(entry.value.contains)) {
        throw ArgumentError('Classificação inválida: ${entry.key}.');
      }
    }
    final pairs = <(String, String)>[];
    for (var i = 1; i <= rules.groupCount; i += 2) {
      final a = rankedGroups['A$i']!;
      final b = rankedGroups['A${i + 1}']!;
      if (rules.regionalPairSeeds.isNotEmpty) {
        final seeds = rules.regionalPairSeeds.expand((p) => [p.$1, p.$2]).toList();
        if (seeds.length != rules.qualifiersPerGroup * 2 ||
            seeds.toSet().length != seeds.length ||
            seeds.any((rank) => rank == 0 || rank.abs() > rules.qualifiersPerGroup) ||
            rules.regionalPairSeeds.any((pair) => pair.$1.sign == pair.$2.sign)) {
          throw ArgumentError('Ordem das chaves inválida.');
        }
        String club(int rank) => rank > 0 ? a[rank - 1] : b[-rank - 1];
        for (final seed in rules.regionalPairSeeds) {
          pairs.add((club(seed.$1), club(seed.$2)));
        }
      } else {
        for (var rank = 0; rank < rules.qualifiersPerGroup; rank++) {
          pairs.add((a[rank], b[rules.qualifiersPerGroup - rank - 1]));
        }
      }
    }
    return pairs;
  }
}
