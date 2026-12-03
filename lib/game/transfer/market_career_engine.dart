import 'dart:math';

import '../../domain/club/club.dart';
import '../../domain/finance/finance.dart';
import '../../domain/player/player.dart';
import '../../domain/season/career_event.dart';
import '../../domain/season/career_state.dart';
import '../../domain/transfer/market_career.dart';
import '../contract/contract_engine.dart';
import '../lineup/lineup_engine.dart';
import '../cpu/cpu_financial_engine.dart';
import '../cpu/cpu_recruitment_engine.dart';
import '../cpu/cpu_squad_needs_engine.dart';
import '../cpu/cpu_selling_engine.dart';
import 'transfer_engine.dart';
import 'transfer_window_engine.dart';

class MarketCareerAdvance {
  const MarketCareerAdvance({
    required this.state,
    required this.events,
  });

  final CareerState state;
  final List<CareerEvent> events;
}

abstract final class MarketCareerEngine {
  static const int responseValidityDays = 5;

  static bool hasSquadSpace(CareerState state, Club club) =>
      TransferEngine.occupiedSlots(club, state.clubs,
        preContracts: state.pendingPreContractSlots(club.id)) < TransferEngine.maximumSquadSize;

  static void _requireWindow(CareerState state) {
    if (!TransferWindowEngine.isOpen(state.currentDate)) {
      throw StateError('A janela de transferências está fechada.');
    }
  }

  static String _uniqueId(CareerState state, String base) {
    final used = state.transferNegotiations.map((item) => item.id).toSet();
    var id = base;
    var suffix = 1;
    while (used.contains(id)) {
      id = '$base-${suffix++}';
    }
    return id;
  }

  /// Propostas pendentes não sobrevivem ao encerramento da janela ou a uma
  /// mudança de vínculo. Renovações são independentes da janela.
  static String? invalidNegotiationReason(
    CareerState state, TransferNegotiation negotiation,
  ) {
    if (state.preContractPlayerIds.contains(negotiation.playerId)) {
      return 'O jogador já assinou um pré-contrato.';
    }
    if (negotiation.kind != TransferNegotiationKind.contractRenewal) {
      if (!TransferWindowEngine.isOpen(state.currentDate) ||
          TransferWindowEngine.periodKey(negotiation.startedAt) !=
              TransferWindowEngine.periodKey(state.currentDate)) {
        return 'A janela desta negociação foi encerrada.';
      }
      final located = _locatePlayer(state, negotiation.playerId);
      if (located == null || located.$2?.id != negotiation.fromClubId ||
          located.$1.loan != null ||
          negotiation.fromClubId == negotiation.toClubId ||
          !state.clubs.any((club) => club.id == negotiation.toClubId)) {
        return 'O vínculo ou os clubes da negociação não estão mais disponíveis.';
      }
      if (negotiation.kind == TransferNegotiationKind.loan &&
          (!canLoanPlayer(state, located.$1, located.$2) ||
              !_validLoanEnd(state, located.$1, negotiation.loanEndDate))) {
        return 'O empréstimo deixou de estar disponível.';
      }
    } else if (negotiation.toClubId != state.userClubId ||
        negotiation.fromClubId != state.userClubId ||
        userContractPlayerLocation(state, negotiation.playerId) == null) {
      return 'O contrato não pertence mais ao seu clube.';
    }
    if (negotiation.status != TransferNegotiationStatus.waiting &&
        _isBefore(negotiation.nextActionDate, state.currentDate)) {
      return 'O prazo de resposta da negociação expirou.';
    }
    return null;
  }

  /// Caixa e verba livres, incluindo compromissos de outros acordos. A CPU
  /// também reavalia necessidade e teto esportivo antes de comprar do usuário.
  static String? purchaseConstraint(
    CareerState state, TransferNegotiation negotiation,
  ) {
    final buyer = state.clubs.where((club) => club.id == negotiation.toClubId).firstOrNull;
    final player = _findPlayer(state, negotiation.playerId);
    if (buyer == null || player == null) return 'Comprador ou jogador indisponível.';
    if (!hasSquadSpace(state, buyer)) return 'O clube não possui vaga livre após os compromissos futuros.';
    final cash = availableCash(state, buyer.id, excludingNegotiationId: negotiation.id);
    final budget = buyer.transferBudget - reservedTransferBudget(state, buyer.id,
        excludingNegotiationId: negotiation.id);
    if (negotiation.fee < 0 || negotiation.signingBonus < 0 ||
        negotiation.salary <= 0 || negotiation.contractYears < 1 ||
        negotiation.contractYears > 5 || negotiation.installments < 1 ||
        negotiation.installments > 4) {
      return 'Condições inválidas.';
    }
    if (cash < negotiation.fee + negotiation.signingBonus || budget < negotiation.fee) {
      return 'Caixa ou orçamento livre insuficiente para a proposta e as obrigações pendentes.';
    }
    if (buyer.id != state.userClubId && negotiation.kind == TransferNegotiationKind.permanentTransfer) {
      final spendable = buyer.copyWith(money: cash - negotiation.signingBonus -
          3 * state.pendingPreContractPayroll(buyer.id), transferBudget: budget);
      final needs = CpuSquadNeedsEngine.assess(buyer).where((item) =>
          item.matches(player) && CpuRecruitmentEngine.isUsefulUpgrade(player, item));
      final base = TransferEngine.saleOfferFee(player: player, buyer: buyer);
      final viable = needs.any((need) {
        final multiplier = need.currentDepth < need.minimumDepth
            ? 1.28 : need.priority >= 80 ? 1.20 : 1.12;
        return negotiation.fee <= (base * multiplier).round() &&
            CpuFinancialEngine.canAfford(buyer: spendable, need: need,
                player: player, fee: negotiation.fee, salary: negotiation.salary);
      });
      if (!viable) {
        return 'O comprador reavaliou suas necessidades, teto e capacidade financeira.';
      }
    }
    return null;
  }

  static CareerState startScouting(CareerState state, String playerId) {
    if (state.scoutingReports.any((item) => item.playerId == playerId)) {
      return state;
    }
    if (_findPlayer(state, playerId) == null) {
      throw StateError('Jogador não encontrado no mercado.');
    }
    final report = PlayerScoutingReport(
      playerId: playerId,
      level: ScoutingLevel.initial,
      startedAt: state.currentDate,
      updatedAt: state.currentDate,
      daysObserved: 0,
    );
    return state.copyWith(
      scoutingReports: [...state.scoutingReports, report],
    );
  }

  static CareerState stopScouting(CareerState state, String playerId) =>
      state.copyWith(scoutingReports: state.scoutingReports
          .where((report) => report.playerId != playerId).toList());

  static PlayerScoutingReport? reportFor(CareerState state, String playerId) =>
      state.scoutingReports.where((item) => item.playerId == playerId).firstOrNull;

  /// Localiza um atleta cujo contrato pertence ao clube do usuário.
  ///
  /// Um jogador emprestado continua no elenco do clube que o recebeu, porém o
  /// vínculo contratual segue pertencendo ao clube de origem. Este método evita
  /// que a tela de contratos e a Central de Negociações tratem esse atleta como
  /// se ele pertencesse ao clube receptor.
  static ({Player player, Club holder})? userContractPlayerLocation(
    CareerState state,
    String playerId,
  ) {
    for (final club in state.clubs) {
      final player = club.squad.where((item) => item.id == playerId).firstOrNull;
      if (player == null) continue;
      final belongsToUser =
          (club.id == state.userClubId && player.loan == null) ||
              player.loan?.parentClubId == state.userClubId;
      if (belongsToUser) return (player: player, holder: club);
    }
    return null;
  }

