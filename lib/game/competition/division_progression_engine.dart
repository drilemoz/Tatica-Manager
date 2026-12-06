import '../../data/competition_catalog.dart';
import '../../domain/match/match_models.dart';
import '../../domain/player/player.dart';
import '../../domain/season/career_state.dart';
import 'competition_state_engine.dart';
import 'cup_fixture_calendar.dart';
import 'promotion_group_engine.dart';
import 'group_knockout_progression_engine.dart';
import 'lower_division_transition_plan.dart';
import 'reserve_club_pool.dart';
import '../../domain/season/competition_season_record.dart';

/// Uses the saved season membership and standings, never the initial seed.
abstract final class DivisionProgressionEngine {
  static const playoffStage = 'promotion-playoff';

  /// Idempotently schedules the access ties after the regular phase ends.
  static CareerState schedulePlayoffs(CareerState state) {
    final added = <MatchFixture>[];
    final resetYellowFor = <String>{};
    for (final competition in state.competitionStates) {
      final definition = CompetitionCatalog.competitionByIdOrNull(competition.competitionId);
      if (definition != null && definition.id == 'br-series-d' && state.leagueSetup.isLoaded(definition.id)) {
        added.addAll(GroupKnockoutProgressionEngine.nextFixtures(competition: definition,
          orderedClubIds: competition.participantClubIds, clubs: state.clubs,
          fixtures: [...state.fixtures, ...added], season: state.season, currentDate: state.currentDate));
        continue;
      }
      final rules = definition?.divisionRules;
      final groupRules = rules?.promotionGroups;
      if (groupRules != null) {
        final table = CompetitionStateEngine.rebuild(state: competition, clubs: state.clubs, fixtures: state.fixtures).standings;
        final next = PromotionGroupEngine.nextFixtures(rules: groupRules,
          season: state.season, competitionId: competition.competitionId, currentDate: state.currentDate,
          clubs: state.clubs, table: table, fixtures: state.fixturesForCompetition(competition.competitionId));
        added.addAll(next);
        if (competition.competitionId == 'br-series-c' &&
            next.any((f) => f.stageId == PromotionGroupEngine.groupStage) &&
            !state.fixturesForCompetition(competition.competitionId).any((f) => f.stageId == PromotionGroupEngine.groupStage)) {
          resetYellowFor.add(competition.competitionId);
        }
      }
      if (rules == null || rules.promotionPlayoffs.isEmpty) {
        continue;
      }
      final fixtures = state.fixturesForCompetition(competition.competitionId);
      final existing = fixtures.where((fixture) => fixture.stageId == playoffStage).toList();
      final existingIds = existing.map((fixture) => fixture.id).toSet();
      final expectedLegs = rules.promotionPlayoffs.fold<int>(0, (sum, pair) => sum + pair.legs);
      if (existingIds.length == expectedLegs) {
        continue;
      }
      final regular = fixtures.where((fixture) => fixture.stageId == 'main').toList();
      if (regular.isEmpty || regular.any((fixture) => !fixture.played || fixture.score == null)) {
        continue;
      }
      final table = CompetitionStateEngine.rebuild(
        state: competition, clubs: state.clubs, fixtures: state.fixtures,
      ).standings;
      if (table.length < 2 || rules.promotionPlayoffs.any((pair) => pair.legs != 2 || pair.lowerRank > table.length || pair.higherRank < 1)) {
        continue;
      }
      var last = regular.map((fixture) => fixture.date).reduce((a, b) => a.isAfter(b) ? a : b);
      if (existing.isNotEmpty) {
        // Restore a missing fixture against the original schedule, without
        // moving played matches or creating a second tie.
        last = existing.first.date.subtract(Duration(days: existing.first.leg * 6));
      } else if (state.currentDate.isAfter(last)) {
        last = state.currentDate;
      }
      final round = regular.map((fixture) => fixture.round).reduce((a, b) => a > b ? a : b);
      for (final pair in rules.promotionPlayoffs) {
        final higher = table[pair.higherRank - 1].clubId;
        final lower = table[pair.lowerRank - 1].clubId;
        final tie = '${competition.competitionId}-${state.season}-access-${pair.higherRank}-${pair.lowerRank}';
        for (var leg = 1; leg <= pair.legs; leg++) {
          if (existingIds.contains('$tie-$leg')) {
            continue;
          }
          final date = DateTime(last.year, last.month, last.day + leg * 6);
          // A missing historical result cannot be reconstructed safely.
          // Recover only future legs, leaving old results untouched.
          if (existing.isNotEmpty && date.isBefore(DateTime(
              state.currentDate.year, state.currentDate.month, state.currentDate.day))) {
            continue;
          }
          added.add(MatchFixture(
            id: '$tie-$leg', round: round + leg,
            homeClubId: leg == 1 ? lower : higher,
            awayClubId: leg == 1 ? higher : lower,
            date: date,
            competitionId: competition.competitionId, stageId: playoffStage,
            tieId: tie, leg: leg,
          ));
        }
      }
    }
    if (added.isEmpty) {
      return state;
    }
    // Preserve existing cup and league dates when a later division phase enters.
    final scheduled = state.leagueSetup.isLoaded('br-national-cup')
        ? CupFixtureCalendar.insert(state.fixtures, added,
            earliest: state.currentDate, deadline: DateTime(state.season,12,31))
        : added;
    final fixtures = [...state.fixtures, ...scheduled]..sort((a, b) {
      final byDate = a.date.compareTo(b.date);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });
    // Art. 40: reset only the accumulated yellows, never pending suspensions.
    final competitions = state.competitionStates.map((c) {
      if (!resetYellowFor.contains(c.competitionId)) return c;
      return c.copyWith(playerDiscipline: <String, PlayerDiscipline>{
        for (final e in c.playerDiscipline.entries) e.key: e.value.copyWith(yellowCards: 0),
      });
    }).toList();
    final primaryReset = resetYellowFor.contains(state.primaryCompetitionId);
    final primaryIds = primaryReset ? state.clubIdsForCompetition(state.primaryCompetitionId) : <String>{};
    final clubs = primaryReset ? state.clubs.map((c) => !primaryIds.contains(c.id) ? c : c.copyWith(
      squad: c.squad.map((p) => p.copyWith(discipline: p.discipline.copyWith(yellowCards: 0))).toList(),
    )).toList() : state.clubs;
    return state.copyWith(fixtures: fixtures, clubs: clubs, competitionStates: CompetitionStateEngine.rebuildAll(
      states: competitions, clubs: clubs, fixtures: fixtures,
    ));
  }

