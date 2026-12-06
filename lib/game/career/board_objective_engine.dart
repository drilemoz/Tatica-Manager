import '../../data/competition_catalog.dart';
import '../../domain/career/board_objective.dart';
import '../../domain/season/career_event.dart';
import '../../domain/season/career_state.dart';
import '../competition/promotion_group_engine.dart';
import '../competition/national_cup_progress.dart';
import '../competition/group_knockout_progression_engine.dart';

/// Calcula metas e confiança somente com reputação, tabela e caixa já salvos.
abstract final class BoardObjectiveEngine {
  static BoardObjective create(CareerState state) {
    final participants = state.clubsForPrimaryCompetition().toList()
      ..sort((a, b) => b.reputation.compareTo(a.reputation));
    final rank = participants.indexWhere((club) => club.id == state.userClubId);
    final rawTarget = rank < 0 ? 10 : rank + 1;
    var target = rawTarget.clamp(1, participants.length.clamp(1, 99)).toInt();
    String? label;
    final definition = CompetitionCatalog.competitionByIdOrNull(state.primaryCompetitionId);
    final rules = definition?.divisionRules;
    final knockout = definition?.groupKnockoutRules;
    final descent = definition != null && definition.id == 'br-series-c' && state.leagueSetup.isLoaded('br-series-d')
        ? definition.exchangeValue(definition.plannedRelegationCounts, state.season) ?? 2 : rules?.relegationPlaces ?? 0;
    if (knockout != null) {
      if (target <= knockout.promotionPlaces) {
        target = knockout.promotionPlaces;
        label = 'Conquistar o acesso';
      } else if (target <= 16) {
        target = 16;
        label = 'Chegar às oitavas de final';
      } else if (target <= knockout.groupCount * knockout.qualifiersPerGroup) {
        target = knockout.groupCount * knockout.qualifiersPerGroup;
        label = 'Avançar da fase de grupos';
      } else {
        target = participants.length;
        label = 'Disputar a fase de grupos';
      }
    }
    if (rules != null && rules.directPromotionPlaces > 0 &&
        state.leagueSetup.isLoaded(rules.promoteTo ?? '')) {
      final playoffLimit = rules.promotionPlayoffs.fold<int>(
        rules.directPromotionPlaces,
        (limit, pair) => pair.lowerRank > limit ? pair.lowerRank : limit,
      );
      if (target <= rules.directPromotionPlaces) {
        target = rules.directPromotionPlaces;
        label = 'Conquistar o acesso direto';
      } else if (target <= playoffLimit) {
        target = playoffLimit;
        label = 'Classificar para os playoffs de acesso';
      } else if (target > participants.length - rules.relegationPlaces &&
          participants.length > rules.relegationPlaces) {
        target = participants.length - rules.relegationPlaces;
        label = 'Terminar entre os $target primeiros';
      }
    }
    if (rules != null && rules.promotionGroups != null) {
      if (target <= 4) {
        target = 4;
        label = 'Conquistar o acesso';
      } else if (target <= 8) {
        target = 8;
        label = 'Classificar para os quadrangulares';
      } else if (target > participants.length - descent) {
        target = participants.length - descent;
        label = 'Evitar a zona de descenso';
      }
    }
    return BoardObjective(
      season: state.season,
      clubId: state.userClubId,
      targetPosition: target,
      competitionTargetLabel: label,
    );
  }