  static TransferNegotiation createNegotiation({
    required CareerState state,
    required String playerId,
    required int fee,
    required int salary,
    required int years,
    required int signingBonus,
    required int installments,
  }) {
    _requireWindow(state);
    final located = _locatePlayer(state, playerId);
    if (located == null) {
      throw StateError('Jogador não encontrado no mercado.');
    }
    if (located.$2?.id == state.userClubId) {
      throw StateError('O jogador já pertence ao seu clube.');
    }
    if (located.$1.loan != null) {
      throw StateError('O jogador está emprestado e não pode ser contratado agora.');
    }
    if (_hasOpenNegotiation(state, playerId)) {
      throw StateError('Já existe uma negociação ativa por esse jogador.');
    }
    if (!hasSquadSpace(state, state.userClub)) throw StateError('Elenco sem vaga livre após compromissos futuros.');
    final interestSeed = _stableSeed(
      '${state.careerId}|${state.season}|${state.currentDate.toIso8601String()}|$playerId',
    );
    final otherInterest = Random(interestSeed).nextInt(4);
    final proposedFee = located.$2 == null ? 0 : max(0, fee);
    final proposedSalary = max(1, salary);
    final proposedBonus = max(0, signingBonus);
    final proposedInstallments =
        located.$2 == null ? 1 : installments.clamp(1, 4).toInt();
    _ensureUserCanAffordTransferProposal(
      state: state,
      toClubId: state.userClubId,
      fee: proposedFee,
      signingBonus: proposedBonus,
    );
    return TransferNegotiation(
      id: _uniqueId(state, 'neg-${state.season}-${state.currentDate.millisecondsSinceEpoch}-$playerId'),
      playerId: playerId,
      fromClubId: located.$2?.id,
      toClubId: state.userClubId,
      fee: proposedFee,
      salary: proposedSalary,
      contractYears: years.clamp(1, 5).toInt(),
      signingBonus: proposedBonus,
      installments: proposedInstallments,
      startedAt: state.currentDate,
      nextActionDate: state.currentDate.add(const Duration(days: 1)),
      status: TransferNegotiationStatus.waiting,
      message: 'Proposta enviada. O clube e o jogador vão analisar as condições.',
      otherClubsInterested: otherInterest,
    );
  }

  static TransferNegotiation createRenewalNegotiation({
    required CareerState state,
    required String playerId,
    required int salary,
    required int years,
  }) {
    final location = userContractPlayerLocation(state, playerId);
    if (location == null) {
      throw StateError('O contrato deste jogador não pertence ao seu clube.');
    }
    if (_hasOpenNegotiation(state, playerId)) {
      throw StateError('Já existe uma negociação ativa por esse jogador.');
    }
    final proposedSalary = salary.clamp(1, 100000000).toInt();
    final signingBonus = proposedSalary * 2;
    _ensureUserCanAffordRenewalBonus(
      state: state,
      signingBonus: signingBonus,
    );
    return TransferNegotiation(
      id: _uniqueId(state, 'renew-${state.season}-${state.currentDate.millisecondsSinceEpoch}-$playerId'),
      playerId: playerId,
      kind: TransferNegotiationKind.contractRenewal,
      fromClubId: state.userClubId,
      toClubId: state.userClubId,
      fee: 0,
      salary: proposedSalary,
      contractYears: years.clamp(1, 5).toInt(),
      signingBonus: signingBonus,
      installments: 1,
      startedAt: state.currentDate,
      nextActionDate: state.currentDate.add(const Duration(days: 1)),
      status: TransferNegotiationStatus.waiting,
      message: 'Proposta de renovação enviada ao jogador e ao seu representante.',
    );
  }

  static bool canLoanPlayer(CareerState state, Player player, Club? seller) {
    if (seller == null || player.loan != null || state.preContractPlayerIds.contains(player.id) ||
        player.contract.endSeason < state.season ||
        seller.squad.length <= TransferEngine.minimumSquadSize) {
      return false;
    }
    if (player.availableForLoan) return true;
    if (seller.id == state.userClubId) return false;
    return CpuSellingEngine.assess(club: seller, player: player,
        season: state.season).sellable;
  }

  static bool _validLoanEnd(CareerState state, Player player, DateTime? end) =>
      end != null && end.isAfter(state.currentDate) &&
      !end.isAfter(DateTime(player.contract.endSeason, 12, 31)) &&
      !end.isAfter(DateTime(state.currentDate.year + 1, 12, 31));

  static String? _loanConstraint(CareerState state, TransferNegotiation negotiation,
      Club seller, Club buyer, Player player) {
    if (!canLoanPlayer(state, player, seller) ||
        !_validLoanEnd(state, player, negotiation.loanEndDate)) {
      return 'Atleta ou prazo de empréstimo indisponível.';
    }
    if (!hasSquadSpace(state, buyer)) {
      return 'O clube receptor atingiu o limite de elenco.';
    }
    if (negotiation.borrowerSalaryPercent < 0 ||
        negotiation.borrowerSalaryPercent > 100 || negotiation.fee < 0 ||
        negotiation.fee > 1000000000) {
      return 'Condições financeiras do empréstimo inválidas.';
    }
    final hasClause = negotiation.purchaseKind != LoanPurchaseKind.none;
    if ((!hasClause && negotiation.purchaseFee != 0) ||
        (hasClause && (negotiation.purchaseFee <= 0 ||
            negotiation.purchaseFee > 1000000000 || negotiation.salary <= 0))) {
      return 'Cláusula de compra inválida.';
    }
    if (hasClause && seller.id != state.userClubId &&
        negotiation.purchaseFee < player.marketValue) {
      return 'O clube de origem exige ao menos o valor de mercado pela cláusula.';
    }
    final share = player.salary * negotiation.borrowerSalaryPercent ~/ 100;
    final cash = availableCash(state, buyer.id, excludingNegotiationId: negotiation.id);
    final budget = buyer.transferBudget - reservedTransferBudget(state, buyer.id,
        excludingNegotiationId: negotiation.id);
    final commitment = negotiation.fee + negotiation.mandatoryPurchaseFee;
    final salaryBuffer = negotiation.mandatoryPurchaseFee > 0
        ? max(share, negotiation.salary) : share;
    final futureReserve = buyer.id != state.userClubId
        ? 3 * state.pendingPreContractPayroll(buyer.id) : 0;
    if (cash - futureReserve < commitment + salaryBuffer || budget < commitment) {
      return 'Caixa ou verba insuficiente para taxa, salário e obrigação de compra.';
    }
    if (buyer.id != state.userClubId && negotiation.mandatoryPurchaseFee > 0) {
      final spendable = buyer.copyWith(money: cash - futureReserve, transferBudget: budget);
      final viable = CpuSquadNeedsEngine.assess(buyer).any((need) =>
        need.matches(player) && CpuRecruitmentEngine.isUsefulUpgrade(player, need) &&
        CpuFinancialEngine.canAfford(buyer: spendable, need: need, player: player,
          fee: commitment, salary: negotiation.salary));
      if (!viable) return 'A CPU não pode assumir a compra obrigatória.';
    }
    return null;
  }

