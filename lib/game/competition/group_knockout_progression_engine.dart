import '../../data/competition_catalog.dart';
import '../../domain/club/club.dart';
import '../../domain/league/standing.dart';
import '../../domain/match/match_models.dart';
import '../../domain/season/competition_state.dart';
import '../../domain/season/competition_season_record.dart';
import '../league/competition_tiebreak.dart';
import 'group_knockout_schedule_engine.dart';

/// Group + two-leg bracket with explicit regional paths and reseeding.
/// Currently enabled only for the catalog's 2026 Série D format. No career
/// activation, economic settlement or membership changes happen here.
abstract final class GroupKnockoutProgressionEngine {
  static const groupsStage = 'groups';
  static const stages = ['round-64', 'round-32', 'round-16', 'quarterfinal',
    'semifinal', 'access-playoff', 'final'];

  static int _sport(Standing a, Standing b) {
    for (final c in [b.points.compareTo(a.points), b.wins.compareTo(a.wins),
      b.goalDifference.compareTo(a.goalDifference), b.goalsFor.compareTo(a.goalsFor)]) {
      if (c != 0) return c;
    }
    return 0;
  }

  /// Accumulated ranking uses only regulation-time scores and card counts.
  /// Head-to-head is considered only in a group and only for exactly two tied clubs.
  static List<Standing> rank(List<Club> clubs, List<MatchFixture> fixtures,
      {required String seed, bool group = false}) {
    final byId = {for (final c in clubs) c.id: Standing(clubId: c.id, clubName: c.name)};
    void add(String id, int goals, int against) {
      final row = byId[id];
      if (row == null) return;
      byId[id] = row.copyWith(played: row.played + 1,
        goalsFor: row.goalsFor + goals, goalsAgainst: row.goalsAgainst + against,
        wins: row.wins + (goals > against ? 1 : 0),
        draws: row.draws + (goals == against ? 1 : 0),
        losses: row.losses + (goals < against ? 1 : 0),
        points: row.points + (goals > against ? 3 : goals == against ? 1 : 0));
    }
    for (final f in fixtures.where(_done)) {
      add(f.homeClubId, f.score!.home, f.score!.away);
      add(f.awayClubId, f.score!.away, f.score!.home);
    }
    final rows = byId.values.toList()..sort(_sport);
    final cards = CompetitionTiebreak.cards(fixtures);
    final completeCards = CompetitionTiebreak.hasCompleteCards(fixtures);
    final result = <Standing>[];
    for (var start = 0; start < rows.length;) {
      var end = start + 1;
      while (end < rows.length && _sport(rows[start], rows[end]) == 0) { end++; }
      final tied = rows.sublist(start, end);
      var direct = 0;
      if (group && tied.length == 2) {
        final a = tied.first.clubId, b = tied.last.clubId;
        final games = fixtures.where((f) => f.played && f.score != null &&
          ((f.homeClubId == a && f.awayClubId == b) ||
          (f.homeClubId == b && f.awayClubId == a))).toList();
        if (games.length == 2 && games.first.homeClubId != games.last.homeClubId) {
          direct = games.fold<int>(0, (sum, f) => sum +
            (f.homeClubId == a ? f.score!.home - f.score!.away : f.score!.away - f.score!.home));
        }
      }
      if (direct < 0) {
        result.addAll(tied.reversed);
      } else if (direct > 0) {
        result.addAll(tied);
      } else {
        tied.sort((a, b) {
          final card = completeCards ? CompetitionTiebreak.compareCards(a.clubId, b.clubId, cards) : 0;
          return card != 0 ? card : CompetitionTiebreak.draw(a.clubId, b.clubId, seed);
        });
        result.addAll(tied);
      }
      start = end;
    }
    return result;
  }

  static bool _done(MatchFixture f) => f.played && f.score != null;

