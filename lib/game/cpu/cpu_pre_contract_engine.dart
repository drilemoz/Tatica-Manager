import '../../domain/club/club.dart';
import '../../domain/player/player.dart';
import '../../domain/season/career_event.dart';
import '../../domain/season/career_state.dart';
import '../../domain/transfer/market_career.dart';
import '../contract/pre_contract_engine.dart';
import '../transfer/market_career_engine.dart';
import 'cpu_financial_engine.dart';
import 'cpu_recruitment_engine.dart';
import 'cpu_squad_needs_engine.dart';

class CpuPreContractReview {
  const CpuPreContractReview(this.state, this.events);
  final CareerState state;
  final List<CareerEvent> events;
}

abstract final class CpuPreContractEngine {
  static const maxPerReview = 2;
  static const maxPerClubSeason = 2;

  /// Visão esportiva da temporada seguinte; nunca é persistida como elenco.
  static Club projectedSquad(CareerState state, Club club) {
    final nextSeason = state.season + 1;
    final players = <String, Player>{};
    for (final p in club.squad) {
      final loan = p.loan;
      if (loan != null && loan.endsAt.year < nextSeason) {
        if (loan.hasPurchaseClause && loan.purchaseKind == LoanPurchaseKind.obligation) {
          players[p.id] = p;
        }
      } else if (p.contract.endSeason >= nextSeason) {
        players[p.id] = p;
      }
    }
    for (final other in state.clubs) {
      for (final p in other.squad) {
        final loan = p.loan;
        if (loan != null && loan.parentClubId == club.id &&
            loan.endsAt.year < nextSeason && p.contract.endSeason >= nextSeason &&
            !(loan.hasPurchaseClause && loan.purchaseKind == LoanPurchaseKind.obligation)) {
          players[p.id] = p;
        }
      }
    }
    for (final agreement in state.preContracts) {
      if (!agreement.pending || agreement.toClubId != club.id ||
          agreement.startSeason != nextSeason) {
        continue;
      }
      for (final other in state.clubs) {
        for (final p in other.squad) {
          if (p.id == agreement.playerId) players[p.id] = p;
        }
      }
    }
    return club.copyWith(squad: players.values.toList());
  }

  /// Executado em dias fixos de julho a dezembro, inclusive na entressafra.
  /// O clube do usuário nunca é comprador automático.
  static CpuPreContractReview review(CareerState state) {
    final date = state.currentDate;
    if (date.year != state.season || date.month < 7 || (date.day - 1) % 7 != 0) {
      return CpuPreContractReview(state, const []);
    }
    var next = state;
    final events = <CareerEvent>[];
    final buyers = state.clubs.where((c) => c.id != state.userClubId).toList();
    final priorities = {for (final club in buyers) club.id:
        CpuSquadNeedsEngine.assess(projectedSquad(state, club))};
    buyers.sort((a, b) {
        final an = priorities[a.id]!;
        final bn = priorities[b.id]!;
        final score = (bn.isEmpty ? 0 : bn.first.priority)
            .compareTo(an.isEmpty ? 0 : an.first.priority);
        return score != 0 ? score : a.id.compareTo(b.id);
      });
    for (final initial in buyers) {
      if (events.length >= maxPerReview) break;
      final buyer = next.clubs.firstWhere((c) => c.id == initial.id);
      if (!MarketCareerEngine.hasSquadSpace(next, buyer) ||
          next.preContracts.where((a) => a.toClubId == buyer.id &&
              a.startSeason == next.season + 1).length >= maxPerClubSeason) {
        continue;
      }
      final needs = CpuSquadNeedsEngine.assess(projectedSquad(next, buyer));
      if (needs.isEmpty) continue;
      final spendable = CpuFinancialEngine.spendableClub(buyer,
        reservedCash: MarketCareerEngine.reservedCash(next, buyer.id) +
            3 * next.pendingPreContractPayroll(buyer.id));
      final protectedIds = {...next.preContractPlayerIds, ...next.transferNegotiations
          .where((n) => n.status.isOpen).map((n) => n.playerId)};
      final availablePlayers = next.clubs.where((c) => c.id != buyer.id)
          .expand((c) => c.squad).where((p) => p.contract.endSeason == next.season &&
              p.loan == null && !protectedIds.contains(p.id)).toList();
      var signed = false;
      for (final need in needs) {
        final candidates = availablePlayers.where((p) => need.matches(p) &&
            CpuRecruitmentEngine.isUsefulUpgrade(p, need)).toList()
          ..sort((a, b) {
            final score = CpuRecruitmentEngine.candidateScore(b, need)
                .compareTo(CpuRecruitmentEngine.candidateScore(a, need));
            return score != 0 ? score : a.id.compareTo(b.id);
          });
        for (final player in candidates) {
          final seller = next.clubs.firstWhere((c) => c.squad.any((p) => p.id == player.id));
          final offer = CpuRecruitmentEngine.salaryOffer(player, buyer, seller: seller);
          final floor = PreContractEngine.interestSalary(player, buyer, seller);
          final salary = offer > floor ? offer : floor;
          // Luvas são despesa contratual, não taxa de transferência.
          if (!CpuFinancialEngine.canAfford(buyer: spendable.copyWith(
              money: spendable.money - salary * 2), need: need, player: player,
              fee: 0, salary: salary)) {
            continue;
          }
          try {
            next = PreContractEngine.signForClub(next, player.id, buyerId: buyer.id,
              salary: salary, years: CpuRecruitmentEngine.contractYears(player));
          } on StateError {
            continue;
          }
          final agreement = next.preContracts.last;
          events.add(CareerEvent(id: agreement.id, date: date,
            type: CareerEventType.info, title: 'Pré-contrato anunciado',
            message: '${player.displayName} assinou com ${buyer.name} para a próxima temporada.',
            playerId: player.id,
            clubId: agreement.fromClubId == next.userClubId ? next.userClubId : buyer.id));
          signed = true;
          break;
        }
        if (signed) break;
      }
    }
    return CpuPreContractReview(next, events);
  }
}