  static TransferNegotiation createLoanNegotiation({
    required CareerState state,
    required String playerId,
    required int fee,
    required int borrowerSalaryPercent,
    required DateTime endDate,
    LoanPurchaseKind purchaseKind = LoanPurchaseKind.none,
    int purchaseFee = 0,
  }) {
    _requireWindow(state);
    final located = _locatePlayer(state, playerId);
    final seller = located?.$2;
    final player = located?.$1;
    if (seller == null || player == null || seller.id == state.userClubId ||
        _hasOpenNegotiation(state, playerId)) {
      throw StateError('Jogador indisponível para nova negociação.');
    }
    final proposal = TransferNegotiation(
      id: _uniqueId(state, 'loan-${state.season}-${state.currentDate.millisecondsSinceEpoch}-$playerId'),
      playerId: playerId, fromClubId: seller.id, toClubId: state.userClubId,
      kind: TransferNegotiationKind.loan, fee: fee, salary: player.salary,
      borrowerSalaryPercent: borrowerSalaryPercent, loanEndDate: endDate,
      purchaseKind: purchaseKind, purchaseFee: purchaseFee,
      contractYears: 1, signingBonus: 0, installments: 1,
      startedAt: state.currentDate,
      nextActionDate: state.currentDate.add(const Duration(days: 1)),
      status: TransferNegotiationStatus.waiting,
      message: 'Proposta de empréstimo enviada ao clube de origem.',
    );
    final constraint = _loanConstraint(state, proposal, seller, state.userClub, player);
    if (constraint != null) throw StateError(constraint);
    return proposal;
  }

  static TransferNegotiation createIncomingOffer({
    required CareerState state,
    required String playerId,
    required String buyerClubId,
    required int fee,
    required int salary,
    required int years,
    TransferNegotiationKind kind = TransferNegotiationKind.permanentTransfer,
    DateTime? loanEndDate,
    int borrowerSalaryPercent = 100,
    LoanPurchaseKind purchaseKind = LoanPurchaseKind.none,
    int purchaseFee = 0,
  }) {
    _requireWindow(state);
    if (kind != TransferNegotiationKind.loan &&
        (purchaseKind != LoanPurchaseKind.none || purchaseFee != 0)) {
      throw StateError('Cláusula de compra é exclusiva de empréstimos.');
    }
    if (kind == TransferNegotiationKind.contractRenewal) {
      throw StateError('Renovações não são propostas de outro clube.');
    }
    final seller = state.userClub;
    final player = seller.squad.where((item) => item.id == playerId).firstOrNull;
    final buyer = state.clubs.where((item) => item.id == buyerClubId).firstOrNull;
    if (player == null || buyer == null || buyer.id == seller.id) {
      throw StateError('Os dados da proposta não estão mais disponíveis.');
    }
    if (player.loan != null) {
      throw StateError('O jogador está emprestado e não pode receber propostas.');
    }
    if (_hasOpenNegotiation(state, playerId)) {
      throw StateError('Já existe uma negociação ativa por esse jogador.');
    }
    if (kind == TransferNegotiationKind.loan && (fee < 0 || !player.availableForLoan)) {
      throw StateError('O jogador não está disponível para empréstimo.');
    }
    final proposal = TransferNegotiation(
      id: _uniqueId(state, 'incoming-${kind.name}-${state.season}-${state.currentDate.millisecondsSinceEpoch}-$playerId-$buyerClubId'),
      playerId: playerId,
      kind: kind,
      fromClubId: seller.id,
      toClubId: buyer.id,
      fee: fee.clamp(0, 1000000000).toInt(),
      borrowerSalaryPercent: borrowerSalaryPercent,
      purchaseKind: purchaseKind, purchaseFee: purchaseFee,
      salary: kind == TransferNegotiationKind.loan ? player.salary : salary.clamp(1, 100000000).toInt(),
      contractYears: kind == TransferNegotiationKind.loan
          ? 1
          : years.clamp(1, 5).toInt(),
      signingBonus: kind == TransferNegotiationKind.loan ? 0 :
          ContractEngine.signingPackage(salary.clamp(1, 100000000).toInt()),
      installments: 1,
      startedAt: state.currentDate,
      nextActionDate: state.currentDate.add(const Duration(days: 5)),
      status: TransferNegotiationStatus.received,
      message: kind == TransferNegotiationKind.loan
          ? '${buyer.name} quer receber ${player.displayName} por empréstimo até ${_dateLabel(loanEndDate ?? _defaultLoanEndDate(state.currentDate))}.'
          : '${buyer.name} enviou uma proposta por ${player.displayName}.',
      loanEndDate: kind == TransferNegotiationKind.loan
          ? (loanEndDate ?? _defaultLoanEndDate(state.currentDate))
          : null,
    );
    if (kind == TransferNegotiationKind.loan) {
      final constraint = _loanConstraint(state, proposal, seller, buyer, player);
      if (constraint != null) throw StateError(constraint);
    }
    return proposal;
  }

  static CareerState reviseNegotiation({
    required CareerState state,
    required String negotiationId,
    required int fee,
    required int salary,
    required int years,
    required int signingBonus,
    required int installments,
  }) {
    final negotiation = state.transferNegotiations
        .where((item) => item.id == negotiationId)
        .firstOrNull;
    if (negotiation == null || !negotiation.status.isOpen) {
      throw StateError('Negociação indisponível.');
    }
    final invalid = invalidNegotiationReason(state, negotiation);
    if (invalid != null) throw StateError(invalid);
    if (negotiation.kind == TransferNegotiationKind.loan) {
      throw StateError('A proposta de empréstimo não possui valores para revisar.');
    }
    final incoming = negotiation.fromClubId == state.userClubId &&
        negotiation.kind == TransferNegotiationKind.permanentTransfer;
    final proposedSalary = incoming ? negotiation.salary : max(1, salary);
    final revised = negotiation.copyWith(
      fee: negotiation.kind == TransferNegotiationKind.contractRenewal ||
              negotiation.fromClubId == null
          ? 0
          : max(0, fee),
      salary: proposedSalary,
      contractYears: incoming ? negotiation.contractYears : years.clamp(1, 5).toInt(),
      signingBonus: incoming ? negotiation.signingBonus : negotiation.kind == TransferNegotiationKind.contractRenewal
          ? proposedSalary * 2
          : max(0, signingBonus),
      installments: incoming ? negotiation.installments : negotiation.kind == TransferNegotiationKind.contractRenewal ||
              negotiation.fromClubId == null
          ? 1
          : installments.clamp(1, 4).toInt(),
      status: TransferNegotiationStatus.waiting,
      nextActionDate: state.currentDate.add(const Duration(days: 1)),
      message: 'Nova proposta enviada. Aguarde a resposta.',
      clearCounterFee: true,
      clearCounterSalary: true,
    );
    if (revised.kind == TransferNegotiationKind.contractRenewal) {
      _ensureUserCanAffordRenewalBonus(
        state: state,
        signingBonus: revised.signingBonus,
        excludingNegotiationId: negotiation.id,
      );
    } else {
      _ensureUserCanAffordTransferProposal(
        state: state,
        toClubId: revised.toClubId,
        fee: revised.fee,
        signingBonus: revised.signingBonus,
        excludingNegotiationId: negotiation.id,
      );
    }
    return state.copyWith(
      transferNegotiations: state.transferNegotiations
          .map((item) => item.id == negotiationId ? revised : item)
          .toList(growable: false),
    );
  }

