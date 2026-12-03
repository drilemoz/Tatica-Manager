import 'dart:math';

import '../../domain/player/player.dart';
import '../../domain/season/career_state.dart';
import '../../domain/transfer/market_career.dart';
import '../transfer/market_career_engine.dart';
import '../transfer/transfer_engine.dart';
import 'cpu_selling_engine.dart';
import 'cpu_squad_needs_engine.dart';

/// Recuperação por oferta de atletas excedentes, sem alterar dinheiro,
/// contratos ou salários até que uma transferência real seja concluída.
abstract final class CpuFinancialRecoveryEngine {
  static const int maximumListed = 3;
  static const int reserveMonths = 3;

  static CareerState review(CareerState state) {
    // Revisão semanal; não é necessário persistir um agendamento adicional.
    if (state.currentDate.weekday != DateTime.monday) return state;
    final negotiatedIds = {...state.preContractPlayerIds, ...state.transferNegotiations
        .where((item) => item.status.isOpen).map((item) => item.playerId)};
    var changed = false;
    final clubs = state.clubs.map((club) {
      // Nunca tomar decisões de elenco pelo treinador humano.
      if (club.id == state.userClubId) return club;
      final free = MarketCareerEngine.availableCash(state, club.id);
      if (free >= club.payroll * reserveMonths) return club;
      final listed = club.squad.where((player) => player.listed).toList();
      if (listed.length >= maximumListed ||
          club.squad.length - listed.length <= TransferEngine.minimumSquadSize) {
        return club;
      }
      final candidates = <({Player player, int score})>[];
      for (final player in club.squad) {
        if (player.listed || player.loan != null ||
            negotiatedIds.contains(player.id)) {
          continue;
        }
        final remaining = club.squad.where((other) =>
            other.primaryPosition == player.primaryPosition &&
            other.id != player.id && !other.listed).length;
        if (remaining < CpuSquadNeedsEngine.minimumDepthFor(player.primaryPosition)) {
          continue;
        }
        final assessment = CpuSellingEngine.assess(
          club: club, player: player, season: state.season,
        );
        if (!assessment.sellable || assessment.keyPlayer) continue;
        // Prefere economia salarial e valor recuperável, sem sacrificar
        // posições essenciais ou promessas protegidas pelo motor de vendas.
        final salaryWeight = player.salary * 100 ~/ max(1, club.payroll);
        final valueWeight = min(40, player.marketValue ~/ 1000000);
        candidates.add((player: player,
            score: assessment.score + salaryWeight * 4 + valueWeight));
      }
      if (candidates.isEmpty) return club;
      candidates.sort((a, b) {
        final score = b.score.compareTo(a.score);
        return score != 0 ? score : a.player.id.compareTo(b.player.id);
      });
      final selected = candidates.first.player.id;
      changed = true;
      return club.copyWith(squad: [
        for (final player in club.squad)
          if (player.id == selected) player.copyWith(listed: true) else player,
      ]);
    }).toList(growable: false);
    return changed ? state.copyWith(clubs: clubs) : state;
  }
}