  static String? playoffWinner(List<MatchFixture> fixtures, String higher, String lower) {
    if (fixtures.length != 2 || fixtures.any((f) => !f.played || f.score == null)) {
      return null;
    }
    final firstLeg = fixtures.where((fixture) => fixture.leg == 1).toList();
    final secondLeg = fixtures.where((fixture) => fixture.leg == 2).toList();
    if (firstLeg.length != 1 || secondLeg.length != 1 ||
        firstLeg.single.homeClubId != lower || secondLeg.single.homeClubId != higher) {
      return null;
    }
    var higherGoals = 0;
    var lowerGoals = 0;
    for (final fixture in fixtures) {
      if (fixture.homeClubId == higher && fixture.awayClubId == lower) {
        higherGoals += fixture.score!.home;
        lowerGoals += fixture.score!.away;
      } else if (fixture.homeClubId == lower && fixture.awayClubId == higher) {
        higherGoals += fixture.score!.away;
        lowerGoals += fixture.score!.home;
      } else {
        return null;
      }
    }
    return higherGoals >= lowerGoals ? higher : lower;
  }

  /// Exchanges membership between loaded adjacent divisions, including C/D expansion. Unloaded
  /// lower divisions never cause clubs to disappear from the career.
  static Map<String, Set<String>> nextMembership(CareerState state) {
    final result = {for (final competition in state.competitionStates)
      if (CompetitionCatalog.competitionByIdOrNull(competition.competitionId)?.scope == CompetitionScope.nationalLeague)
        competition.competitionId: competition.participantClubIds.toSet()};
    for (final lower in state.competitionStates) {
      final rules = CompetitionCatalog.competitionByIdOrNull(lower.competitionId)?.divisionRules;
      final upperId = rules?.promoteTo;
      if (rules == null || upperId == null) {
        continue;
      }
      final upper = state.competitionStateOrNull(upperId);
      if (upper == null || !state.leagueSetup.isLoaded(upperId) || !state.leagueSetup.isLoaded(lower.competitionId)) {
        continue;
      }
      final upperRules = CompetitionCatalog.competitionByIdOrNull(upperId)?.divisionRules;
      if (upperRules == null || upperRules.relegateTo != lower.competitionId) {
        continue;
      }
      final lowerTable = CompetitionStateEngine.rebuild(state: lower, clubs: state.clubs, fixtures: state.fixtures);
      final upperTable = CompetitionStateEngine.rebuild(state: upper, clubs: state.clubs, fixtures: state.fixtures);
      if (!lowerTable.completed || !upperTable.completed) {
        throw StateError('As divisões precisam concluir todas as fases.');
      }
      final lowerDefinition = CompetitionCatalog.seriesById(lower.competitionId);
      if (lowerDefinition.groupKnockoutRules != null) {
        final upperDefinition = CompetitionCatalog.seriesById(upperId);
        final outcome = GroupKnockoutProgressionEngine.outcome(competition: lowerDefinition,
          orderedClubIds: lower.participantClubIds, clubs: state.clubs,
          fixtures: state.fixturesForCompetition(lower.competitionId), season: state.season);
        if (outcome == null) throw StateError('Resultado da Série D incompleto.');
        final groupRules = upperRules.promotionGroups!;
        final groupState = upperTable.stages.singleWhere((s) => s.id == PromotionGroupEngine.groupStage);
        final upperFixtures = state.fixturesForCompetition(upperId);
        final ranking = PromotionGroupEngine.finalRanking(groupRules, groupState, upperTable.standings,
          upperFixtures.where((f) => f.stageId == PromotionGroupEngine.finalStage).toList(), fixtures: upperFixtures);
        final upperOutcome = CompetitionSeasonRecord(season: state.season, competitionId: upperId,
          rankedClubIds: ranking, promotedClubIds: PromotionGroupEngine.promoted(groupRules, groupState).toList());
        final activeIds = result.values.expand((ids) => ids).toSet();
        final required = upperDefinition.exchangeValue(upperDefinition.plannedLowerDivisionAccess, state.season)! -
            upperDefinition.exchangeValue(upperDefinition.plannedRelegationCounts, state.season)!;
        final reserves = ReserveClubPool.candidateIds.where((id) => !activeIds.contains(id)).toList()..sort();
        final selected = reserves.take(required).toList();
        final plan = LowerDivisionTransitionPlan.plan(upperDefinition: upperDefinition,
          lowerDefinition: lowerDefinition, upperOutcome: upperOutcome, lowerOutcome: outcome,
          upperMembers: upper.participantClubIds.toSet(), lowerMembers: lower.participantClubIds.toSet(),
          registeredReserveIds: ReserveClubPool.candidateIds, qualifiedReserveIds: selected);
        // Preserve the A/B and B/C exchanges already applied to result.
        result[upperId]!..removeAll(upper.participantClubIds.toSet().difference(plan.upper))
          ..addAll(plan.upper.difference(upper.participantClubIds.toSet()));
        result[lower.competitionId] = plan.lower;
        continue;
      }
      final promoted = lowerTable.standings.take(rules.directPromotionPlaces).map((r) => r.clubId).toSet();
      for (final pair in rules.promotionPlayoffs) {
        final higher = lowerTable.standings[pair.higherRank - 1].clubId;
        final other = lowerTable.standings[pair.lowerRank - 1].clubId;
        final legs = state.fixturesForCompetition(lower.competitionId).where((f) => f.stageId == playoffStage &&
            {f.homeClubId, f.awayClubId}.containsAll([higher, other])).toList();
        final winner = playoffWinner(legs, higher, other);
        if (winner == null) {
          throw StateError('Playoff de acesso incompleto.');
        }
        promoted.add(winner);
      }
      final groups = rules.promotionGroups;
      if (groups != null) {
        final stage = lowerTable.stages.singleWhere((s) => s.id == PromotionGroupEngine.groupStage);
        promoted.addAll(PromotionGroupEngine.promoted(groups, stage));
      }
      final relegated = upperTable.standings.reversed.take(upperRules.relegationPlaces).map((r) => r.clubId).toSet();
      if (promoted.length != relegated.length || promoted.isEmpty) {
        throw StateError('Vagas de acesso e descenso incompatíveis.');
      }
      result[upperId]!..removeAll(relegated)..addAll(promoted);
      result[lower.competitionId]!..removeAll(promoted)..addAll(relegated);
    }
    return result;
  }
}