  static CareerState acceptReceivedNegotiation(
    CareerState state,
    String negotiationId,
  ) {
    return _updateNegotiation(
      state,
      negotiationId,
      (negotiation) {
        if (negotiation.status != TransferNegotiationStatus.received) {
          throw StateError('Esta proposta não está aguardando sua resposta.');
        }
        final invalid = invalidNegotiationReason(state, negotiation);
        if (invalid != null) throw StateError(invalid);
        if (negotiation.kind == TransferNegotiationKind.permanentTransfer) {
          final constraint = purchaseConstraint(state, negotiation);
          if (constraint != null) throw StateError(constraint);
        } else if (negotiation.kind == TransferNegotiationKind.loan) {
          final seller = state.clubs.firstWhere((club) => club.id == negotiation.fromClubId);
          final buyer = state.clubs.firstWhere((club) => club.id == negotiation.toClubId);
          final player = seller.squad.firstWhere((item) => item.id == negotiation.playerId);
          final constraint = _loanConstraint(state, negotiation, seller, buyer, player);
          if (constraint != null) throw StateError(constraint);
        }
        return negotiation.copyWith(
          status: TransferNegotiationStatus.accepted,
          nextActionDate: state.currentDate.add(const Duration(days: responseValidityDays)),
          message: negotiation.kind == TransferNegotiationKind.loan
              ? 'Você aceitou as bases do empréstimo. Confirme a conclusão para liberar o atleta.'
              : 'Você aceitou as bases da proposta. Confirme a conclusão para efetivar o acordo.',
        );
      },
    );
  }

  static CareerState rejectReceivedNegotiation(
    CareerState state,
    String negotiationId,
  ) {
    return _updateNegotiation(
      state,
      negotiationId,
      (negotiation) {
        if (!negotiation.status.isOpen) {
          throw StateError('Esta negociação já foi encerrada.');
        }
        return negotiation.copyWith(
          status: TransferNegotiationStatus.rejected,
          nextActionDate: state.currentDate,
          message: 'Proposta recusada pelo clube.',
        );
      },
    );
  }

  static CareerState closeNegotiation(CareerState state, String negotiationId) {
    return state.copyWith(
      transferNegotiations: state.transferNegotiations
          .map(
            (item) => item.id == negotiationId && item.status.isOpen
                ? item.copyWith(
                    status: TransferNegotiationStatus.withdrawn,
                    message: 'Negociação encerrada pelo clube.',
                  )
                : item,
          )
          .toList(growable: false),
    );
  }

  static CareerState markCompleted(CareerState state, String negotiationId) =>
      state.copyWith(
        transferNegotiations: state.transferNegotiations
            .map(
              (item) => item.id == negotiationId && item.status == TransferNegotiationStatus.accepted
                  ? item.copyWith(
                      status: TransferNegotiationStatus.completed,
                      completedAt: state.currentDate,
                      playerName: _findPlayer(state, item.playerId)?.displayName,
                      message: switch (item.kind) {
                        TransferNegotiationKind.permanentTransfer =>
                          'Transferência concluída.',
                        TransferNegotiationKind.contractRenewal =>
                          'Renovação contratual concluída.',
                        TransferNegotiationKind.loan =>
                          'Empréstimo concluído.',
                      },
                    )
                  : item,
            )
            .toList(growable: false),
      );

  static int upfrontAmount(int totalFee, int installments) {
    if (totalFee <= 0) return 0;
    final count = installments.clamp(1, 4).toInt();
    final base = totalFee ~/ count;
    final remainder = totalFee % count;
    return base + (remainder > 0 ? 1 : 0);
  }

  static List<TransferInstallmentPayment> buildFutureInstallments(
    TransferNegotiation negotiation,
    DateTime signedAt,
  ) {
    if (negotiation.fromClubId == null ||
        negotiation.fee <= 0 ||
        negotiation.installments <= 1) {
      return const [];
    }
    final count = negotiation.installments.clamp(1, 4).toInt();
    final base = negotiation.fee ~/ count;
    final remainder = negotiation.fee % count;
    final payments = <TransferInstallmentPayment>[];
    for (var index = 1; index < count; index++) {
      final amount = base + (index < remainder ? 1 : 0);
      if (amount <= 0) {
        continue;
      }
      payments.add(
        TransferInstallmentPayment(
          id: 'installment-${negotiation.id}-$index',
          negotiationId: negotiation.id,
          playerId: negotiation.playerId,
          fromClubId: negotiation.toClubId,
          toClubId: negotiation.fromClubId,
          amount: amount,
          dueDate: signedAt.add(Duration(days: 30 * index)),
        ),
      );
    }
    return payments;
  }

  static CareerState completeLoan(CareerState state, String negotiationId) {
    final negotiation = state.transferNegotiations
        .where((item) => item.id == negotiationId)
        .firstOrNull;
    if (negotiation == null ||
        negotiation.kind != TransferNegotiationKind.loan ||
        negotiation.status != TransferNegotiationStatus.accepted) {
      throw StateError('O empréstimo ainda não está pronto para conclusão.');
    }
    final invalid = invalidNegotiationReason(state, negotiation);
    if (invalid != null) throw StateError(invalid);
    final seller = state.clubs
        .where((club) => club.id == negotiation.fromClubId)
        .firstOrNull;
    final buyer = state.clubs
        .where((club) => club.id == negotiation.toClubId)
        .firstOrNull;
    final player = seller?.squad
        .where((item) => item.id == negotiation.playerId)
        .firstOrNull;
    final endDate = negotiation.loanEndDate;
    if (seller == null || buyer == null || player == null || endDate == null) {
      throw StateError('Os dados do empréstimo não estão mais disponíveis.');
    }
    final constraint = _loanConstraint(state, negotiation, seller, buyer, player);
    if (constraint != null) throw StateError(constraint);
    final fee = negotiation.fee;
    final moved = player.copyWith(
      clubId: buyer.id,
      listed: false,
      availableForLoan: false,
      loan: PlayerLoan(parentClubId: seller.id, endsAt: endDate,
          borrowerSalaryPercent: negotiation.borrowerSalaryPercent,
          purchaseKind: negotiation.purchaseKind,
          purchaseFee: negotiation.purchaseFee,
          purchaseSalary: negotiation.purchaseKind == LoanPurchaseKind.none ? 0 : negotiation.salary,
          negotiationId: negotiation.id),
    );
    final updatedSeller = seller.copyWith(
      money: seller.money + fee,
      transferBudget: seller.transferBudget + fee,
      squad: seller.squad.where((item) => item.id != player.id).toList(),
    );
    final updatedBuyer = buyer.copyWith(
      money: buyer.money - fee,
      transferBudget: buyer.transferBudget - fee - negotiation.mandatoryPurchaseFee,
      squad: [...buyer.squad.where((item) => item.id != player.id), moved],
    );
    final clubs = state.clubs
        .map((club) {
          if (club.id == seller.id) return updatedSeller;
          if (club.id == buyer.id) return updatedBuyer;
          return club;
        })
        .toList(growable: false);
    var starters = state.starterIds;
    if (seller.id == state.userClubId && starters.contains(player.id)) {
      starters = LineupEngine.autoSelect(updatedSeller.squad, state.formation);
    } else if (buyer.id == state.userClubId && starters.length < 11) {
      starters = LineupEngine.autoSelect(updatedBuyer.squad, state.formation);
    }
    final finances = [...state.finances];
    if (fee > 0 && (seller.id == state.userClubId || buyer.id == state.userClubId)) {
      final selling = seller.id == state.userClubId;
      finances.add(FinanceTransaction(
        id: 'loan-fee-${negotiation.id}', season: state.season,
        round: state.currentRound, createdAt: state.currentDate,
        kind: selling ? FinanceKind.playerSale : FinanceKind.playerPurchase,
        description: 'Taxa de empréstimo — ${player.displayName}',
        amount: selling ? fee : -fee,
      ));
    }
    final payments = [...state.transferInstallments];
    if (negotiation.mandatoryPurchaseFee > 0) {
      payments.add(TransferInstallmentPayment(
        id: 'loan-purchase-${negotiation.id}', negotiationId: negotiation.id,
        playerId: player.id, fromClubId: buyer.id, toClubId: seller.id,
        amount: negotiation.mandatoryPurchaseFee, dueDate: endDate,
      ));
    }
    return markCompleted(state.copyWith(clubs: clubs, starterIds: starters,
        finances: finances, transferInstallments: payments), negotiation.id);
  }