  static BoardObjective evaluate(CareerState state) {
    final current = state.boardObjective;
    final mustReset = current.clubId != state.userClubId ||
        current.season != state.season ||
        (current.lastEvaluatedAt == null &&
            current.targetPosition == 10 &&
            current.currentConfidence == 70);
    final baseline = mustReset ? create(state) : current;
    final standings = state.standings;
    final position = standings.indexWhere((row) => row.clubId == state.userClubId);
    if (position < 0 || standings[position].played == 0) {
      return baseline.copyWith(lastEvaluatedAt: state.currentDate);
    }
    var effectivePosition = position + 1;
    final competition = state.competitionStateFor(state.primaryCompetitionId);
    final definition = CompetitionCatalog.competitionByIdOrNull(state.primaryCompetitionId);
    final rules = definition?.divisionRules?.promotionGroups;
    final knockout = definition?.groupKnockoutRules;
    if (knockout != null && !competition.completed) {
      final groups = competition.stages.where((s) =>
          s.id == GroupKnockoutProgressionEngine.groupsStage).firstOrNull;
      final rows = groups?.standingsByGroup.values.where((r) =>
          r.any((row) => row.clubId == state.userClubId)).firstOrNull;
      if (groups != null && rows != null) {
        final groupRank = rows.indexWhere((r) => r.clubId == state.userClubId) + 1;
        final bandEnd = groupRank * knockout.groupCount;
        effectivePosition = effectivePosition.clamp(bandEnd - knockout.groupCount + 1, bandEnd).toInt();
        // When qualifiers have moved on, use their accumulated campaign
        // inside the confirmed range. Eliminated clubs cannot appear as promoted.
        if (groups.completed && groupRank <= knockout.qualifiersPerGroup) {
          effectivePosition = effectivePosition.clamp(1, knockout.groupCount * knockout.qualifiersPerGroup).toInt();
          const limits = {'round-64': 64, 'round-32': 32, 'round-16': 16,
            'quarterfinal': 8, 'semifinal': 4, 'access-playoff': 8, 'final': 2};
          final entered = competition.stages.where((s) => limits.containsKey(s.id) &&
              s.participantClubIds.contains(state.userClubId)).toList();
          if (entered.isNotEmpty) {
            final latest = entered.last;
            final upper = limits[latest.id]!;
            final advanced = competition.stages.any((s) => s.index > latest.index &&
                s.id != 'access-playoff' && s.id != 'semifinal');
            final lower = latest.completed && advanced && latest.id != 'semifinal' &&
                latest.id != 'access-playoff' ? upper ~/ 2 + 1 : 1;
            effectivePosition = (position + 1).clamp(lower, upper).toInt();
          }
        }
      }
    }
    if (rules != null) {
      final groups = competition.stages.where((s) => s.id == PromotionGroupEngine.groupStage).firstOrNull;
      if (groups != null) {
        final rows = groups.standingsByGroup.values.where((rows) => rows.any((r) => r.clubId == state.userClubId)).firstOrNull;
        if (rows != null && rows.any((r) => r.played > 0)) {
          effectivePosition = (rows.indexWhere((r) => r.clubId == state.userClubId) + 1) * rules.seedRanks.length;
        }
        if (competition.completed) {
          final finals = state.fixturesForCompetition(state.primaryCompetitionId).where((f) => f.stageId == PromotionGroupEngine.finalStage).toList();
          final ranking = PromotionGroupEngine.finalRanking(rules, groups, standings, finals, fixtures: state.fixturesForCompetition(state.primaryCompetitionId));
          final rank = ranking.indexOf(state.userClubId);
          if (rank >= 0) effectivePosition = rank + 1;
        }
      }
    }
    final positionDelta = baseline.targetPosition - effectivePosition;
    var confidence = 70 + positionDelta * (knockout == null ? 6 : 2);
    confidence += NationalCupProgress.confidenceAdjustment(state, state.userClubId);
    if (state.userClub.money < 0) confidence -= 12;
    if (state.userClub.transferBudget < 0) confidence -= 6;
    return baseline.copyWith(
      currentConfidence: confidence.clamp(5, 95).toInt(),
      lastEvaluatedAt: state.currentDate,
    );
  }

  static CareerEvent? weeklyUpdateEvent(CareerState state) {
    if (state.currentDate.weekday != DateTime.monday) return null;
    final id = 'board-update-${state.season}-${state.currentDate.year}-${state.currentDate.month}-${state.currentDate.day}';
    if (state.news.any((event) => event.id == id)) return null;
    final objective = state.boardObjective;
    final status = switch (objective.status) {
      BoardObjectiveStatus.onTrack => 'A diretoria aprova o momento da equipe.',
      BoardObjectiveStatus.attention => 'A diretoria pede atenção ao desempenho.',
      BoardObjectiveStatus.risk => 'A diretoria considera o momento preocupante.',
    };
    return CareerEvent(
      id: id,
      date: state.currentDate,
      type: CareerEventType.info,
      title: 'Avaliação da diretoria',
      message:
          '$status Meta: ${objective.targetLabel}. Confiança atual: ${objective.currentConfidence}%.',
      clubId: state.userClubId,
    );
  }
}