  /// The return host is the better seed for access playoffs. When points and
  /// goal difference are tied the return host advances, without a shootout.
  static String? winner(List<MatchFixture> legs, {bool playoffAdvantage = false}) {
    if (legs.length != 2 || !legs.every(_done)) return null;
    final first = legs.where((f) => f.leg == 1).toList();
    final second = legs.where((f) => f.leg == 2).toList();
    if (first.length != 1 || second.length != 1) return null;
    final a = first.single, b = second.single;
    if (a.homeClubId != b.awayClubId || a.awayClubId != b.homeClubId ||
        a.homeClubId == a.awayClubId || a.tieId == null || a.tieId != b.tieId ||
        a.stageId != b.stageId || a.competitionId != b.competitionId) {
      return null;
    }
    final diff1 = a.score!.away - a.score!.home;
    final diff2 = b.score!.home - b.score!.away;
    if (playoffAdvantage) {
      int points(int d) => d > 0 ? 3 : d == 0 ? 1 : 0;
      final diff = points(diff1) + points(diff2) - points(-diff1) - points(-diff2);
      if (diff != 0) return diff > 0 ? b.homeClubId : b.awayClubId;
    }
    final aggregate = diff1 + diff2;
    if (aggregate != 0) return aggregate > 0 ? b.homeClubId : b.awayClubId;
    if (playoffAdvantage) return b.homeClubId;
    final penalties = b.penaltyScore;
    if (penalties == null || penalties.home == penalties.away) return null;
    return penalties.home > penalties.away ? b.homeClubId : b.awayClubId;
  }