  static MarketCareerAdvance advanceDay(CareerState state) {
    final events = <CareerEvent>[];
    final reports = state.scoutingReports.map((report) {
      if (report.level == ScoutingLevel.complete ||
          !_isBefore(report.updatedAt, state.currentDate) ||
          _findPlayer(state, report.playerId) == null) {
        return report;
      }
      final days = report.daysObserved + 1;
      final level = days >= 4
          ? ScoutingLevel.complete
          : days >= 2
              ? ScoutingLevel.observed
              : ScoutingLevel.initial;
      if (level != report.level) {
        final player = _findPlayer(state, report.playerId);
        if (player != null) {
          events.add(
            CareerEvent(
              id: 'scout-${state.currentDate.year}-${state.currentDate.month}-${state.currentDate.day}-${player.id}-${level.name}',
              date: state.currentDate,
              type: CareerEventType.info,
              title: level == ScoutingLevel.complete
                  ? 'Relatório completo disponível'
                  : 'Observação atualizada',
              message:
                  '${player.displayName}: ${level.label.toLowerCase()} disponível na Central de Mercado.',
              playerId: player.id,
              clubId: player.clubId,
            ),
          );
        }
      }
      return report.copyWith(
        level: level,
        daysObserved: days,
        updatedAt: state.currentDate,
      );
    }).toList(growable: false);

    final negotiations = <TransferNegotiation>[];
    for (final negotiation in state.transferNegotiations) {
      var updated = negotiation;
      var changed = false;
      final invalid = negotiation.status.isOpen
          ? invalidNegotiationReason(state, negotiation) : null;
      if (invalid != null) {
        updated = negotiation.copyWith(
          status: TransferNegotiationStatus.withdrawn,
          message: invalid,
          nextActionDate: state.currentDate,
        );
        changed = true;
      } else if (negotiation.status == TransferNegotiationStatus.waiting &&
          !negotiation.nextActionDate.isAfter(state.currentDate)) {
        updated = _evaluateWaitingNegotiation(state, negotiation);
        if (updated.status == TransferNegotiationStatus.accepted ||
            updated.status == TransferNegotiationStatus.countered) {
          updated = updated.copyWith(nextActionDate:
              state.currentDate.add(const Duration(days: responseValidityDays)));
        }
        changed = updated.status != negotiation.status ||
            updated.message != negotiation.message;
      }
      negotiations.add(updated);
      if (changed) {
        final player = _findPlayer(state, negotiation.playerId);
        events.add(
          CareerEvent(
            id: 'neg-response-${updated.id}-${state.currentDate.year}-${state.currentDate.month}-${state.currentDate.day}',
            date: state.currentDate,
            type: CareerEventType.info,
            title: _eventTitleFor(updated.status),
            message: '${player?.displayName ?? 'Negociação'}: ${updated.message}',
            playerId: updated.playerId,
            clubId: updated.fromClubId ?? updated.toClubId,
            negotiationId: updated.id,
          ),
        );
      }
    }

    final updated = state.copyWith(
      scoutingReports: reports,
      transferNegotiations: negotiations,
    );
    final settlement = _settleDueInstallments(updated);
    events.addAll(settlement.events);
    final loanReturns = _returnDueLoans(settlement.state);
    events.addAll(loanReturns.events);
    return MarketCareerAdvance(
      state: loanReturns.state,
      events: events,
    );
  }

  static MarketCareerAdvance _settleDueInstallments(CareerState state) {
    final unique = TransferInstallmentPayment.uniquePayments(
      state.transferInstallments,
    );
    if (unique.length != state.transferInstallments.length) {
      state = state.copyWith(transferInstallments: unique);
    }
    final due = unique
        .where((item) => item.isValid && !item.paid &&
            !item.dueDate.isAfter(state.currentDate))
        .toList()
      ..sort((a, b) {
        final date = a.dueDate.compareTo(b.dueDate);
        return date != 0 ? date : a.id.compareTo(b.id);
      });
    if (due.isEmpty) {
      return MarketCareerAdvance(state: state, events: const []);
    }

    var clubs = state.clubs;
    final finances = [...state.finances];
    final events = <CareerEvent>[];
    final paidIds = <String>{};
    for (final payment in due) {
      final buyerIndex = clubs.indexWhere((club) => club.id == payment.fromClubId);
      final sellerIndex = payment.toClubId == null
          ? -1
          : clubs.indexWhere((club) => club.id == payment.toClubId);
      if (buyerIndex < 0 || (payment.toClubId != null && sellerIndex < 0)) {
        _addInstallmentPendingEvent(
          events,
          state: state,
          payment: payment,
          reason: 'um dos clubes envolvidos não está mais disponível',
        );
        continue;
      }
      final buyer = clubs[buyerIndex];
      if (buyer.money < payment.amount) {
        _addInstallmentPendingEvent(
          events,
          state: state,
          payment: payment,
          reason: '${buyer.name} não possui caixa suficiente',
        );
        continue;
      }
      final nextBuyer = buyer.copyWith(money: buyer.money - payment.amount);
      final buyerUpdated = [...clubs];
      buyerUpdated[buyerIndex] = nextBuyer;
      clubs = buyerUpdated;

      if (sellerIndex >= 0) {
        final seller = clubs[sellerIndex];
        final nextSeller = seller.copyWith(
          money: seller.money + payment.amount,
          transferBudget: seller.transferBudget + payment.amount,
        );
        final sellerUpdated = [...clubs];
        sellerUpdated[sellerIndex] = nextSeller;
        clubs = sellerUpdated;
      }
      paidIds.add(payment.id);
      if (payment.fromClubId == state.userClubId) {
        finances.add(
          FinanceTransaction(
            id: '${payment.id}-${state.currentDate.millisecondsSinceEpoch}',
            season: state.currentDate.year,
            round: state.currentRound,
            kind: FinanceKind.playerPurchase,
            description: 'Parcela de transferência',
            amount: -payment.amount,
            createdAt: state.currentDate,
          ),
        );
      } else if (payment.toClubId == state.userClubId) {
        finances.add(
          FinanceTransaction(
            id: '${payment.id}-${state.currentDate.millisecondsSinceEpoch}',
            season: state.currentDate.year,
            round: state.currentRound,
            kind: FinanceKind.playerSale,
            description: 'Parcela da venda de jogador',
            amount: payment.amount,
            createdAt: state.currentDate,
          ),
        );
      }
      final player = _findPlayer(state, payment.playerId);
      if (payment.fromClubId == state.userClubId ||
          payment.toClubId == state.userClubId) {
        final userSold = payment.toClubId == state.userClubId;
        events.add(
          CareerEvent(
            id: 'paid-${payment.id}',
            date: state.currentDate,
            type: CareerEventType.info,
            title: userSold
                ? 'Parcela de venda recebida'
                : 'Parcela de transferência paga',
            message:
                '${player?.displayName ?? 'Contratação'}: ${userSold ? 'recebimento' : 'pagamento'} de R\$ ${payment.amount} liquidado conforme o acordo.',
            playerId: payment.playerId,
            clubId: payment.toClubId,
            amount: payment.amount,
            negotiationId: payment.negotiationId,
          ),
        );
      }
    }
    if (paidIds.isEmpty) {
      return MarketCareerAdvance(state: state, events: events);
    }
    final payments = state.transferInstallments
        .map((item) => paidIds.contains(item.id)
            ? item.copyWith(paid: true, paidAt: state.currentDate)
            : item)
        .toList(growable: false);
    return MarketCareerAdvance(
      state: state.copyWith(
        clubs: clubs,
        finances: finances,
        transferInstallments: payments,
      ),
      events: events,
    );
  }

