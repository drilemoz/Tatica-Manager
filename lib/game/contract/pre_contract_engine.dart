import 'dart:math';

import '../../domain/club/club.dart';
import '../../domain/player/player.dart';
import '../../domain/finance/finance.dart';
import '../../domain/season/career_state.dart';
import '../../domain/transfer/market_career.dart';
import '../transfer/market_career_engine.dart';
import '../lineup/lineup_engine.dart';
import 'contract_engine.dart';
import '../player/player_market_behavior_engine.dart';

abstract final class PreContractEngine {
  /// Comissão incluída nas luvas totais, sem débito adicional.
  static int agentCommission(int signingBonus) => ContractEngine.agentCommission(signingBonus);

  static int interestSalary(Player player, Club buyer, Club seller) {
    final interest = PlayerMarketBehaviorEngine.moveInterest(player, buyer, seller);
    final premium = max(0, 35 - interest);
    return (ContractEngine.expectedSalary(player) * (1 + premium * .004)).ceil();
  }

  /// Calendário do jogo: vínculos terminam em 31/12; pré-contrato a partir
  /// de 1/7, inclusive fora das janelas. Não há transferência imediata.
  static bool eligible(CareerState state, String playerId) =>
      state.managerEmployed && eligibleForClub(state, playerId, state.userClubId);

  static bool eligibleForClub(CareerState state, String playerId, String buyerId) {
    if (!state.clubs.any((club) => club.id == buyerId) ||
        state.currentDate.year != state.season ||
        state.currentDate.month < 7 || state.preContractPlayerIds.contains(playerId) ||
        state.transferNegotiations.any((n) => n.playerId == playerId && n.status.isOpen)) {
      return false;
    }
    return state.clubs.any((club) => club.id != buyerId &&
      club.squad.any((p) => p.id == playerId && p.loan == null &&
        p.contract.endSeason == state.season));
  }

  static CareerState sign(CareerState state, String playerId, {
    required int salary, required int years,
  }) {
    if (!eligible(state, playerId)) throw StateError('Atleta indisponível para pré-contrato.');
    return signForClub(state, playerId, buyerId: state.userClubId, salary: salary, years: years);
  }

  /// Mesma execução para usuário e CPU, sem lançar despesas de terceiros no livro do usuário.
  static CareerState signForClub(CareerState state, String playerId, {
    required String buyerId, required int salary, required int years,
  }) {
    if (!eligibleForClub(state, playerId, buyerId)) throw StateError('Atleta indisponível para pré-contrato.');
    if (salary <= 0 || salary > 100000000) {
      throw StateError('Salário inválido.');
    }
    final buyer = state.clubs.firstWhere((club) => club.id == buyerId);
    if (!MarketCareerEngine.hasSquadSpace(state, buyer)) {
      throw StateError('Não há vaga livre no elenco considerando os retornos e pré-contratos.');
    }
    final seller = state.clubs.firstWhere((club) => club.id != buyer.id &&
        club.squad.any((p) => p.id == playerId && p.loan == null && p.contract.endSeason == state.season));
    final player = seller.squad.firstWhere((p) => p.id == playerId);
    final minimum = interestSalary(player, buyer, seller);
    if (salary < minimum) {
      throw StateError('O jogador exige salário de R\$ $minimum para aceitar o destino.');
    }
    final available = MarketCareerEngine.availableCash(state, buyer.id);
    final result = ContractEngine.negotiate(player: player,
      proposal: ContractProposal(salary: salary, years: years),
      season: state.season, clubMoney: available);
    if (!result.accepted) {
      throw StateError(result.requiredSalary == null
          ? result.message
          : '${result.message} Salário mínimo: R\$ ${result.requiredSalary}.');
    }
    final bonus = result.signingCost;
    final projectedPayroll = buyer.payroll + state.pendingPreContractPayroll(buyer.id) + salary;
    if (available - bonus < projectedPayroll * 3) {
      throw StateError('Caixa livre insuficiente para luvas e três folhas mensais projetadas.');
    }
    final agreement = PlayerPreContract(playerId: playerId, playerName: player.displayName,
      fromClubId: seller.id, toClubId: buyer.id, startSeason: state.season + 1,
      endSeason: state.season + years, salary: salary, signingBonus: bonus, agentCommission: agentCommission(bonus));
    final next = state.copyWith(
      clubs: state.clubs.map((club) => club.id == buyer.id ?
        club.copyWith(money: club.money - bonus) : club).toList(),
      preContracts: [...state.preContracts, agreement],
      finances: [...state.finances, if (buyer.id == state.userClubId) FinanceTransaction(id: agreement.id,
        season: state.season, round: state.currentRound, createdAt: state.currentDate,
        kind: FinanceKind.signingBonus, description: 'Luvas de pré-contrato (inclui comissão) — ${player.displayName}',
        amount: -bonus)],
    );
    return MarketCareerEngine.reconcileTransferBudgets(next);
  }

  /// Chamado após a liberação normal dos contratos vencidos. A assinatura já
  /// foi contabilizada; não há uma segunda cobrança nem taxa ao clube anterior.
  static CareerState activate(CareerState state) {
    if (!state.preContracts.any((a) => a.pending && a.startSeason <= state.season)) return state;
    var clubs = [...state.clubs];
    var free = [...state.freeAgents];
    final agreements = <PlayerPreContract>[];
    var receivedByUser = false;
    for (final agreement in state.preContracts) {
      if (!agreement.pending || agreement.startSeason > state.season) {
        agreements.add(agreement);
        continue;
      }
      final buyerIndex = clubs.indexWhere((c) => c.id == agreement.toClubId);
      final freeIndex = free.indexWhere((p) => p.id == agreement.playerId &&
        p.contract.endSeason < state.season);
      if (buyerIndex < 0 || freeIndex < 0 || agreement.endSeason < state.season ||
          clubs.any((c) => c.squad.any((p) => p.id == agreement.playerId))) {
        // Save inconsistente: nunca retire um atleta de um contrato vigente.
        agreements.add(agreement.withStatus(PreContractStatus.cancelled));
        continue;
      }
      final buyer = clubs[buyerIndex];
      final original = free.removeAt(freeIndex);
      final player = original.copyWith(clubId: buyer.id,
        clearLoan: true, listed: false, availableForLoan: false,
        contract: ContractEngine.signedContract(player: original, salary: agreement.salary,
          endSeason: agreement.endSeason, package: agreement.signingBonus,
          commission: agreement.agentCommission));
      // Honrar acordos anteriores, mesmo quando um save legado já excede o teto.
      clubs[buyerIndex] = buyer.copyWith(squad: [...buyer.squad, player]);
      agreements.add(agreement.withStatus(PreContractStatus.activated));
      if (buyer.id == state.userClubId) receivedByUser = true;
    }
    final starters = receivedByUser && state.starterIds.length < 11
        ? LineupEngine.autoSelect(clubs.firstWhere((c) => c.id == state.userClubId).squad, state.formation)
        : state.starterIds;
    return state.copyWith(clubs: clubs, freeAgents: free, preContracts: agreements,
      starterIds: starters);
  }
}
