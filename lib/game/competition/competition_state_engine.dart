import 'opening_group_engine.dart';
import 'national_cup_engine.dart';
import '../../data/competition_catalog.dart';
import '../../domain/club/club.dart';
import '../../domain/league/standing.dart';
import '../../domain/match/match_models.dart';
import '../../domain/season/competition_state.dart';
import '../league/league_engine.dart';
import 'promotion_group_engine.dart';
import 'group_knockout_progression_engine.dart';

/// Mantém progresso/classificação independentes por competição.
abstract final class CompetitionStateEngine {
  static CompetitionSeasonState rebuild({
    required CompetitionSeasonState state,
    required List<Club> clubs,
    required List<MatchFixture> fixtures,
  }) {
    if (state.competitionId == NationalCupEngine.rules.competitionId) {
      return NationalCupEngine.rebuild(state, fixtures);
    }
    final competitionFixtures = fixtures
        .where((fixture) => fixture.competitionId == state.competitionId)
        .toList(growable: false);
    final participants = state.participantClubIds.isNotEmpty
        ? state.participantClubIds.toSet()
        : <String>{
            for (final fixture in competitionFixtures) ...[
              fixture.homeClubId,
              fixture.awayClubId,
            ],
          };
    final competitionClubs = clubs
        .where((club) => participants.contains(club.id))
        .toList(growable: false);
    final definition = CompetitionCatalog.competitionByIdOrNull(
      state.competitionId,
    );
    if (definition != null && definition.id == 'br-series-d' &&
        state.participantClubIds.isNotEmpty) {
      return GroupKnockoutProgressionEngine.rebuild(state, definition, clubs, competitionFixtures);
    }
    final hasLeagueTable = definition?.format.hasLeagueTable ??
        state.standings.isNotEmpty;

    final regular = competitionFixtures.where((fixture) => fixture.stageId == 'main').toList();
    final playoff = competitionFixtures.where((fixture) => fixture.stageId == 'promotion-playoff').toList();
    var completedRound = 0;
    final rounds = <int, List<MatchFixture>>{};
    for (final fixture in regular) {
      rounds.putIfAbsent(fixture.round, () => []).add(fixture);
    }
    final orderedRounds = rounds.keys.where((round) => round > 0).toList()..sort();
    for (final round in orderedRounds) {
      final roundFixtures = rounds[round]!;
      if (round != completedRound + 1 ||
          roundFixtures.any((fixture) => !fixture.played || fixture.score == null)) {
        break;
      }
      completedRound = round;
    }

    final grouped = OpeningGroupEngine.isGrouped(regular);
    final openingTables = grouped ? OpeningGroupEngine.tables(competitionClubs, regular) : null;
    final mainCompleted = grouped ? OpeningGroupEngine.complete(competitionClubs, regular) : regular.isNotEmpty &&
        regular.every((fixture) => fixture.played && fixture.score != null);
    final requiresPlayoff = definition?.divisionRules?.promotionPlayoffs.isNotEmpty ?? false;
    final expectedLegs = definition?.divisionRules?.promotionPlayoffs
        .fold<int>(0, (sum, pair) => sum + pair.legs) ?? 0;
    final playoffCompleted = playoff.length == expectedLegs &&
        playoff.every((fixture) => fixture.played && fixture.score != null);
    var completed = hasLeagueTable
        ? mainCompleted && (!requiresPlayoff || playoffCompleted)
        : competitionFixtures.isNotEmpty && competitionFixtures.every((fixture) => fixture.played);
    final List<Standing> standings = hasLeagueTable
        ? (openingTables == null ? LeagueEngine.rebuildStandings(competitionClubs, competitionFixtures) : OpeningGroupEngine.qualificationOrder(openingTables))
        : const <Standing>[];

    final participantClubIds = participants.toList(growable: false);
    var stages = state.stages;
    if (hasLeagueTable) {
      final mainStage = CompetitionStageState(
        id: 'main',
        kind: grouped ? CompetitionStageKind.group : CompetitionStageKind.league,
        participantClubIds: participantClubIds,
        roundIndex: completedRound,
        standingsByGroup: openingTables ?? {'main': standings},
        completed: mainCompleted,
      );
      stages = [
        for (final stage in state.stages)
          if (stage.id != 'main' && stage.id != 'promotion-playoff') stage,
        mainStage,
        if (playoff.isNotEmpty)
          CompetitionStageState(
            id: 'promotion-playoff',
            kind: CompetitionStageKind.knockout,
            index: 1,
            participantClubIds: {for (final fixture in playoff) ...[fixture.homeClubId, fixture.awayClubId]}.toList(),
            roundIndex: _completedPlayoffLegs(playoff, expectedLegs ~/ 2),
            completed: playoffCompleted,
          ),
      ];
    }

    final groupRules = definition?.divisionRules?.promotionGroups;
    if (groupRules != null) {
      completed = false;
      final groupFixtures = competitionFixtures.where((f) => f.stageId == PromotionGroupEngine.groupStage).toList();
      final finals = competitionFixtures.where((f) => f.stageId == PromotionGroupEngine.finalStage).toList();
      stages = stages.where((s) => s.id != PromotionGroupEngine.groupStage && s.id != PromotionGroupEngine.finalStage).toList();
      if (mainCompleted && standings.every((r) => r.played == (grouped ? OpeningGroupEngine.rounds : standings.length - 1)) && groupFixtures.isNotEmpty && groupRules.seedRanks.expand((r) => r).every((rank) => rank > 0 && rank <= standings.length)) {
        final groups = PromotionGroupEngine.groupState(groupRules, standings, competitionClubs, competitionFixtures);
        stages = [...stages, groups];
        if (finals.isNotEmpty) {
          final winner = PromotionGroupEngine.champion(finals);
          completed = groups.completed && winner != null &&
              finals.every((f) => PromotionGroupEngine.finalists(groups, standings, fixtures: competitionFixtures).contains(f.homeClubId) && PromotionGroupEngine.finalists(groups, standings, fixtures: competitionFixtures).contains(f.awayClubId));
          stages = [...stages, CompetitionStageState(id: PromotionGroupEngine.finalStage,
            kind: CompetitionStageKind.knockout, index: 2,
            participantClubIds: {for (final f in finals) ...[f.homeClubId, f.awayClubId]}.toList(),
            roundIndex: _completedPlayoffLegs(finals, 1), completed: completed)];
        }
      }
    }

    return state.copyWith(
      participantClubIds: participantClubIds,
      roundIndex: completedRound,
      standings: standings,
      stages: stages,
      stageId: groupRules != null ? stages.last.id : (playoff.isEmpty ? state.stageId : 'promotion-playoff'),
      stageIndex: groupRules != null ? stages.last.index : (playoff.isEmpty ? state.stageIndex : 1),
      completed: completed,
    );
  }

  static int _completedPlayoffLegs(List<MatchFixture> fixtures, int expectedMatches) {
    var completed = 0;
    for (final leg in [1, 2]) {
      final matches = fixtures.where((fixture) => fixture.leg == leg);
      if (matches.length != expectedMatches || matches.isEmpty || matches.any((fixture) => !fixture.played || fixture.score == null)) {
        break;
      }
      completed = leg;
    }
    return completed;
  }

  static List<CompetitionSeasonState> rebuildAll({
    required List<CompetitionSeasonState> states,
    required List<Club> clubs,
    required List<MatchFixture> fixtures,
  }) =>
      states
          .map(
            (state) => rebuild(
              state: state,
              clubs: clubs,
              fixtures: fixtures,
            ),
          )
          .toList(growable: false);
}