  static bool _hasOpenNegotiation(CareerState state, String playerId) =>
      state.preContractPlayerIds.contains(playerId) || state.transferNegotiations.any(
        (item) => item.playerId == playerId && item.status.isOpen,
      );

  static void _ensureUserCanAffordTransferProposal({
    required CareerState state,
    required String toClubId,
    required int fee,
    required int signingBonus,
    String? excludingNegotiationId,
  }) {
    if (toClubId != state.userClubId) return;
    final club = state.userClub;
    final committedBudget = reservedTransferBudget(state, club.id,
        excludingNegotiationId: excludingNegotiationId);
    if (club.transferBudget < committedBudget + fee) {
      throw StateError(
        'Orçamento de transferências insuficiente considerando as propostas já em andamento.',
      );
    }
    final committedCash = reservedCash(
      state, state.userClubId,
      excludingNegotiationId: excludingNegotiationId,
    );
    if (club.money < committedCash + fee + signingBonus) {
      throw StateError(
        'Caixa insuficiente considerando o valor total, as luvas e as parcelas pendentes.',
      );
    }
  }

  static void _ensureUserCanAffordRenewalBonus({
    required CareerState state,
    required int signingBonus,
    String? excludingNegotiationId,
  }) {
    final committed = reservedCash(
      state, state.userClubId,
      excludingNegotiationId: excludingNegotiationId,
    );
    if (state.userClub.money < committed + signingBonus) {
      throw StateError(
        'Caixa insuficiente para as luvas desta renovação considerando negociações em andamento.',
      );
    }
  }

  static int reservedTransferBudget(CareerState state, String clubId, {
    String? excludingNegotiationId,
  }) => state.transferNegotiations.where((item) =>
      item.id != excludingNegotiationId && item.status.isOpen &&
      item.kind != TransferNegotiationKind.contractRenewal &&
      item.toClubId == clubId).fold<int>(0, (total, item) => total + item.fee + item.mandatoryPurchaseFee);

  /// Dívidas existentes mais o valor integral de propostas abertas, sem
  /// antecipar receitas futuras nem contar a negociação sendo concluída duas vezes.
  static int reservedCash(
    CareerState state,
    String clubId, {
    String? excludingNegotiationId,
  }) =>
      TransferInstallmentPayment.uniquePayments(state.transferInstallments)
          .where((item) => item.isValid && !item.paid && item.fromClubId == clubId)
          .fold<int>(0, (total, item) => total + item.amount) +
      state.transferNegotiations
          .where((item) => item.id != excludingNegotiationId &&
              item.status.isOpen && item.toClubId == clubId)
          .fold<int>(0, (total, item) => total + _cashCommitmentFor(item));

  static int availableCash(CareerState state, String clubId, {
    String? excludingNegotiationId,
  }) => state.clubs.firstWhere((club) => club.id == clubId).money -
      reservedCash(state, clubId, excludingNegotiationId: excludingNegotiationId);

  /// Reduce transfer authorizations to cash still available after commitments.
  /// Open proposals already included in the budget retain their reserved share.
  /// This never increases an authorization or changes cash or obligations.
  static CareerState reconcileTransferBudgets(CareerState state) {
    var changed = false;
    final clubs = state.clubs.map((club) {
      final current = max(0, club.transferBudget);
      final committed = min(current, reservedTransferBudget(state, club.id));
      final free = max(0, club.money - reservedCash(state, club.id));
      final limit = min(current, free + committed);
      if (limit == club.transferBudget) return club;
      changed = true;
      return club.copyWith(transferBudget: limit);
    }).toList(growable: false);
    return changed ? state.copyWith(clubs: clubs) : state;
  }

  static int _cashCommitmentFor(TransferNegotiation negotiation) =>
      switch (negotiation.kind) {
        TransferNegotiationKind.permanentTransfer =>
          negotiation.fee + negotiation.signingBonus,
        TransferNegotiationKind.contractRenewal => negotiation.signingBonus,
        TransferNegotiationKind.loan => negotiation.fee + negotiation.mandatoryPurchaseFee,
      };

  static void _addInstallmentPendingEvent(
    List<CareerEvent> events, {
    required CareerState state,
    required TransferInstallmentPayment payment,
    required String reason,
  }) {
    if (payment.fromClubId != state.userClubId &&
        payment.toClubId != state.userClubId) {
      return;
    }
    final id = 'installment-pending-${payment.id}';
    if (state.news.any((event) => event.id == id) ||
        events.any((event) => event.id == id)) {
      return;
    }
    final player = _findPlayer(state, payment.playerId);
    events.add(
      CareerEvent(
        id: id,
        date: state.currentDate,
        type: CareerEventType.info,
        title: 'Parcela de transferência pendente',
        message:
            '${player?.displayName ?? 'A transferência'}: parcela de R\$ ${payment.amount} permanece pendente porque $reason.',
        playerId: payment.playerId,
        clubId: payment.toClubId ?? payment.fromClubId,
        amount: payment.amount,
        negotiationId: payment.negotiationId,
      ),
    );
  }

  static CareerState _updateNegotiation(
    CareerState state,
    String negotiationId,
    TransferNegotiation Function(TransferNegotiation negotiation) update,
  ) {
    var found = false;
    final negotiations = state.transferNegotiations.map((item) {
      if (item.id != negotiationId) return item;
      found = true;
      return update(item);
    }).toList(growable: false);
    if (!found) {
      throw StateError('Negociação não encontrada.');
    }
    return state.copyWith(transferNegotiations: negotiations);
  }