  static _BracketSnapshot _inspect({required CompetitionSeries competition,
      required List<String> orderedClubIds, required List<Club> clubs,
      required List<MatchFixture> fixtures, required int season}) {
    final rules = competition.groupKnockoutRules!;
    if (rules.groupCount != 16 || rules.groupSize != 6 || rules.roundTrips != 2 ||
        rules.qualifiersPerGroup != 4 || rules.knockoutLegs != 2 ||
        rules.knockoutEntrants.join(',') != '64,32,16,8,4,2' ||
        rules.playoffAfterEntrants != 8 || !rules.playoffBetterCampaignOnTie) {
      throw UnsupportedError('Formato de chaveamento não configurado.');
    }
    final grouped = GroupKnockoutScheduleEngine.groups(competition, orderedClubIds);
    final byId = {for (final c in clubs) c.id: c};
    if (!orderedClubIds.every(byId.containsKey)) throw ArgumentError('Participantes ausentes.');
    final games = fixtures.where((f) => f.competitionId == competition.id).toList();
    final opening = games.where((f) => f.stageId == groupsStage).toList();
    final tables = <String, List<Standing>>{};
    final stageStates = <CompetitionStageState>[];
    var groupComplete = opening.length == rules.openingMatches &&
      opening.map((f) => f.id).toSet().length == opening.length;
    var completedRound = rules.openingRounds;
    for (final entry in grouped.entries) {
      final groupGames = opening.where((f) => f.groupId == entry.key).toList();
      final pairs = <(String, String)>{};
      for (final f in groupGames) {
        if (!entry.value.contains(f.homeClubId) || !entry.value.contains(f.awayClubId) ||
            f.homeClubId == f.awayClubId || !pairs.add((f.homeClubId, f.awayClubId))) {
          groupComplete = false;
        }
      }
      if (pairs.length != rules.groupSize * (rules.groupSize - 1) || !groupGames.every(_done)) groupComplete = false;
      for (var r = 1; r <= rules.openingRounds; r++) {
        final round = groupGames.where((f) => f.round == r).toList();
        if (round.length != rules.groupSize ~/ 2 || !round.every(_done) ||
            round.expand((f) => [f.homeClubId, f.awayClubId]).toSet().length != rules.groupSize) {
          if (completedRound >= r) completedRound = r - 1;
          groupComplete = false;
        }
      }
      tables[entry.key] = rank(entry.value.map((id) => byId[id]!).toList(), groupGames,
        seed: '${competition.id}|$season|${entry.key}', group: true);
    }
    stageStates.add(CompetitionStageState(id: groupsStage, kind: CompetitionStageKind.group,
      participantClubIds: orderedClubIds, roundIndex: completedRound,
      standingsByGroup: tables, completed: groupComplete));
    final snapshot = _BracketSnapshot(stageStates);
    if (!groupComplete) return snapshot;
    List<String> campaign(Iterable<String> ids, List<MatchFixture> through) => rank(
      ids.map((id) => byId[id]!).toList(), through,
      seed: '${competition.id}|$season|campaign').map((s) => s.clubId).toList();
    final through = [...opening];
    final eliminated = <String, List<String>>{};
    List<(String, String)> regional(List<String> w) => [for (var i = 0; i < w.length; i += 8) ...[
      (w[i], w[i+5]), (w[i+1], w[i+4]), (w[i+2], w[i+7]), (w[i+3], w[i+6])]];
    List<(String, String)> seeded(List<String> w, List<(int, int)> pairs) =>
      pairs.map((p) => (w[p.$1-1], w[p.$2-1])).toList();
    final pairs = GroupKnockoutScheduleEngine.firstKnockoutPairs(competition: competition,
      rankedGroups: tables.map((k, v) => MapEntry(k, v.map((r) => r.clubId).toList())), orderedClubIds: orderedClubIds);
    eliminated[groupsStage] = orderedClubIds.where((id) => !pairs.any((p) => p.$1 == id || p.$2 == id)).toList();
    List<String>? phase(String stage, String prefix, int index, int round,
        List<(String, String)> pairings, {bool first = false, bool playoff = false}) {
      final participants = pairings.expand((p) => [p.$1, p.$2]).toList();
      final order = first ? participants : campaign(participants, through);
      final existing = games.where((f) => f.stageId == stage).toList();
      final winners = <String>[], losers = <String>[];
      var valid = existing.length == pairings.length * 2;
      var completeLegs = 2;
      for (var i = 0; i < pairings.length; i++) {
        final p = pairings[i];
        final better = first || order.indexOf(p.$1) < order.indexOf(p.$2) ? p.$1 : p.$2;
        final worse = better == p.$1 ? p.$2 : p.$1;
        final tie = '$prefix${(i + (playoff ? 3 : 1)).toString().padLeft(2, '0')}';
        final tieId = '${competition.id}-$season-$tie';
        final legs = existing.where((f) => f.tieId == tieId).toList();
        if (existing.isEmpty) {
          snapshot.pending.add(_PendingTie(stage, tieId, round, better, worse));
        }
        for (var leg = 1; leg <= 2; leg++) {
          final matches = legs.where((f) => f.leg == leg && f.id == '$tieId-$leg' &&
            f.round == round + leg - 1 && f.homeClubId == (leg == 1 ? worse : better) &&
            f.awayClubId == (leg == 1 ? better : worse)).toList();
          if (matches.length != 1 || !matches.every(_done)) {
            if (completeLegs >= leg) completeLegs = leg - 1;
            valid = false;
          }
        }
        final w = winner(legs, playoffAdvantage: playoff);
        if (w == null || (w != better && w != worse)) { valid = false; }
        else { winners.add(w); losers.add(w == better ? worse : better); }
      }
      if (existing.isNotEmpty) {
        stageStates.add(CompetitionStageState(id: stage, kind: CompetitionStageKind.knockout,
          participantClubIds: participants, index: index, roundIndex: completeLegs, completed: valid));
      }
      if (!valid) return null;
      eliminated[stage] = losers;
      return winners;
    }
    final b = phase(stages[0], 'B', 1, 11, pairs, first: true);
    if (b == null) return snapshot;
    through.addAll(games.where((f) => f.stageId == stages[0]));
    final c = phase(stages[1], 'C', 2, 13, regional(b));
    if (c == null) return snapshot;
    through.addAll(games.where((f) => f.stageId == stages[1]));
    final d = phase(stages[2], 'D', 3, 15, regional(c));
    if (d == null) return snapshot;
    through.addAll(games.where((f) => f.stageId == stages[2]));
    final e = phase(stages[3], 'E', 4, 17, seeded(campaign(d, through), [(1,8),(4,5),(2,7),(3,6)]));
    if (e == null) return snapshot;
    through.addAll(games.where((f) => f.stageId == stages[3]));
    // Both branches use the same pre-semifinal campaign for home advantage.
    snapshot.promoted.addAll(e);
    final f = phase(stages[4], 'F', 5, 19, [(e[0], e[1]), (e[2], e[3])]);
    final p = phase(stages[5], 'F', 6, 19, seeded(campaign(eliminated[stages[3]]!, through), [(1,4),(2,3)]), playoff: true);
    if (p != null) snapshot.promoted.addAll(p);
    if (f == null || p == null) return snapshot;
    through.addAll(games.where((m) => m.stageId == stages[4] || m.stageId == stages[5]));
    final g = phase(stages[6], 'G', 7, 21, [(f[0], f[1])]);
    if (g == null) return snapshot;
    through.addAll(games.where((m) => m.stageId == stages[6]));
    if (through.length != rules.totalMatches || games.length != through.length ||
        through.map((m) => m.id).toSet().length != through.length) {
      return snapshot;
    }
    snapshot.finalRanking.addAll([g.single, eliminated[stages[6]]!.single,
      ...campaign(eliminated[stages[4]]!, through), ...campaign(p, through),
      ...campaign(eliminated[stages[5]]!, through), ...campaign(eliminated[stages[2]]!, through),
      ...campaign(eliminated[stages[1]]!, through), ...campaign(eliminated[stages[0]]!, through),
      ...campaign(eliminated[groupsStage]!, through)]);
    return snapshot;
  }

