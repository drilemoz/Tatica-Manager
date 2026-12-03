import '../../domain/club/club.dart';
import '../../domain/player/player.dart';
import '../contract/contract_engine.dart';
import '../contract/contract_lifecycle_engine.dart';
import '../transfer/transfer_engine.dart';
import '../transfer/transfer_window_engine.dart';
import 'cpu_financial_engine.dart';
import 'cpu_market_strategy_engine.dart';
import 'cpu_recruitment_engine.dart';
import 'cpu_selling_engine.dart';
import 'cpu_squad_needs_engine.dart';

enum CpuMarketMoveType { freeAgentSigning, transfer }

class CpuMarketMove {
  const CpuMarketMove({
    required this.type,
    required this.playerId,
    required this.playerName,
    required this.toClubId,
    required this.fee,
    this.fromClubId,
  });

  final CpuMarketMoveType type;
  final String playerId;
  final String playerName;
  final String? fromClubId;
  final String toClubId;
  final int fee;
}

class CpuMarketInterest {
  const CpuMarketInterest({
    required this.type,
    required this.playerId,
    required this.clubId,
    required this.position,
    this.fromClubId,
  });

  final CpuMarketMoveType type;
  final String playerId;
  final String clubId;
  final PlayerPosition position;
  final String? fromClubId;
}

class CpuMarketResult {
  const CpuMarketResult({
    required this.clubs,
    required this.freeAgents,
    this.moves = const [],
    this.interests = const [],
  });

  final List<Club> clubs;
  final List<Player> freeAgents;
  final List<CpuMarketMove> moves;
  final List<CpuMarketInterest> interests;
}

class _CpuMarketPlan {
  const _CpuMarketPlan({
    required this.buyerId,
    required this.need,
    required this.targets,
    required this.emergency,
    required this.competitionScore,
  });

  final String buyerId;
  final CpuSquadNeed need;
  final List<CpuRecruitmentTarget> targets;
  final bool emergency;
  final int competitionScore;
}

abstract final class CpuManagerEngine {
  static const int maxMarketMovesPerRound = 2;
  static const int maxTargetsPerClub = 3;