  static TransferNegotiation _evaluateWaitingNegotiation(
    CareerState state,
    TransferNegotiation negotiation,
  ) {
    switch (negotiation.kind) {
      case TransferNegotiationKind.contractRenewal:
        final location = userContractPlayerLocation(state, negotiation.playerId);
        if (location == null) {
          return negotiation.copyWith(
            status: TransferNegotiationStatus.withdrawn,
            message: 'O contrato não pertence mais ao seu clube.',
          );
        }
        final player = location.player;
        final result = ContractEngine.negotiate(
          player: player,
          proposal: ContractProposal(
            salary: negotiation.salary,
            years: negotiation.contractYears,
          ),
          season: state.season,
          clubMoney: availableCash(state, state.userClubId,
              excludingNegotiationId: negotiation.id),
        );
        if (result.accepted) {
          return negotiation.copyWith(
            status: TransferNegotiationStatus.accepted,
            message:
                'O jogador aceitou as bases. Confirme a conclusão para registrar o novo contrato.',
            clearCounterFee: true,
            clearCounterSalary: true,
          );
        }
        if (result.requiredSalary != null) {
          return negotiation.copyWith(
            status: TransferNegotiationStatus.countered,
            counterSalary: result.requiredSalary,
            message:
                'O jogador pediu ${result.requiredSalary} por mês para aceitar a renovação.',
            clearCounterFee: true,
          );
        }
        return negotiation.copyWith(
          status: TransferNegotiationStatus.rejected,
          message: result.message,
          clearCounterFee: true,
          clearCounterSalary: true,
        );

      case TransferNegotiationKind.loan:
        final seller = state.clubs
            .where((club) => club.id == negotiation.fromClubId)
            .firstOrNull;
        final buyer = state.clubs
            .where((club) => club.id == negotiation.toClubId)
            .firstOrNull;
        final player = seller?.squad
            .where((item) => item.id == negotiation.playerId)
            .firstOrNull;
        if (seller == null || buyer == null || player == null) {
          return negotiation.copyWith(
            status: TransferNegotiationStatus.withdrawn,
            message: 'Os dados do empréstimo não estão mais disponíveis.',
          );
        }
        final constraint = _loanConstraint(state, negotiation, seller, buyer, player);
        if (constraint != null) {
          return negotiation.copyWith(status: TransferNegotiationStatus.rejected,
              message: constraint);
        }
        // A CPU não cede gratuitamente e ainda paga toda a remuneração.
        if (seller.id != state.userClubId && negotiation.borrowerSalaryPercent < 50 &&
            negotiation.fee < player.salary * 2) {
          return negotiation.copyWith(status: TransferNegotiationStatus.rejected,
              message: 'O clube exige ao menos 50% do salário ou uma taxa maior.');
        }
        return negotiation.copyWith(
          status: TransferNegotiationStatus.accepted,
          message:
              'O clube aceitou o empréstimo. Confirme a conclusão para liberar o atleta até ${_dateLabel(negotiation.loanEndDate!)}.',
        );

      case TransferNegotiationKind.permanentTransfer:
        final located = _locatePlayer(state, negotiation.playerId);
        final player = located?.$1;
        final seller = negotiation.fromClubId == null
            ? null
            : state.clubs
                .where((club) => club.id == negotiation.fromClubId)
                .firstOrNull;
        final buyer = state.clubs
            .where((club) => club.id == negotiation.toClubId)
            .firstOrNull;
        if (player == null ||
            buyer == null ||
            (negotiation.fromClubId != null && seller == null) ||
            (seller != null && located?.$2?.id != seller.id)) {
          return negotiation.copyWith(
            status: TransferNegotiationStatus.withdrawn,
            message: 'Os dados da transferência não estão mais disponíveis.',
          );
        }
        final upfront = upfrontAmount(negotiation.fee, negotiation.installments);
        final constraint = purchaseConstraint(state, negotiation);
        if (constraint != null) {
          return negotiation.copyWith(
            status: TransferNegotiationStatus.rejected,
            message: constraint,
            clearCounterFee: true,
            clearCounterSalary: true,
          );
        }
        final decision = TransferEngine.evaluate(
          player: player,
          buyer: buyer,
          seller: seller,
          fee: negotiation.fee,
          salary: negotiation.salary,
          years: negotiation.contractYears,
          requireSellerMinimum: seller?.id != state.userClubId,
          upfrontFee: upfront,
          signingBonus: negotiation.signingBonus,
        );
        if (decision.accepted) {
          final sentByUser = negotiation.toClubId == state.userClubId;
          return negotiation.copyWith(
            status: TransferNegotiationStatus.accepted,
            message: sentByUser
                ? 'As bases foram aceitas. Confirme a conclusão para registrar a contratação.'
                : 'As bases foram aceitas. Confirme a conclusão para registrar a venda.',
            clearCounterFee: true,
            clearCounterSalary: true,
          );
        }
        if (decision.counterOffer != null) {
          return negotiation.copyWith(
            status: TransferNegotiationStatus.countered,
            counterFee: decision.counterOffer,
            message:
                'O clube pediu uma contraproposta de pelo menos ${decision.counterOffer}.',
            clearCounterSalary: true,
          );
        }
        return negotiation.copyWith(
          status: TransferNegotiationStatus.rejected,
          message: decision.reason,
          clearCounterFee: true,
          clearCounterSalary: true,
        );
    }
  }

  static Player _purchasedLoanPlayer(Player player, DateTime date) => player.copyWith(
    clearLoan: true, listed: false, availableForLoan: false,
    contract: ContractEngine.signedContract(player: player, salary: player.loan!.purchaseSalary,
        endSeason: date.year + 2, package: 0),
  );

  /// A opção é um direito, não uma dívida. Seu exercício é explícito e
  /// exige caixa e verba livres; o atleta já ocupa uma vaga no receptor.
  static CareerState exerciseLoanOption(CareerState state, String playerId) =>
      _exerciseLoanOptionFor(state, state.userClubId, playerId);

  static CareerState _exerciseLoanOptionFor(CareerState state, String borrowerId,
      String playerId, {bool atMaturity = false}) {
    final borrower = state.clubs.firstWhere((club) => club.id == borrowerId);
    final player = borrower.squad.where((item) => item.id == playerId).firstOrNull;
    final loan = player?.loan;
    if (player == null || loan == null || !loan.hasPurchaseClause ||
        loan.purchaseKind != LoanPurchaseKind.option ||
        (loan.isDueOn(state.currentDate) && !atMaturity)) {
      throw StateError('Opção de compra indisponível ou vencida.');
    }
    final parent = state.clubs.where((club) => club.id == loan.parentClubId).firstOrNull;
    if (parent == null || parent.id == borrower.id ||
        player.contract.endSeason < state.season) {
      throw StateError('Vínculo contratual inválido.');
    }
    final fee = loan.purchaseFee;
    final paymentId = 'loan-purchase-${loan.negotiationId}';
    if (state.transferInstallments.any((item) => item.id == paymentId)) {
      throw StateError('Esta cláusula já foi registrada.');
    }
    final futureReserve = borrower.id == state.userClubId
        ? 0 : 3 * state.pendingPreContractPayroll(borrower.id);
    if (availableCash(state, borrower.id) - futureReserve < fee + loan.purchaseSalary ||
        borrower.transferBudget - reservedTransferBudget(state, borrower.id) < fee) {
      throw StateError('Caixa ou verba insuficiente para exercer a opção de compra.');
    }
    final converted = _purchasedLoanPlayer(player, state.currentDate);
    final clubs = state.clubs.map((club) {
      if (club.id == borrower.id) {
        return club.copyWith(
          money: club.money - fee, transferBudget: club.transferBudget - fee,
          squad: club.squad.map((item) => item.id == playerId ? converted : item).toList(),
        );
      }
      if (club.id == parent.id) {
        return club.copyWith(
          money: club.money + fee, transferBudget: club.transferBudget + fee,
        );
      }
      return club;
    }).toList();
    return state.copyWith(clubs: clubs, transferInstallments: [
      ...state.transferInstallments,
      TransferInstallmentPayment(id: paymentId, negotiationId: loan.negotiationId,
        playerId: playerId, fromClubId: borrower.id, toClubId: parent.id,
        amount: fee, dueDate: state.currentDate, paid: true, paidAt: state.currentDate),
    ], finances: [
      ...state.finances,
      if (borrower.id == state.userClubId || parent.id == state.userClubId)
        FinanceTransaction(id: paymentId, season: state.currentDate.year, round: state.currentRound,
          createdAt: state.currentDate,
          kind: borrower.id == state.userClubId ? FinanceKind.playerPurchase : FinanceKind.playerSale,
          description: 'Opção de compra — ${player.displayName}',
          amount: borrower.id == state.userClubId ? -fee : fee),
    ]);
  }

