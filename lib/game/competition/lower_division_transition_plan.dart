import '../../data/competition_catalog.dart';
import '../../domain/season/competition_season_record.dart';

/// Plans the unequal C/D exchange without mutating a save. The caller must
/// provide real, already registered reserve IDs (future state qualifications).
/// No clubs, players or finances are created here.
abstract final class LowerDivisionTransitionPlan {
  static ({Set<String> upper, Set<String> lower}) plan({
    required CompetitionSeries upperDefinition,
    required CompetitionSeries lowerDefinition,
    required CompetitionSeasonRecord upperOutcome,
    required CompetitionSeasonRecord lowerOutcome,
    required Set<String> upperMembers,
    required Set<String> lowerMembers,
    required Set<String> registeredReserveIds,
    required List<String> qualifiedReserveIds,
  }) {
    final year = upperOutcome.season;
    final access = upperDefinition.exchangeValue(upperDefinition.plannedLowerDivisionAccess, year);
    final descent = upperDefinition.exchangeValue(upperDefinition.plannedRelegationCounts, year);
    if (access == null || descent == null || access < descent ||
        upperDefinition.divisionRules?.relegateTo != lowerDefinition.id ||
        lowerDefinition.divisionRules?.promoteTo != upperDefinition.id ||
        upperOutcome.competitionId != upperDefinition.id || lowerOutcome.competitionId != lowerDefinition.id ||
        lowerOutcome.season != year || upperMembers.length != upperDefinition.plannedParticipantCount(year) ||
        lowerMembers.length != lowerDefinition.clubIds.length || upperMembers.intersection(lowerMembers).isNotEmpty ||
        upperOutcome.rankedClubIds.length != upperMembers.length || !upperMembers.containsAll(upperOutcome.rankedClubIds) ||
        upperOutcome.rankedClubIds.toSet().length != upperMembers.length ||
        lowerOutcome.rankedClubIds.length != lowerMembers.length || !lowerMembers.containsAll(lowerOutcome.rankedClubIds) ||
        lowerOutcome.rankedClubIds.toSet().length != lowerMembers.length ||
        lowerOutcome.promotedClubIds.length != access || lowerOutcome.promotedClubIds.toSet().length != access ||
        !lowerMembers.containsAll(lowerOutcome.promotedClubIds)) {
      throw StateError('Resultados ou regulamento de acesso/descenso incompatíveis.');
    }
    final relegated = upperOutcome.rankedClubIds.reversed.take(descent).toSet();
    final promoted = lowerOutcome.promotedClubIds.toSet();
    final reserves = qualifiedReserveIds.toSet();
    if (qualifiedReserveIds.length != access - descent || reserves.length != access - descent ||
        !registeredReserveIds.containsAll(reserves) || reserves.intersection({...upperMembers, ...lowerMembers}).isNotEmpty) {
      throw StateError('Reposição estadual insuficiente ou duplicada.');
    }
    final upper = {...upperMembers}..removeAll(relegated)..addAll(promoted);
    final lower = {...lowerMembers}..removeAll(promoted)..addAll(relegated)..addAll(reserves);
    if (upper.length != upperDefinition.plannedParticipantCount(year + 1) ||
        lower.length != lowerMembers.length || upper.intersection(lower).isNotEmpty) {
      throw StateError('Composição resultante incompatível.');
    }
    return (upper: upper, lower: lower);
  }
}