  static CpuMarketResult runRound({
    required List<Club> clubs,
    required List<Player> freeAgents,
    required String userClubId,
    required int season,
    required int round,
    required DateTime currentDate,
    String careerId = '',
    Map<String, int> reservedCash = const {},
    Map<String, int> reservedBudget = const {},
    Set<String> protectedPlayerIds = const {},
    Map<String, int> preContractSlots = const {},
  }) {
    Club spendingView(Club club) => CpuFinancialEngine.spendableClub(
      club, reservedCash: reservedCash[club.id] ?? 0,
      reservedBudget: reservedBudget[club.id] ?? 0,
    );
    var workingClubs = _renewCpuContracts(
      clubs: clubs,
      userClubId: userClubId,
      season: season,
      reservedCash: reservedCash,
      protectedPlayerIds: protectedPlayerIds,
    );
    var workingFree = [...freeAgents];
    bool hasSpace(Club club) => TransferEngine.occupiedSlots(club, workingClubs,
      preContracts: preContractSlots[club.id] ?? 0) < TransferEngine.maximumSquadSize;

    if (!TransferWindowEngine.isOpen(currentDate)) {
      return CpuMarketResult(clubs: workingClubs, freeAgents: workingFree);
    }

    final allowRegularMarket = round.isEven;
    final plans = <_CpuMarketPlan>[];
    final interests = <CpuMarketInterest>[];

    for (final actualBuyer in workingClubs.where((club) => club.id != userClubId)) {
      final buyer = spendingView(actualBuyer);
      final emergency =
          buyer.squad.length < TransferEngine.minimumSquadSize + 2;
      if (!emergency && !allowRegularMarket) continue;
      if (!hasSpace(buyer)) continue;

      final needs = CpuSquadNeedsEngine.assess(buyer);
      final initialStrategy = CpuMarketStrategyEngine.build(
        buyer: buyer,
        needs: needs,
        careerId: careerId,
        season: season,
        round: round,
        currentDate: currentDate,
      );
      if (initialStrategy == null) continue;
      var strategy = initialStrategy;

      List<CpuRecruitmentTarget> shortlistFor(CpuMarketStrategy choice) =>
          CpuRecruitmentEngine.shortlist(
        buyer: buyer,
        need: choice.need,
        freeAgents: workingFree,
        clubs: workingClubs,
        userClubId: userClubId,
        season: season,
        preferFreeAgents: choice.preferFreeAgents,
        ambitious: choice.approach == CpuMarketApproach.ambitious,
        randomSeed: choice.targetSeed,
        excludedPlayerIds: protectedPlayerIds,
        limit: maxTargetsPerClub,
      );
      var targets = shortlistFor(strategy);
      // Não abandonar o mercado se a prioridade principal não tem alvo viável.
      if (targets.isEmpty) {
        for (final need in needs.where((n) => n.position != initialStrategy.need.position)) {
          final fallback = CpuMarketStrategyEngine.build(buyer: buyer, needs: [need],
            careerId: careerId, season: season, round: round, currentDate: currentDate);
          if (fallback == null) continue;
          final alternatives = shortlistFor(fallback);
          if (alternatives.isEmpty) continue;
          strategy = fallback;
          targets = alternatives;
          break;
        }
      }
      if (targets.isEmpty) continue;

      plans.add(
        _CpuMarketPlan(
          buyerId: buyer.id,
          need: strategy.need,
          targets: targets,
          emergency: emergency,
          competitionScore: strategy.competitionScore,
        ),
      );
      final primary = targets.first;
      interests.add(
        CpuMarketInterest(
          type: primary.seller == null
              ? CpuMarketMoveType.freeAgentSigning
              : CpuMarketMoveType.transfer,
          playerId: primary.player.id,
          clubId: buyer.id,
          position: strategy.need.position,
          fromClubId: primary.seller?.id,
        ),
      );
    }

    plans.sort((a, b) {
      if (a.emergency != b.emergency) return a.emergency ? -1 : 1;
      final byCompetition = b.competitionScore.compareTo(a.competitionScore);
      if (byCompetition != 0) return byCompetition;
      return a.buyerId.compareTo(b.buyerId);
    });

    final movedPlayerIds = <String>{};
    final moves = <CpuMarketMove>[];
    for (final plan in plans) {
      if (moves.length >= maxMarketMovesPerRound) break;

      final buyerIndex = workingClubs.indexWhere(
        (club) => club.id == plan.buyerId,
      );
      if (buyerIndex < 0) continue;
      if (!hasSpace(workingClubs[buyerIndex])) {
        continue;
      }

      for (final target in plan.targets) {
        if (movedPlayerIds.contains(target.player.id)) continue;
        final buyer = workingClubs[buyerIndex];
        final need = CpuSquadNeedsEngine.assess(buyer)
            .where((n) => n.position == plan.need.position).firstOrNull;
        if (need == null) break;
        if (!CpuRecruitmentEngine.isUsefulUpgrade(target.player, need)) continue;

        if (target.seller == null) {
          final currentPlayer = workingFree
              .where((player) => player.id == target.player.id)
              .firstOrNull;
          if (currentPlayer == null ||
              !CpuFinancialEngine.canAfford(
                buyer: spendingView(buyer).copyWith(money: spendingView(buyer).money -
                    ContractEngine.signingPackage(target.salary)),
                need: need,
                player: currentPlayer,
                fee: 0,
                salary: target.salary,
              )) {
            continue;
          }
          final execution = TransferEngine.execute(
            player: currentPlayer,
            buyer: buyer,
            fee: 0,
            salary: target.salary,
            years: target.years,
            season: season,
            signingBonus: ContractEngine.signingPackage(target.salary),
          );
          if (!execution.decision.accepted) continue;

          workingClubs[buyerIndex] = execution.buyer;
          workingFree.removeWhere((player) => player.id == currentPlayer.id);
          movedPlayerIds.add(currentPlayer.id);
          moves.add(
            CpuMarketMove(
              type: CpuMarketMoveType.freeAgentSigning,
              playerId: currentPlayer.id,
              playerName: currentPlayer.displayName,
              toClubId: buyer.id,
              fee: 0,
            ),
          );
          break;
        }

        final sellerId = target.seller?.id;
        if (sellerId == null || sellerId == userClubId) continue;
        final sellerIndex = workingClubs.indexWhere(
          (club) => club.id == sellerId,
        );
        if (sellerIndex < 0) continue;
        final seller = workingClubs[sellerIndex];
        final currentPlayer = seller.squad
            .where((player) => player.id == target.player.id)
            .firstOrNull;
        if (currentPlayer == null) continue;

        final sale = CpuSellingEngine.assess(
          club: seller,
          player: currentPlayer,
          season: season,
        );
        if (!sale.sellable) continue;
        final currentFee = CpuSellingEngine.askingFee(
          seller: seller,
          buyer: buyer,
          player: currentPlayer,
          season: season,
        );
        if (!CpuFinancialEngine.canAfford(
          buyer: spendingView(buyer).copyWith(money: spendingView(buyer).money -
              ContractEngine.signingPackage(target.salary)),
          need: need,
          player: currentPlayer,
          fee: currentFee,
          salary: target.salary,
        )) {
          continue;
        }

        final execution = TransferEngine.execute(
          player: currentPlayer,
          buyer: buyer,
          seller: seller,
          fee: currentFee,
          salary: target.salary,
          years: target.years,
          season: season,
          signingBonus: ContractEngine.signingPackage(target.salary),
        );
        if (!execution.decision.accepted) continue;

        workingClubs[buyerIndex] = execution.buyer;
        workingClubs[sellerIndex] = execution.seller!;
        movedPlayerIds.add(currentPlayer.id);
        moves.add(
          CpuMarketMove(
            type: CpuMarketMoveType.transfer,
            playerId: currentPlayer.id,
            playerName: currentPlayer.displayName,
            fromClubId: seller.id,
            toClubId: buyer.id,
            fee: currentFee,
          ),
        );
        break;
      }
    }

    return CpuMarketResult(
      clubs: workingClubs,
      freeAgents: workingFree,
      moves: moves,
      interests: interests,
    );
  }