  static MarketCareerAdvance _returnDueLoans(CareerState state) {
    final originalClubs = state.clubs;
    var clubs = state.clubs;
    final events = <CareerEvent>[];
    var starters = state.starterIds;
    var userLostStarter = false;
    var userReceivedPlayer = false;

    for (final borrowerSnapshot in state.clubs) {
      for (final playerSnapshot in borrowerSnapshot.squad) {
        final loan = playerSnapshot.loan;
        if (loan == null || !loan.isDueOn(state.currentDate)) continue;
        final borrowerIndex = clubs.indexWhere(
          (club) => club.id == borrowerSnapshot.id,
        );
        final parentIndex = clubs.indexWhere(
          (club) => club.id == loan.parentClubId,
        );
        if (borrowerIndex < 0 || parentIndex < 0 || borrowerIndex == parentIndex) {
          continue;
        }
        final borrower = clubs[borrowerIndex];
        final player = borrower.squad
            .where((item) => item.id == playerSnapshot.id)
            .firstOrNull;
        if (player == null || player.loan == null) continue;
        final parent = clubs[parentIndex];
        // A obrigação já foi registrada como dívida na assinatura. Mesmo se
        // o caixa não permitir liquidá-la na data, o vínculo é definitivo e a
        // parcela continua pendente no financeiro até ser quitada.
        if (loan.hasPurchaseClause && loan.purchaseKind == LoanPurchaseKind.obligation) {
          final converted = _purchasedLoanPlayer(player, state.currentDate);
          final updated = [...clubs];
          updated[borrowerIndex] = borrower.copyWith(squad: borrower.squad
              .map((item) => item.id == player.id ? converted : item).toList());
          clubs = updated;
          if (borrower.id == state.userClubId || parent.id == state.userClubId) {
            events.add(CareerEvent(
              id: 'loan-converted-${loan.negotiationId}', date: state.currentDate,
              type: CareerEventType.info, title: 'Obrigação de compra concluída',
              message: '${player.displayName} passou definitivamente ao ${borrower.name}. Confira a liquidação no financeiro.',
              playerId: player.id, clubId: borrower.id, amount: loan.purchaseFee,
              negotiationId: loan.negotiationId,
            ));
          }
          continue;
        }
        // CPU decide no vencimento considerando a necessidade sem o atleta,
        // preço e caixa livre.
        if (loan.hasPurchaseClause && loan.purchaseKind == LoanPurchaseKind.option &&
            borrower.id != state.userClubId && loan.purchaseFee <= player.marketValue) {
          final working = state.copyWith(clubs: clubs);
          final currentBorrower = working.clubs.firstWhere((club) => club.id == borrower.id);
          final withoutPlayer = currentBorrower.copyWith(squad: currentBorrower.squad
              .where((item) => item.id != player.id).toList());
          final spendable = CpuFinancialEngine.spendableClub(withoutPlayer,
            reservedCash: reservedCash(working, borrower.id) +
                3 * working.pendingPreContractPayroll(borrower.id),
            reservedBudget: reservedTransferBudget(working, borrower.id));
          final useful = CpuSquadNeedsEngine.assess(withoutPlayer).any((need) =>
              need.matches(player) && CpuRecruitmentEngine.isUsefulUpgrade(player, need) &&
              CpuFinancialEngine.canAfford(buyer: spendable, need: need,
                player: player, fee: loan.purchaseFee, salary: loan.purchaseSalary));
          if (useful) {
            try {
              state = _exerciseLoanOptionFor(working, borrower.id, player.id, atMaturity: true);
              clubs = state.clubs;
              if (parent.id == state.userClubId) {
                events.add(CareerEvent(id: 'loan-converted-${loan.negotiationId}',
                  date: state.currentDate, type: CareerEventType.info,
                  title: 'Opção de compra exercida',
                  message: '${borrower.name} comprou ${player.displayName} em definitivo.',
                  playerId: player.id, clubId: borrower.id, amount: loan.purchaseFee,
                  negotiationId: loan.negotiationId));
              }
              continue;
            } on StateError {
              // Se as condições não forem satisfeitas, o empréstimo termina.
            }
          }
        }
        final returned = player.copyWith(
          clubId: parent.id,
          listed: false,
          availableForLoan: false,
          clearLoan: true,
        );
        final updatedBorrower = borrower.copyWith(
          squad: borrower.squad.where((item) => item.id != player.id).toList(),
        );
        final updatedParent = parent.copyWith(
          squad: [
            ...parent.squad.where((item) => item.id != player.id),
            returned,
          ],
        );
        final nextClubs = [...clubs];
        nextClubs[borrowerIndex] = updatedBorrower;
        nextClubs[parentIndex] = updatedParent;
        clubs = nextClubs;
        if (borrower.id == state.userClubId && starters.contains(player.id)) {
          userLostStarter = true;
        }
        if (parent.id == state.userClubId) userReceivedPlayer = true;
        if (borrower.id == state.userClubId || parent.id == state.userClubId) {
          events.add(
            CareerEvent(
              id: 'loan-return-${player.id}-${state.currentDate.year}-${state.currentDate.month}-${state.currentDate.day}',
              date: state.currentDate,
              type: CareerEventType.info,
              title: 'Empréstimo encerrado',
              message:
                  '${player.displayName} retornou ao ${parent.name} após o fim do empréstimo.',
              playerId: player.id,
              clubId: parent.id,
            ),
          );
        }
      }
    }

    if (identical(clubs, originalClubs)) {
      return MarketCareerAdvance(state: state, events: const []);
    }
    final userClub =
        clubs.where((club) => club.id == state.userClubId).firstOrNull;
    if (userClub != null &&
        (userLostStarter || (userReceivedPlayer && starters.length < 11))) {
      starters = LineupEngine.autoSelect(userClub.squad, state.formation);
    }
    return MarketCareerAdvance(
      state: state.copyWith(clubs: clubs, starterIds: starters),
      events: events,
    );
  }

  static DateTime _defaultLoanEndDate(DateTime currentDate) {
    final end = DateTime(currentDate.year, 12, 31);
    return end.isAfter(currentDate)
        ? end
        : DateTime(currentDate.year + 1, 6, 30);
  }

  static String _dateLabel(DateTime value) {
    const months = [
      'jan',
      'fev',
      'mar',
      'abr',
      'mai',
      'jun',
      'jul',
      'ago',
      'set',
      'out',
      'nov',
      'dez',
    ];
    return '${value.day.toString().padLeft(2, '0')}/${months[value.month - 1]}/${value.year}';
  }

  static String _eventTitleFor(TransferNegotiationStatus status) =>
      switch (status) {
        TransferNegotiationStatus.received => 'Nova proposta recebida',
        TransferNegotiationStatus.waiting => 'Negociação atualizada',
        TransferNegotiationStatus.countered => 'Contraproposta recebida',
        TransferNegotiationStatus.accepted => 'Acordo alcançado',
        TransferNegotiationStatus.rejected => 'Negociação recusada',
        TransferNegotiationStatus.completed => 'Negociação concluída',
        TransferNegotiationStatus.withdrawn => 'Negociação encerrada',
      };

  static Player? _findPlayer(CareerState state, String playerId) =>
      _locatePlayer(state, playerId)?.$1;

  static (Player, Club?)? _locatePlayer(CareerState state, String playerId) {
    for (final club in state.clubs) {
      final player = club.squad.where((item) => item.id == playerId).firstOrNull;
      if (player != null) return (player, club);
    }
    final free = state.freeAgents.where((item) => item.id == playerId).firstOrNull;
    if (free != null) return (free, null);
    return null;
  }

  static bool _isBefore(DateTime a, DateTime b) =>
      DateTime(a.year, a.month, a.day)
          .compareTo(DateTime(b.year, b.month, b.day)) <
      0;

  static int _stableSeed(String value) {
    var hash = 17;
    for (final code in value.codeUnits) {
      hash = 0x7fffffff & (hash * 31 + code);
    }
    return hash;
  }
}
