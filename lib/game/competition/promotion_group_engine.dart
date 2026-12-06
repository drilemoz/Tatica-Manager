import 'opening_group_engine.dart';
import '../../data/competition_catalog.dart';
import '../../domain/club/club.dart';
import '../../domain/league/standing.dart';
import '../../domain/match/match_models.dart';
import '../../domain/season/competition_state.dart';
import '../league/league_engine.dart';
import '../league/competition_tiebreak.dart';

/// Configured access groups, followed by a two-legged final. The regular
/// table remains separate; group points always start at zero.
abstract final class PromotionGroupEngine {
  static const groupStage = 'promotion-groups';
  static const finalStage = 'promotion-final';

  static String groupId(int index) => 'group-${index + 1}';

  static Map<String, List<String>> seeds(PromotionGroupRules rules, List<Standing> table) => {
    for (var i = 0; i < rules.seedRanks.length; i++)
      groupId(i): [for (final rank in rules.seedRanks[i]) table[rank - 1].clubId],
  };

  static int expectedGroupMatches(PromotionGroupRules rules) => rules.seedRanks.fold<int>(0,
      (sum, ranks) => sum + ranks.length * (ranks.length - 1) ~/ 2 * rules.roundTrips);

  static bool finished(List<MatchFixture> fixtures, int expected) =>
      expected > 0 && fixtures.length == expected &&
      fixtures.map((f) => f.id).toSet().length == expected &&
      fixtures.every((f) => f.played && f.score != null);

  static CompetitionStageState groupState(PromotionGroupRules rules, List<Standing> table,
      List<Club> clubs, List<MatchFixture> fixtures) {
    final groups = seeds(rules, table);
    final tables = <String, List<Standing>>{};
    var completed = true;
    var rounds = 0;
    for (final entry in groups.entries) {
      final matches = fixtures.where((f) => f.stageId == groupStage && f.groupId == entry.key).toList();
      final participants = clubs.where((c) => entry.value.contains(c.id)).toList();
      tables[entry.key] = LeagueEngine.rebuildStandings(participants, matches, stageId: groupStage);
      final expected = entry.value.length * (entry.value.length - 1) ~/ 2 * rules.roundTrips;
      final valid = finished(matches, expected) &&
          participants.length == entry.value.length &&
          matches.every((f) => entry.value.contains(f.homeClubId) && entry.value.contains(f.awayClubId) && f.homeClubId != f.awayClubId) &&
          matches.map((f) => '${f.homeClubId}|${f.awayClubId}').toSet().length == expected &&
          tables[entry.key]!.every((r) => r.played == (entry.value.length - 1) * rules.roundTrips);
      completed = completed && valid;
    }
    final groupFixtures = fixtures.where((f) => f.stageId == groupStage).toList();
    final byRound = <int, List<MatchFixture>>{};
    for (final f in groupFixtures) {
      byRound.putIfAbsent(f.round, () => []).add(f);
    }
    final matchesPerRound = groups.values.fold<int>(0, (sum, ids) => sum + ids.length ~/ 2);
    for (final r in byRound.keys.toList()..sort()) {
      final games = byRound[r]!;
      if (!finished(games, matchesPerRound) ||
          games.expand((f) => [f.homeClubId, f.awayClubId]).toSet().length != matchesPerRound * 2) {
        break;
      }
      rounds++;
    }
    return CompetitionStageState(id: groupStage, kind: CompetitionStageKind.group,
      index: 1, participantClubIds: groups.values.expand((ids) => ids).toList(),
      standingsByGroup: tables, roundIndex: rounds,
      completed: completed && rounds == (rules.seedRanks.first.length - 1) * rules.roundTrips &&
          finished(groupFixtures, expectedGroupMatches(rules)));
  }

  /// Deterministic home advantage ordering from the sum of the two phases.
  static List<String> finalists(CompetitionStageState groups, List<Standing> regular, {List<MatchFixture> fixtures = const []}) {
    final leaders = groups.standingsByGroup.values.map((rows) => rows.first).toList();
    final opening = {for (final row in regular) row.clubId: row};
    final modern = fixtures.isNotEmpty && CompetitionTiebreak.hasCompleteCards(fixtures.where((f) => f.stageId != finalStage));
    final seed = fixtures.isEmpty ? '' : '${fixtures.first.competitionId}|${fixtures.first.date.year}|final-home';
    leaders.sort((a, b) {
      final x = opening[a.clubId]!;
      final y = opening[b.clubId]!;
      for (final cmp in [
        (b.points + y.points).compareTo(a.points + x.points),
        (b.wins + y.wins).compareTo(a.wins + x.wins),
        (b.goalDifference + y.goalDifference).compareTo(a.goalDifference + x.goalDifference),
        if (!modern) (b.goalsFor + y.goalsFor).compareTo(a.goalsFor + x.goalsFor),
      ]) {
        if (cmp != 0) return cmp;
      }
      return modern ? CompetitionTiebreak.draw(a.clubId, b.clubId, seed) : a.clubId.compareTo(b.clubId);
    });
    return leaders.map((r) => r.clubId).toList();
  }

