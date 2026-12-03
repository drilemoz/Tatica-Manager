import 'dart:math';

import '../../domain/club/club.dart';
import '../../domain/player/player.dart';

/// Sinais locais, determinísticos e sem movimentação de caixa.
abstract final class PlayerMarketBehaviorEngine {
  static int missedOpportunity(Player player, {required bool eligible}) =>
      eligible ? min(30, player.matchesWithoutOpportunity + 1) : player.matchesWithoutOpportunity;

  static bool wantsMoreMinutes(Player player) =>
      player.matchesWithoutOpportunity >= 5;

  /// A reputação do destino pesa menos quando o atleta busca espaço.
  static int moveInterest(Player player, Club buyer, Club? seller) {
    final reputationGap = seller == null ? 0 : buyer.reputation - seller.reputation;
    return (50 + reputationGap * 2 + (60 - player.morale) ~/ 3 +
            min(24, player.matchesWithoutOpportunity * 3) +
            (player.listed ? 12 : 0))
        .clamp(0, 100).toInt();
  }

  static int minimumSalary(Player player, Club buyer, Club? seller) {
    final expected = max(player.salary,
        (player.salary * (1 + max(0, buyer.reputation - 70) * .002)).round());
    final interest = moveInterest(player, buyer, seller);
    final extra = interest < 35 ? (35 - interest) * .004 : 0.0;
    return (expected * (.90 + extra)).round();
  }

  /// Revisão a cada cinco participações reais; notas são moderadas para não
  /// transformar oscilações curtas em inflação de mercado.
  static int afterAppearance(Player player, PlayerSeasonStats stats, List<double> ratings) {
    if (stats.appearances < 5 || stats.appearances % 5 != 0 || ratings.length < 5) {
      return player.marketValue;
    }
    final average = ratings.reduce((a, b) => a + b) / ratings.length;
    final change = ((average - 6.3) * .015).clamp(-.025, .035).toDouble();
    return max(50000, (player.marketValue * (1 + change)).round());
  }

  static int nextSeasonValue(Player player, int nextOverall, int nextAge) {
    final change = nextOverall - player.overall;
    final quality = change > 0 ? (change >= 2 ? 1.15 : 1.08) : change < 0 ? .90 : 1.0;
    final age = nextAge >= 34 ? .88 : nextAge >= 30 ? .95 : 1.0;
    final potential = nextAge <= 23 && player.potential - nextOverall >= 6 ? 1.03 : 1.0;
    return max(50000, (player.marketValue * quality * age * potential).round());
  }
}