  static List<Club> _renewCpuContracts({
    required List<Club> clubs,
    required String userClubId,
    required int season,
    required Map<String, int> reservedCash,
    required Set<String> protectedPlayerIds,
  }) {
    return clubs.map((club) {
      if (club.id == userClubId) return club;

      var money = club.money;
      final committed = reservedCash[club.id] ?? 0;
      final squad = [...club.squad];
      var payroll = club.payroll;
      final renewalOrder = List<int>.generate(squad.length, (index) => index)
        ..sort((a, b) {
          int priority(Player p) {
            final depth = squad.where((other) => other.primaryPosition == p.primaryPosition).length;
            final scarce = depth <= CpuSquadNeedsEngine.minimumDepthFor(p.primaryPosition);
            return p.overall * 4 + (scarce ? 100 : 0) +
                (p.age <= 24 ? (p.potential - p.overall).clamp(0, 20).toInt() * 3 : 0);
          }
          final order = priority(squad[b]).compareTo(priority(squad[a]));
          if (order != 0) return order;
          final cost = squad[a].salary.compareTo(squad[b].salary);
          return cost != 0 ? cost : squad[a].id.compareTo(squad[b].id);
        });
      for (final index in renewalOrder) {
        final player = squad[index];
        if (protectedPlayerIds.contains(player.id) || player.loan != null ||
            !ContractLifecycleEngine.expiresThisSeason(player, season) ||
            player.overall < club.reputation - 12) {
          continue;
        }

        final years = player.age >= 32 ? 2 : 3;
        var negotiation = ContractEngine.negotiate(
          player: player,
          proposal: ContractProposal(
            salary: ContractEngine.expectedSalary(player),
            years: years,
          ),
          season: season,
          clubMoney: money - committed,
        );
        final counterSalary = negotiation.requiredSalary;
        if (!negotiation.accepted && counterSalary != null) {
          negotiation = ContractEngine.negotiate(
            player: player,
            proposal: ContractProposal(
              salary: counterSalary,
              years: years,
            ),
            season: season,
            clubMoney: money - committed,
          );
        }
        if (!negotiation.accepted ||
            money - committed < negotiation.signingCost * 4) {
          continue;
        }
        final projectedPayroll = payroll - player.salary + negotiation.player.salary;
        // Preserve three months of the entire revised payroll, not just the
        // individual signing bonus. Previously committed cash is unavailable.
        if (money - committed - negotiation.signingCost < projectedPayroll * 3) {
          continue;
        }
        money -= negotiation.signingCost;
        payroll = projectedPayroll;
        squad[index] = negotiation.player;
      }
      return club.copyWith(money: money, squad: squad);
    }).toList();
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