  static List<MatchFixture> nextFixtures({required CompetitionSeries competition,
      required List<String> orderedClubIds, required List<Club> clubs,
      required List<MatchFixture> fixtures, required int season, required DateTime currentDate}) {
    final snapshot = _inspect(competition: competition, orderedClubIds: orderedClubIds,
      clubs: clubs, fixtures: fixtures, season: season);
    if (snapshot.pending.isEmpty) return [];
    final added = <MatchFixture>[];
    for (final tie in snapshot.pending) {
      // Exclude parallel stages from the anchor: semifinals and playoffs are simultaneous.
      var base = currentDate;
      for (final f in fixtures.where((f) => f.competitionId == competition.id && f.round < tie.round)) {
        if (f.date.isAfter(base)) base = f.date;
      }
      for (var leg = 1; leg <= 2; leg++) {
        var date = base.add(Duration(days: 7));
        while ([...fixtures, ...added].any((f) => f.date.year == date.year && f.date.month == date.month && f.date.day == date.day &&
            ([tie.better, tie.worse].contains(f.homeClubId) || [tie.better, tie.worse].contains(f.awayClubId)))) {
          date = date.add(const Duration(days: 1));
        }
        added.add(MatchFixture(id: '${tie.id}-$leg', competitionId: competition.id,
          stageId: tie.stage, tieId: tie.id, round: tie.round + leg - 1, leg: leg, date: date,
          homeClubId: leg == 1 ? tie.worse : tie.better, awayClubId: leg == 1 ? tie.better : tie.worse));
        base = date;
      }
    }
    return added;
  }

  static CompetitionSeasonState rebuild(CompetitionSeasonState state, CompetitionSeries competition,
      List<Club> clubs, List<MatchFixture> fixtures) {
    final games = fixtures.where((f) => f.competitionId == competition.id).toList();
    final season = games.isEmpty ? competition.referenceSeason : games.first.date.year;
    final snapshot = _inspect(competition: competition, orderedClubIds: state.participantClubIds,
      clubs: clubs, fixtures: games, season: season);
    final last = snapshot.stages.last;
    final ids = state.participantClubIds.toSet();
    final campaign = rank(clubs.where((c) => ids.contains(c.id)).toList(), games,
      seed: '${competition.id}|$season|campaign');
    final byId = {for (final r in campaign) r.clubId: r};
    return state.copyWith(stages: snapshot.stages, stageId: last.id, stageIndex: last.index,
      roundIndex: snapshot.stages.first.roundIndex, completed: snapshot.finalRanking.length == ids.length,
      standings: snapshot.finalRanking.isEmpty ? campaign : snapshot.finalRanking.map((id) => byId[id]!).toList());
  }

  static CompetitionSeasonRecord? outcome({required CompetitionSeries competition,
      required List<String> orderedClubIds, required List<Club> clubs,
      required List<MatchFixture> fixtures, required int season}) {
    final snapshot = _inspect(competition: competition, orderedClubIds: orderedClubIds,
      clubs: clubs, fixtures: fixtures, season: season);
    if (snapshot.finalRanking.length != orderedClubIds.length ||
        snapshot.finalRanking.toSet().length != orderedClubIds.length ||
        snapshot.promoted.length != competition.groupKnockoutRules!.promotionPlaces) {
      return null;
    }
    return CompetitionSeasonRecord(season: season, competitionId: competition.id,
      rankedClubIds: List.unmodifiable(snapshot.finalRanking),
      promotedClubIds: List.unmodifiable(snapshot.finalRanking.where(snapshot.promoted.contains)));
  }
}

class _PendingTie {
  const _PendingTie(this.stage, this.id, this.round, this.better, this.worse);
  final String stage, id, better, worse;
  final int round;
}

class _BracketSnapshot {
  _BracketSnapshot(this.stages);
  final List<CompetitionStageState> stages;
  final pending = <_PendingTie>[];
  final promoted = <String>{};
  final finalRanking = <String>[];
}
