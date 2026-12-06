import '../../data/competition_catalog.dart';
import '../../domain/season/league_loading.dart';

enum CareerPerformanceEstimate { fast, normal, heavy }

abstract final class CareerLeaguePlanner {
  static CareerLeagueSetup forPreset({
    required String userClubId,
    CareerWorldPreset preset = CareerWorldPreset.balanced,
  }) {
    final userSeries = CompetitionCatalog.primarySeriesForClub(userClubId);
    final allSeries = CompetitionCatalog.allCompetitions;
    final levels = <String, LeagueLoadLevel>{
      for (final series in allSeries) series.id: LeagueLoadLevel.unloaded,
    };

    switch (preset) {
      case CareerWorldPreset.fast:
        break;
      case CareerWorldPreset.balanced:
        final others = allSeries
            .where((series) => series.careerEnabled && series.id != userSeries.id && series.id != 'br-series-d')
            .toList(growable: false);
        if (others.isNotEmpty) {
          levels[others.first.id] = LeagueLoadLevel.full;
        }
        for (final series in others.skip(1).take(2)) {
          levels[series.id] = LeagueLoadLevel.background;
        }
        break;
      case CareerWorldPreset.broad:
        for (final series in allSeries) {
          if (series.careerEnabled) {
            levels[series.id] = LeagueLoadLevel.full;
          }
        }
        break;
      case CareerWorldPreset.custom:
        break;
    }

    if (!userSeries.careerEnabled) {
      throw UnsupportedError(userSeries.activationPendingReason!);
    }
    levels[userSeries.id] = LeagueLoadLevel.full;
    return normalize(
      setup: CareerLeagueSetup(preset: preset, competitions: levels),
      userClubId: userClubId,
    );
  }

  static CareerLeagueSetup normalize({
    required CareerLeagueSetup setup,
    required String userClubId,
  }) {
    final userSeries = CompetitionCatalog.primarySeriesForClub(userClubId);
    if (!userSeries.careerEnabled) {
      throw UnsupportedError(userSeries.activationPendingReason!);
    }
    final known = CompetitionCatalog.allCompetitions;
    final levels = <String, LeagueLoadLevel>{
      for (final competition in known)
        competition.id: competition.careerEnabled
            ? setup.levelFor(competition.id) : LeagueLoadLevel.unloaded,
    };
    levels[userSeries.id] = LeagueLoadLevel.full;
    var changed = true;
    while (changed) {
      changed = false;
      for (final competition in known) {
        if (levels[competition.id] == LeagueLoadLevel.unloaded) continue;
        for (final other in known) {
          if (other.careerEnabled && other.id != 'br-series-d' && linkedDivision(competition, other) &&
              levels[other.id] == LeagueLoadLevel.unloaded) {
            levels[other.id] = LeagueLoadLevel.background;
            changed = true;
          }
        }
      }
    }
    return CareerLeagueSetup(preset: setup.preset, competitions: levels);
  }

  /// Test path requires the complete national universe; presets stay unchanged.
  static bool supportsNationalCupTest(CareerLeagueSetup setup) =>
      setup.preset == CareerWorldPreset.broad &&
      const ['br-series-a', 'br-series-b', 'br-series-c', 'br-series-d']
          .every(setup.isLoaded) && activeClubIds(setup).length >= 126;

  static bool linkedDivision(CompetitionSeries a, CompetitionSeries b) =>
      a.divisionRules?.promoteTo == b.id ||
      a.divisionRules?.relegateTo == b.id ||
      b.divisionRules?.promoteTo == a.id ||
      b.divisionRules?.relegateTo == a.id;

  static CareerLeagueSetup asCustom({
    required CareerLeagueSetup setup,
    required String userClubId,
  }) =>
      normalize(
        setup: setup.copyWith(preset: CareerWorldPreset.custom),
        userClubId: userClubId,
      );

  static Set<String> activeClubIds(CareerLeagueSetup setup) {
    final loadedIds = setup.loadedCompetitionIds.toSet();
    return {
      for (final series in CompetitionCatalog.allCompetitions)
        if (series.careerEnabled && loadedIds.contains(series.id)) ...series.clubIds,
    };
  }

  static CareerPerformanceEstimate performanceEstimate(
    CareerLeagueSetup setup,
  ) {
    var weight = 0;
    for (final entry in setup.competitions.entries) {
      weight += (entry.key == 'br-series-d' ? 5 : 1) * (switch (entry.value) {
        LeagueLoadLevel.full => 3,
        LeagueLoadLevel.background => 1,
        LeagueLoadLevel.unloaded => 0,
      });
    }
    if (weight <= 5) return CareerPerformanceEstimate.fast;
    if (weight <= 12) return CareerPerformanceEstimate.normal;
    return CareerPerformanceEstimate.heavy;
  }
}
