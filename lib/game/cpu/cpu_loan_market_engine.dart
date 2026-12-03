import '../../domain/player/player.dart';
import '../../domain/season/career_event.dart';
import '../../domain/season/career_state.dart';
import '../../domain/transfer/market_career.dart';
import '../transfer/market_career_engine.dart';
import '../transfer/transfer_window_engine.dart';
import 'cpu_financial_engine.dart';
import 'cpu_recruitment_engine.dart';
import 'cpu_selling_engine.dart';
import 'cpu_squad_needs_engine.dart';

/// Complemento conservador do mercado de compras: até um negócio por revisão.
abstract final class CpuLoanMarketEngine {
  static MarketCareerAdvance review(CareerState state) {
    final date = state.currentDate;
    if (date.year != state.season || !TransferWindowEngine.isOpen(date) ||
        (date.day != 8 && date.day != 22)) {
      return MarketCareerAdvance(state: state, events: const []);
    }
    final idPrefix = 'cpu-loan-${date.year}-${date.month}-${date.day}-';
    final history = state.transferNegotiations;
    if (history.any((n) => n.id.startsWith(idPrefix))) {
      return MarketCareerAdvance(state: state, events: const []);
    }
    final protected = {...state.preContractPlayerIds,
      ...history.where((n) => n.status.isOpen).map((n) => n.playerId)};
    final clubs = state.clubs.where((c) => c.id != state.userClubId).toList();
    final needs = {for (final c in clubs) c.id: CpuSquadNeedsEngine.assess(c)};
    clubs.sort((a, b) {
      final order = (needs[b.id]!.firstOrNull?.priority ?? 0)
          .compareTo(needs[a.id]!.firstOrNull?.priority ?? 0);
      return order != 0 ? order : a.id.compareTo(b.id);
    });
    for (final buyer in clubs) {
      if (!MarketCareerEngine.hasSquadSpace(state, buyer) ||
          history.where((n) => n.id.startsWith('cpu-loan-') &&
              n.toClubId == buyer.id && n.startedAt.year == date.year).length >= 2) {
        continue;
      }
      final spendable = CpuFinancialEngine.spendableClub(buyer,
        reservedCash: MarketCareerEngine.reservedCash(state, buyer.id) +
            3 * state.pendingPreContractPayroll(buyer.id),
        reservedBudget: MarketCareerEngine.reservedTransferBudget(state, buyer.id));
      for (final need in needs[buyer.id]!) {
        final candidates = <({Player player, String sellerId})>[];
        for (final seller in clubs.where((c) => c.id != buyer.id)) {
          for (final p in seller.squad) {
            if (p.age > 28 || p.marketValue <= 0 || protected.contains(p.id) ||
                !(p.availableForLoan || p.listed || p.matchesWithoutOpportunity >= 5 || p.age <= 23) ||
                !need.matches(p) || !CpuRecruitmentEngine.isUsefulUpgrade(p, need) ||
                !MarketCareerEngine.canLoanPlayer(state, p, seller) ||
                !CpuSellingEngine.assess(club: seller, player: p, season: state.season).sellable) {
              continue;
            }
            candidates.add((player: p, sellerId: seller.id));
          }
        }
        candidates.sort((a, b) {
          final order = CpuRecruitmentEngine.candidateScore(b.player, need)
              .compareTo(CpuRecruitmentEngine.candidateScore(a.player, need));
          return order != 0 ? order : a.player.id.compareTo(b.player.id);
        });
        for (final candidate in candidates) {
          final p = candidate.player;
          final fee = p.salary;
          final share = p.salary * 75 ~/ 100;
          if (!CpuFinancialEngine.canAfford(buyer: spendable, need: need,
              player: p, fee: fee, salary: share)) {
            continue;
          }
          final seller = clubs.firstWhere((c) => c.id == candidate.sellerId);
          final salary = CpuRecruitmentEngine.salaryOffer(p, buyer, seller: seller);
          final mandatory = need.currentDepth < need.minimumDepth &&
              CpuFinancialEngine.canAfford(buyer: spendable, need: need,
                player: p, fee: fee + p.marketValue, salary: salary);
          final proposal = TransferNegotiation(
            id: '$idPrefix${p.id}-${buyer.id}', playerId: p.id,
            fromClubId: seller.id, toClubId: buyer.id,
            kind: TransferNegotiationKind.loan, fee: fee, salary: salary,
            contractYears: 1, signingBonus: 0, installments: 1,
            startedAt: date, nextActionDate: date,
            status: TransferNegotiationStatus.accepted,
            message: 'Acordo de empréstimo entre clubes da CPU.',
            borrowerSalaryPercent: 75, loanEndDate: DateTime(date.year, 12, 31),
            purchaseKind: mandatory ? LoanPurchaseKind.obligation : LoanPurchaseKind.option,
            purchaseFee: p.marketValue,
          );
          try {
            final next = MarketCareerEngine.completeLoan(state.copyWith(
              transferNegotiations: [...history, proposal]), proposal.id);
            return MarketCareerAdvance(state: next, events: [CareerEvent(
              id: proposal.id, date: date, type: CareerEventType.info,
              title: 'Empréstimo concluído',
              message: '${buyer.name} recebeu ${p.displayName} de ${seller.name} por empréstimo. ${proposal.purchaseKind.label}.',
              playerId: p.id, clubId: buyer.id, amount: fee,
            )]);
          } on StateError {
            continue;
          }
        }
      }
    }
    return MarketCareerAdvance(state: state, events: const []);
  }
}
