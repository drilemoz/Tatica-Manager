import 'dart:math';

import '../../data/competition_catalog.dart';

import '../../domain/club/club.dart';
import '../../domain/finance/sponsorship.dart';

class SponsorshipRoundRevenue {
  const SponsorshipRoundRevenue({
    required this.contract,
    required this.baseValue,
    required this.bonusValue,
  });

  final SponsorshipContract contract;
  final int baseValue;
  final int bonusValue;

  int get total => baseValue + bonusValue;
}

abstract final class SponsorshipEngine {
  static List<SponsorshipContract> contractsFor(
    Club club, {
    required int season,
  }) {
    // A categoria comercial é exclusiva: saves legados com duplicatas
    // não podem receber duas cotas pela mesma exposição.
    final active = <SponsorshipType, SponsorshipContract>{};
    for (final contract in club.sponsorships) {
      if (!contract.isActiveIn(season) || contract.annualValue < 0) {
        continue;
      }
      final previous = active[contract.type];
      if (previous == null || contract.startSeason > previous.startSeason) {
        active[contract.type] = contract;
      }
    }
    return active.values.toList(growable: false);
  }

  static List<SponsorshipContract> defaultContracts(
    Club club, {
    required int season,
    String competitionId = 'br-series-a',
  }) {
    final reputation = club.reputation.clamp(1, 100).toInt();
    final economy = CompetitionCatalog.economyFor(competitionId);
    final mainValue = 3800000 + reputation * 68000;
    final kitValue = 1450000 + reputation * 26000;
    final stadiumValue = 800000 + reputation * 15500;
    return [
      SponsorshipContract(
        id: '${club.id}-$season-master',
        sponsorName: 'Parceiro Master',
        type: SponsorshipType.main,
        annualValue: economy.sponsorValue(mainValue),
        startSeason: season,
        endSeason: season + 1,
        performanceBonus: economy.sponsorValue(700000 + reputation * 4500),
      ),
      SponsorshipContract(
        id: '${club.id}-$season-kit',
        sponsorName: 'Fornecedor Esportivo',
        type: SponsorshipType.kit,
        annualValue: economy.sponsorValue(kitValue),
        startSeason: season,
        endSeason: season + 2,
        performanceBonus: economy.sponsorValue(280000 + reputation * 1800),
      ),
      SponsorshipContract(
        id: '${club.id}-$season-stadium',
        sponsorName: 'Parceiro do Estádio',
        type: SponsorshipType.stadium,
        annualValue: economy.sponsorValue(stadiumValue),
        startSeason: season,
        endSeason: season + 1,
      ),
    ];
  }

  /// Parcela inteira sem acumular erros de arredondamento na temporada.
  static int roundShare(int annualValue, int round, int roundsPerSeason) {
    if (annualValue <= 0 || roundsPerSeason <= 0 ||
        round < 1 || round > roundsPerSeason) {
      return 0;
    }
    return annualValue * round ~/ roundsPerSeason -
        annualValue * (round - 1) ~/ roundsPerSeason;
  }

  static List<SponsorshipRoundRevenue> settleRound({
    required Club club,
    required int season,
    required int tablePosition,
    int round = 1,
    int roundsPerSeason = 38,
  }) {
    final bonusRate = tablePosition >= 1 && tablePosition <= 4
        ? 100
        : tablePosition >= 5 && tablePosition <= 10
            ? 45
            : 0;
    return contractsFor(club, season: season).map((contract) {
      final base = roundShare(contract.annualValue, round, roundsPerSeason);
      final bonus = min(
        roundShare(contract.performanceBonus, round, roundsPerSeason),
        roundShare(contract.performanceBonus * bonusRate ~/ 100,
            round, roundsPerSeason),
      );
      return SponsorshipRoundRevenue(
        contract: contract,
        baseValue: base,
        bonusValue: bonus,
      );
    }).toList(growable: false);
  }
}