  /// Final ranking: finalists, other promoted teams, eliminated group teams,
  /// then the clubs eliminated in the opening phase. No display-name tie break.
  static List<String> finalRanking(PromotionGroupRules rules,
      CompetitionStageState groups, List<Standing> regular, List<MatchFixture> finals, {List<MatchFixture> fixtures = const []}) {
    final winner = champion(finals);
    if (!groups.completed || winner == null) return const [];
    final opening = {for (final row in regular) row.clubId: row};
    final groupRows = groups.standingsByGroup.values.expand((rows) => rows).toList();
    final finalistsIds = finalists(groups, regular, fixtures: fixtures);
    final campaign = fixtures.where((f) => f.stageId != finalStage).toList();
    final modern = campaign.isNotEmpty && CompetitionTiebreak.hasCompleteCards(campaign);
    final cards = CompetitionTiebreak.cards(campaign);
    final seed = campaign.isEmpty ? '' : '${campaign.first.competitionId}|${campaign.first.date.year}|ranking';
    if (!finalistsIds.contains(winner)) return const [];
    int compare(Standing a, Standing b) {
      final x = opening[a.clubId]!;
      final y = opening[b.clubId]!;
      for (final cmp in [
        (b.points + y.points).compareTo(a.points + x.points),
        (b.wins + y.wins).compareTo(a.wins + x.wins),
        (b.goalDifference + y.goalDifference).compareTo(a.goalDifference + x.goalDifference),
        (b.goalsFor + y.goalsFor).compareTo(a.goalsFor + x.goalsFor),
      ]) {
        if (cmp != 0) return cmp;
      }
      if (modern) {
        final card = CompetitionTiebreak.compareCards(a.clubId, b.clubId, cards);
        return card != 0 ? card : CompetitionTiebreak.draw(a.clubId, b.clubId, seed);
      }
      return a.clubId.compareTo(b.clubId);
    }
    final promotedIds = promoted(rules, groups);
    final others = groupRows.where((r) => promotedIds.contains(r.clubId) && !finalistsIds.contains(r.clubId)).toList()..sort(compare);
    final eliminated = groupRows.where((r) => !promotedIds.contains(r.clubId)).toList()..sort(compare);
    final groupIds = groupRows.map((r) => r.clubId).toSet();
    return [winner, ...finalistsIds.where((id) => id != winner),
      ...others.map((r) => r.clubId), ...eliminated.map((r) => r.clubId),
      ...regular.where((r) => !groupIds.contains(r.clubId)).map((r) => r.clubId)];
  }

  static Set<String> promoted(PromotionGroupRules rules, CompetitionStageState groups) => {
    if (groups.completed)
      for (final rows in groups.standingsByGroup.values)
        ...rows.take(rules.promotedPerGroup).map((r) => r.clubId),
  };

  /// Aggregate score, then recorded shootout. Old fixtures without a
  /// shootout retain their original deterministic winner.
  static String? champion(List<MatchFixture> matches) {
    if (!finished(matches, 2)) return null;
    final first = matches.where((f) => f.leg == 1).toList();
    final second = matches.where((f) => f.leg == 2).toList();
    if (first.length != 1 || second.length != 1) return null;
    final a = first.single;
    final b = second.single;
    if (a.homeClubId != b.awayClubId || a.awayClubId != b.homeClubId) return null;
    final home = a.score!.home + b.score!.away;
    final away = a.score!.away + b.score!.home;
    if (home != away) return home > away ? a.homeClubId : a.awayClubId;
    final penalties = b.penaltyScore;
    if (penalties != null && penalties.home != penalties.away) {
      return penalties.home > penalties.away ? b.homeClubId : b.awayClubId;
    }
    final seed = '${a.id}-${a.homeClubId}-${a.awayClubId}-${a.score!.display}-${b.score!.display}'.codeUnits.fold<int>(0, (value, char) => (value * 31 + char) & 0x7fffffff);
    return seed.isEven ? a.homeClubId : a.awayClubId;
  }

  /// Generates only the next phase. Existing phase fixtures are never replaced.
  static List<MatchFixture> nextFixtures({required PromotionGroupRules rules,
    required int season, required String competitionId, required DateTime currentDate,
    required List<Club> clubs, required List<Standing> table, required List<MatchFixture> fixtures}) {
    final main = fixtures.where((f) => f.stageId == 'main').toList();
    final grouped = OpeningGroupEngine.isGrouped(main);
    final participantIds = table.map((r) => r.clubId).toSet();
    final complete = grouped ? OpeningGroupEngine.complete(
        clubs.where((c) => participantIds.contains(c.id)).toList(), main) :
        finished(main, table.length * (table.length - 1) ~/ 2) &&
        table.every((r) => r.played == table.length - 1);
    if (table.isEmpty || !complete) {
      return const [];
    }
    if (rules.seedRanks.length != 2 || rules.roundTrips != 2 || rules.finalLegs != 2 ||
        rules.finalistsPerGroup != 1 || rules.seedRanks.expand((r) => r).any((r) => r < 1 || r > table.length)) {
      return const [];
    }
    final groupMatches = fixtures.where((f) => f.stageId == groupStage).toList();
    DateTime nextDate(List<MatchFixture> previous) {
      final last = previous.map((f) => f.date).reduce((a, b) => a.isAfter(b) ? a : b);
      final base = currentDate.isAfter(last) ? currentDate : last;
      return DateTime(base.year, base.month, base.day + 6);
    }
    int lastRound(List<MatchFixture> previous) => previous.map((f) => f.round).reduce((a, b) => a > b ? a : b);
    final finalMatches = fixtures.where((f) => f.stageId == finalStage).toList();
    List<MatchFixture> recover(List<MatchFixture> expected, List<MatchFixture> existing) {
      if (existing.isEmpty) return expected;
      final byId = {for (final f in expected) f.id: f};
      // Never replace incompatible existing participants or duplicate IDs.
      if (existing.map((f) => f.id).toSet().length != existing.length || existing.any((f) {
        final e = byId[f.id];
        return e == null || e.homeClubId != f.homeClubId || e.awayClubId != f.awayClubId ||
            e.round != f.round || e.groupId != f.groupId || e.leg != f.leg;
      })) {
        return const [];
      }
      final ids = existing.map((f) => f.id).toSet();
      final today = DateTime(currentDate.year, currentDate.month, currentDate.day);
      return expected.where((f) => !ids.contains(f.id) && !f.date.isBefore(today)).toList();
    }
    if (groupMatches.length < expectedGroupMatches(rules)) {
      if (finalMatches.isNotEmpty) return const [];
      final result = <MatchFixture>[];
      final offset = lastRound(main);
      final anchor = groupMatches.firstOrNull;
      final start = anchor == null ? nextDate(main) : DateTime(anchor.date.year, anchor.date.month,
          anchor.date.day - (anchor.round - offset - 1) * 6);
      final byId = {for (final club in clubs) club.id: club};
      for (final entry in seeds(rules, table).entries) {
        final participants = entry.value.map((id) => byId[id]!).toList();
        final games = LeagueEngine.generateDoubleRoundRobin(participants, season: season,
          competitionId: '$competitionId-${entry.key}', startDate: start, roundGapDays: const [6]);
        for (final f in games) {
          result.add(MatchFixture(id: f.id, round: offset + f.round, homeClubId: f.homeClubId,
            awayClubId: f.awayClubId, date: f.date, competitionId: competitionId,
            stageId: groupStage, groupId: entry.key, leg: f.round <= participants.length - 1 ? 1 : 2,
            kickoffHour: f.kickoffHour, kickoffMinute: f.kickoffMinute));
        }
      }
      return recover(result, groupMatches);
    }
    final groups = groupState(rules, table, clubs, fixtures);
    if (!groups.completed || finalMatches.length >= rules.finalLegs) return const [];
    final leaders = finalists(groups, table, fixtures: fixtures);
    final offset = lastRound(groupMatches);
    final anchor = finalMatches.firstOrNull;
    final start = anchor == null ? nextDate(groupMatches) : DateTime(anchor.date.year, anchor.date.month,
        anchor.date.day - (anchor.leg - 1) * 6);
    final tie = '$competitionId-$season-final';
    return recover([for (var leg = 1; leg <= 2; leg++) MatchFixture(
      id: '$tie-$leg', round: offset + leg, homeClubId: leaders[leg == 1 ? 1 : 0],
      awayClubId: leaders[leg == 1 ? 0 : 1], date: start.add(Duration(days: (leg - 1) * 6)),
      competitionId: competitionId, stageId: finalStage, tieId: tie, leg: leg,
    )], finalMatches);
  }
}
