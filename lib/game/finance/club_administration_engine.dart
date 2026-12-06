import 'dart:math';

import '../../data/competition_catalog.dart';

import '../../domain/club/club.dart';
import '../../domain/finance/club_administration.dart';
import '../../domain/finance/finance.dart';
import '../../domain/finance/sponsorship.dart';
import '../../domain/season/career_state.dart';
import '../../domain/season/inbox_message.dart';
import '../season/inbox_engine.dart';
import '../stadium/stadium_engine.dart';
import '../transfer/market_career_engine.dart';
import 'sponsorship_engine.dart';

class ClubAdministrationResult {
  const ClubAdministrationResult({required this.state, required this.message});

  final CareerState state;
  final String message;
}

abstract final class ClubAdministrationEngine {
  static CareerState ensureInitialized(CareerState state) {
    var club = state.userClub;
    var administration = state.clubAdministration;
    final clubChanged = administration.budgetPlan.clubId.isNotEmpty &&
        administration.budgetPlan.clubId != state.userClubId;

    if (!administration.budgetPlan.isConfigured ||
        administration.budgetPlan.season != state.season ||
        administration.budgetPlan.clubId != state.userClubId) {
      administration = administration.copyWith(
        budgetPlan: _defaultBudgetPlan(club, state.season, state.primaryCompetitionId),
        sponsorshipProposals:
            clubChanged ? const [] : administration.sponsorshipProposals,
      );
    }

    if (club.sponsorships.isEmpty) {
      final legacyContracts = SponsorshipEngine.defaultContracts(
        club,
        season: state.season,
        competitionId: state.primaryCompetitionId,
      ).where((contract) => contract.type != SponsorshipType.stadium).toList();
      club = club.copyWith(sponsorships: legacyContracts);
    }

    final activeTypes = club.sponsorships
        .where((contract) => contract.isActiveIn(state.season))
        .map((contract) => contract.type)
        .toSet();
    final existingOfferTypes = administration.sponsorshipProposals
        .where((proposal) => proposal.offeredAt.year == state.season)
        .map((proposal) => proposal.type)
        .toSet();
    final additions = <SponsorshipProposal>[];
    for (final type in SponsorshipType.values) {
      if (activeTypes.contains(type) || existingOfferTypes.contains(type)) {
        continue;
      }
      additions.add(_proposalFor(state, club, type));
    }
    if (additions.isNotEmpty) {
      administration = administration.copyWith(
        sponsorshipProposals: [
          ...administration.sponsorshipProposals,
          ...additions,
        ],
      );
    }

    var next = state.copyWith(
      clubs: _replaceUserClub(state, club),
      clubAdministration: administration,
    );
    next = InboxEngine.appendMessages(
      next,
      additions.map(_messageForProposal).toList(growable: false),
    );
    return _syncNamingRights(next);
  }

  static ClubAdministrationResult allocateBudgets(
    CareerState state,
    Map<ClubDepartment, int> available,
  ) {
    final prepared = ensureInitialized(state);
    final normalized = {
      for (final department in ClubDepartment.values)
        department: max(0, available[department] ?? 0),
    };
    final total = normalized.values.fold<int>(0, (sum, value) => sum + value);
    // A verba de transferências é bruta: propostas abertas já pertencem
    // a essa verba. As demais obrigações não podem ser distribuídas novamente.
    final reservedBudget = MarketCareerEngine.reservedTransferBudget(
      prepared, prepared.userClubId,
    );
    final includedCommitments = min(reservedBudget,
        normalized[ClubDepartment.transfers] ?? 0);
    final limit = max(0, MarketCareerEngine.availableCash(
      prepared, prepared.userClubId,
    ) + includedCommitments);
    if (total > limit) {
      throw StateError(
        'A distribuição supera o caixa livre considerando os compromissos do clube.',
      );
    }
    final plan = ClubBudgetPlan(
      season: prepared.season,
      clubId: prepared.userClubId,
      available: normalized,
    );
    final club = prepared.userClub.copyWith(
      transferBudget: normalized[ClubDepartment.transfers] ?? 0,
    );
    return ClubAdministrationResult(
      state: prepared.copyWith(
        clubs: _replaceUserClub(prepared, club),
        clubAdministration:
            prepared.clubAdministration.copyWith(budgetPlan: plan),
      ),
      message: 'Orçamentos departamentais atualizados.',
    );
  }

  /// Aplica a política de início de exercício sem criar dinheiro nem cancelar
  /// propostas em aberto. A diretoria ainda pode redistribuir verbas depois.
  static CareerState applySeasonTransferLimits(CareerState state) {
    final clubs = state.clubs.map((club) {
      final economy = CompetitionCatalog.economyFor(
        state.nationalLeagueIdForClub(club.id),
      );
      if (economy.transferCashPercent >= 100) return club;
      final committed = min(max(0, club.transferBudget),
          MarketCareerEngine.reservedTransferBudget(state, club.id));
      final free = max(0, MarketCareerEngine.availableCash(state, club.id));
      final limit = committed + free * economy.transferCashPercent ~/ 100;
      return club.copyWith(transferBudget: min(max(0, club.transferBudget), limit));
    }).toList(growable: false);
    return state.copyWith(clubs: clubs);
  }

  static int availableFor(CareerState state, ClubDepartment department) {
    final prepared = ensureInitialized(state);
    final freeCash = max(0, MarketCareerEngine.availableCash(
      prepared, prepared.userClubId,
    ));
    final available = department == ClubDepartment.transfers
        ? prepared.userClub.transferBudget -
            MarketCareerEngine.reservedTransferBudget(prepared, prepared.userClubId)
        : prepared.clubAdministration.budgetPlan.forDepartment(department);
    return min(freeCash, max(0, available));
  }

  static int spentFor(CareerState state, ClubDepartment department) => state
      .finances
      .where(
        (transaction) =>
            transaction.season == state.season &&
            transaction.amount < 0 &&
            departmentFor(transaction.kind) == department,
      )
      .fold<int>(0, (sum, transaction) => sum + transaction.amount.abs());

  static ClubDepartment? departmentFor(FinanceKind kind) => switch (kind) {
        FinanceKind.playerPurchase || FinanceKind.transferOut =>
          ClubDepartment.transfers,
        FinanceKind.wages ||
        FinanceKind.contractRenewal ||
        FinanceKind.signingBonus || FinanceKind.matchBonus =>
          ClubDepartment.payroll,
        FinanceKind.stadiumInvestment => ClubDepartment.stadium,
        FinanceKind.operations => ClubDepartment.operations,
        _ => null,
      };

  static ClubAdministrationResult updateStadiumProfile(
    CareerState state, {
    required String name,
    required int ticketPrice,
  }) {
    final prepared = ensureInitialized(state);
    final namingSponsor = _activeNamingSponsor(prepared);
    final stadium = StadiumEngine.updateProfile(
      stadium: prepared.userClub.stadium,
      baseName: name,
      ticketPrice: ticketPrice,
      namingSponsor: namingSponsor,
    );
    final club = prepared.userClub.copyWith(stadium: stadium);
    return ClubAdministrationResult(
      state: prepared.copyWith(clubs: _replaceUserClub(prepared, club)),
      message: 'Dados do estádio atualizados.',
    );
  }

  static ClubAdministrationResult upgradeStadium(
    CareerState state,
    StadiumFacility facility, {
    bool negotiated = false,
  }) {
    final prepared = ensureInitialized(state);
    final club = prepared.userClub;
    final kind = StadiumEngine.projectKindForFacility(facility);
    if (StadiumEngine.hasActiveProject(club.stadium, kind)) {
      throw StateError('Já existe uma obra de ${facility.label} em andamento.');
    }
    final cost = negotiated
        ? StadiumEngine.negotiatedUpgradeCost(club: club, facility: facility)
        : StadiumEngine.upgradeCost(club.stadium, facility);
    if (cost <= 0) {
      throw StateError('${facility.label} já está no nível máximo.');
    }
    final stadiumBudget = availableFor(prepared, ClubDepartment.stadium);
    if (cost > stadiumBudget) {
      throw StateError('O orçamento do Estádio não cobre esta melhoria.');
    }
    if (cost > club.money) {
      throw StateError('O clube não possui saldo para esta melhoria.');
    }

    final scheduled = StadiumEngine.startFacilityProject(
      stadium: club.stadium,
      facility: facility,
      cost: cost,
      startedAt: prepared.currentDate,
    );
    final plan = prepared.clubAdministration.budgetPlan.spend(
      ClubDepartment.stadium,
      cost,
    );
    final nextClub = club.copyWith(
      money: club.money - cost,
      stadium: scheduled,
    );
    final targetLevel = StadiumEngine.facilityLevel(club.stadium, facility) + 1;
    final duration = StadiumEngine.projectDurationDays(kind);
    final transaction = FinanceTransaction(
      id: 'stadium-${prepared.season}-${prepared.roundIndex}-${facility.name}-$targetLevel',
      season: prepared.season,
      round: prepared.currentRound,
      kind: FinanceKind.stadiumInvestment,
      description:
          '${facility.label} — obra iniciada para o nível $targetLevel ($duration dias)',
      amount: -cost,
      createdAt: prepared.currentDate,
    );
    return ClubAdministrationResult(
      state: prepared.copyWith(
        clubs: _replaceUserClub(prepared, nextClub),
        finances: [...prepared.finances, transaction],
        clubAdministration:
            prepared.clubAdministration.copyWith(budgetPlan: plan),
      ),
      message: negotiated
          ? '${facility.label}: obra negociada iniciada por $duration dias.'
          : '${facility.label}: obra iniciada por $duration dias.',
    );
  }

  static ClubAdministrationResult upgradeTrainingCenter(CareerState state) {
    final prepared = ensureInitialized(state);
    final club = prepared.userClub;
    if (StadiumEngine.hasActiveProject(
      club.stadium,
      StadiumProjectKind.trainingCenter,
    )) {
      throw StateError('Já existe uma obra do centro de treinamento em andamento.');
    }
    final cost = StadiumEngine.trainingCenterUpgradeCost(club.stadium);
    if (cost <= 0) {
      throw StateError('O centro de treinamento já está no nível máximo.');
    }
    final stadiumBudget = availableFor(prepared, ClubDepartment.stadium);
    if (cost > stadiumBudget) {
      throw StateError('O orçamento do Estádio não cobre esta melhoria.');
    }
    if (cost > club.money) {
      throw StateError('O clube não possui saldo para esta melhoria.');
    }
    final scheduled = StadiumEngine.startTrainingCenterProject(
      stadium: club.stadium,
      cost: cost,
      startedAt: prepared.currentDate,
    );
    final plan = prepared.clubAdministration.budgetPlan.spend(
      ClubDepartment.stadium,
      cost,
    );
    final nextClub = club.copyWith(
      money: club.money - cost,
      stadium: scheduled,
    );
    final targetLevel = club.stadium.trainingCenterLevel + 1;
    final duration = StadiumEngine.projectDurationDays(
      StadiumProjectKind.trainingCenter,
    );
    final transaction = FinanceTransaction(
      id: 'stadium-${prepared.season}-${prepared.roundIndex}-training-$targetLevel',
      season: prepared.season,
      round: prepared.currentRound,
      kind: FinanceKind.stadiumInvestment,
      description:
          'Centro de treinamento — obra iniciada para o nível $targetLevel ($duration dias)',
      amount: -cost,
      createdAt: prepared.currentDate,
    );
    return ClubAdministrationResult(
      state: prepared.copyWith(
        clubs: _replaceUserClub(prepared, nextClub),
        finances: [...prepared.finances, transaction],
        clubAdministration:
            prepared.clubAdministration.copyWith(budgetPlan: plan),
      ),
      message: 'Centro de treinamento: obra iniciada por $duration dias.',
    );
  }

  static ClubAdministrationResult performStadiumMaintenance(
    CareerState state,
  ) {
    final prepared = ensureInitialized(state);
    final club = prepared.userClub;
    final cost = StadiumEngine.maintenanceCost(club.stadium);
    final stadiumBudget = availableFor(prepared, ClubDepartment.stadium);
    if (cost > stadiumBudget) {
      throw StateError('O orçamento do Estádio não cobre a manutenção.');
    }
    if (cost > club.money) {
      throw StateError('O clube não possui saldo para a manutenção.');
    }
    final plan = prepared.clubAdministration.budgetPlan.spend(
      ClubDepartment.stadium,
      cost,
    );
    final nextClub = club.copyWith(
      money: club.money - cost,
      stadium: StadiumEngine.performMaintenance(club.stadium),
    );
    final transaction = FinanceTransaction(
      id: 'stadium-maintenance-${prepared.season}-${prepared.currentDate.millisecondsSinceEpoch}',
      season: prepared.season,
      round: prepared.currentRound,
      kind: FinanceKind.stadiumInvestment,
      description: 'Manutenção geral do estádio',
      amount: -cost,
      createdAt: prepared.currentDate,
    );
    return ClubAdministrationResult(
      state: prepared.copyWith(
        clubs: _replaceUserClub(prepared, nextClub),
        finances: [...prepared.finances, transaction],
        clubAdministration:
            prepared.clubAdministration.copyWith(budgetPlan: plan),
      ),
      message: 'Manutenção concluída. As condições do estádio foram restauradas.',
    );
  }

  static ClubAdministrationResult acceptSponsorship(
    CareerState state,
    String proposalId,
  ) {
    final prepared = expireProposals(ensureInitialized(state));
    final proposal = _proposal(prepared, proposalId);
    if (!proposal.canRespond || proposal.isExpiredAt(prepared.currentDate)) {
      throw StateError('Esta proposta não está mais disponível.');
    }
    final hasActiveType = prepared.userClub.sponsorships.any(
      (contract) =>
          contract.type == proposal.type &&
          contract.isActiveIn(prepared.season),
    );
    if (hasActiveType) {
      throw StateError('Já existe um contrato ativo para esta categoria.');
    }
    final contract = proposal.toContract(prepared.season);
    var stadium = prepared.userClub.stadium;
    if (proposal.type == SponsorshipType.stadium) {
      stadium = StadiumEngine.applyNamingRights(stadium, proposal.sponsorName);
    }
    final club = prepared.userClub.copyWith(
      stadium: stadium,
      sponsorships: [...prepared.userClub.sponsorships, contract],
    );
    final proposals = prepared.clubAdministration.sponsorshipProposals
        .map(
          (item) => item.id == proposalId
              ? item.copyWith(status: SponsorshipProposalStatus.accepted)
              : item,
        )
        .toList(growable: false);
    return ClubAdministrationResult(
      state: prepared.copyWith(
        clubs: _replaceUserClub(prepared, club),
        clubAdministration: prepared.clubAdministration.copyWith(
          sponsorshipProposals: proposals,
        ),
      ),
      message: 'Proposta de ${proposal.sponsorName} aceita.',
    );
  }

  static ClubAdministrationResult rejectSponsorship(
    CareerState state,
    String proposalId,
  ) {
    final prepared = ensureInitialized(state);
    final proposal = _proposal(prepared, proposalId);
    if (!proposal.canRespond) {
      throw StateError('Esta proposta já foi encerrada.');
    }
    final proposals = prepared.clubAdministration.sponsorshipProposals
        .map(
          (item) => item.id == proposalId
              ? item.copyWith(status: SponsorshipProposalStatus.rejected)
              : item,
        )
        .toList(growable: false);
    return ClubAdministrationResult(
      state: prepared.copyWith(
        clubAdministration: prepared.clubAdministration.copyWith(
          sponsorshipProposals: proposals,
        ),
      ),
      message: 'Proposta de ${proposal.sponsorName} recusada.',
    );
  }

  static ClubAdministrationResult counterSponsorship(
    CareerState state,
    String proposalId, {
    required int requestedAnnualValue,
  }) {
    final prepared = expireProposals(ensureInitialized(state));
    final proposal = _proposal(prepared, proposalId);
    if (!proposal.canRespond) {
      throw StateError('Esta proposta já foi encerrada.');
    }
    if (requestedAnnualValue <= proposal.annualValue) {
      throw StateError('A contraproposta deve superar o valor original.');
    }
    if (requestedAnnualValue > (proposal.annualValue * 1.20).round()) {
      throw StateError('O patrocinador aceita negociar no máximo 20%.');
    }
    final ceiling = (proposal.annualValue *
            (1.04 + prepared.userClub.reputation.clamp(1, 100) / 1000))
        .round();
    final sponsorResponse = min(requestedAnnualValue, ceiling);
    final proposals = prepared.clubAdministration.sponsorshipProposals
        .map(
          (item) => item.id == proposalId
              ? item.copyWith(
                  negotiatedAnnualValue: sponsorResponse,
                  status: SponsorshipProposalStatus.countered,
                )
              : item,
        )
        .toList(growable: false);
    return ClubAdministrationResult(
      state: prepared.copyWith(
        clubAdministration: prepared.clubAdministration.copyWith(
          sponsorshipProposals: proposals,
        ),
      ),
      message: sponsorResponse == requestedAnnualValue
          ? 'O patrocinador aceitou o valor e aguarda sua decisão final.'
          : 'O patrocinador apresentou uma contraproposta de valor.',
    );
  }

  static CareerState advanceDay(CareerState state) {
    final prepared = expireProposals(ensureInitialized(state));
    final stadium = StadiumEngine.advanceDay(
      stadium: prepared.userClub.stadium,
      currentDate: prepared.currentDate,
    );
    final club = prepared.userClub.copyWith(stadium: stadium);
    return reconcileBudgets(
      prepared.copyWith(clubs: _replaceUserClub(prepared, club)),
    );
  }

  /// Reduz limites departamentais quando o caixa livre cai, sem criar dinheiro
  /// ou cancelar obrigações já assumidas. Não repõe verbas automaticamente.
  static CareerState reconcileBudgets(CareerState state) {
    if (!state.managerEmployed) return state;
    final plan = state.clubAdministration.budgetPlan;
    if (!plan.isConfigured || plan.clubId != state.userClubId ||
        plan.season != state.season) {
      return state;
    }
    final club = state.userClub;
    final free = max(0, MarketCareerEngine.availableCash(state, club.id));
    final reserved = MarketCareerEngine.reservedTransferBudget(state, club.id);
    final committed = min(max(0, club.transferBudget), reserved);
    final discretionaryTransfer = max(0, club.transferBudget - committed);
    final requested = <ClubDepartment, int>{
      for (final department in ClubDepartment.values)
        department: department == ClubDepartment.transfers
            ? discretionaryTransfer
            : max(0, plan.forDepartment(department)),
    };
    final total = requested.values.fold<int>(0, (sum, value) => sum + value);
    final available = <ClubDepartment, int>{
      for (final department in ClubDepartment.values)
        department: total > free
            ? (requested[department]! * free) ~/ total
            : requested[department]!,
    };
    final transfer = available[ClubDepartment.transfers]! + committed;
    available[ClubDepartment.transfers] = transfer;
    return state.copyWith(
      clubs: _replaceUserClub(state, club.copyWith(transferBudget: transfer)),
      clubAdministration: state.clubAdministration.copyWith(
        budgetPlan: plan.copyWith(available: available),
      ),
    );
  }

  static CareerState expireProposals(CareerState state) {
    var changed = false;
    final proposals = state.clubAdministration.sponsorshipProposals
        .map((proposal) {
          if (proposal.canRespond && proposal.isExpiredAt(state.currentDate)) {
            changed = true;
            return proposal.copyWith(status: SponsorshipProposalStatus.expired);
          }
          return proposal;
        })
        .toList(growable: false);
    return changed
        ? state.copyWith(
            clubAdministration: state.clubAdministration.copyWith(
              sponsorshipProposals: proposals,
            ),
          )
        : state;
  }

  static ClubBudgetPlan _defaultBudgetPlan(Club club, int season, String competitionId) {
    final economy = CompetitionCatalog.economyFor(competitionId);
    final total = max(0, club.money);
    final transfer = min(total, max(0, club.transferBudget));
    final remaining = max(0, total - transfer);
    final payroll = remaining * economy.payrollPercent ~/ 100;
    final stadium = remaining * economy.stadiumPercent ~/ 100;
    final youth = remaining * economy.youthPercent ~/ 100;
    final infrastructure = remaining * economy.infrastructurePercent ~/ 100;
    final operations =
        max(0, remaining - payroll - stadium - youth - infrastructure);
    return ClubBudgetPlan(
      season: season,
      clubId: club.id,
      available: {
        ClubDepartment.transfers: transfer,
        ClubDepartment.payroll: payroll,
        ClubDepartment.infrastructure: infrastructure,
        ClubDepartment.youthAcademy: youth,
        ClubDepartment.stadium: stadium,
        ClubDepartment.operations: operations,
      },
    );
  }

  static SponsorshipProposal _proposalFor(
    CareerState state,
    Club club,
    SponsorshipType type,
  ) {
    final reputation = club.reputation.clamp(1, 100).toInt();
    final economy = CompetitionCatalog.economyFor(state.primaryCompetitionId);
    final base = 900000 + reputation * 43000;
    final multiplier = switch (type) {
      SponsorshipType.main => 2.1,
      SponsorshipType.kit => 1.35,
      SponsorshipType.stadium => 1.15,
      SponsorshipType.sleeve => .72,
      SponsorshipType.commercial => .58,
    };
    final sponsorName = switch (type) {
      SponsorshipType.main => 'Banco Horizonte',
      SponsorshipType.kit => 'Vértice Sports',
      SponsorshipType.stadium => 'Conecta Brasil',
      SponsorshipType.sleeve => 'Energia Viva',
      SponsorshipType.commercial => 'Mercado Central',
    };
    const objective = 'Bônus por posição na tabela a cada rodada da liga.';
    return SponsorshipProposal(
      id: '${club.id}-${state.season}-${type.name}',
      sponsorName: sponsorName,
      type: type,
      annualValue: economy.sponsorValue((base * multiplier).round()),
      durationSeasons: type == SponsorshipType.kit ? 3 : 2,
      performanceBonus: economy.sponsorValue((base * .18).round()),
      objective: objective,
      conditions:
          'Receita dividida pelas ${state.totalUserRounds} rodadas; bônus integral da parcela no G4, 45% do 5º ao 10º e zero nas demais posições.',
      offeredAt: state.currentDate,
      expiresAt: state.currentDate.add(const Duration(days: 21)),
    );
  }

  static InboxMessage _messageForProposal(SponsorshipProposal proposal) =>
      InboxMessage(
        id: 'inbox-sponsor-${proposal.id}',
        date: proposal.offeredAt,
        senderType: InboxSenderType.sponsor,
        sender: proposal.sponsorName,
        subject: 'Nova proposta de patrocínio',
        body:
            '${proposal.sponsorName} enviou uma proposta de ${proposal.type.label}. Abra Finanças para analisar valores, duração, bônus e condições.',
        sponsorshipProposalId: proposal.id,
        actionType: InboxActionType.sponsorship,
        important: true,
      );

  static SponsorshipProposal _proposal(CareerState state, String proposalId) {
    try {
      return state.clubAdministration.sponsorshipProposals.firstWhere(
        (proposal) => proposal.id == proposalId,
      );
    } on StateError {
      throw StateError('Proposta de patrocínio não encontrada.');
    }
  }

  static List<Club> _replaceUserClub(CareerState state, Club club) => state.clubs
      .map((item) => item.id == state.userClubId ? club : item)
      .toList(growable: false);

  static String? _activeNamingSponsor(CareerState state) {
    for (final contract in state.userClub.sponsorships) {
      if (contract.type == SponsorshipType.stadium &&
          contract.isActiveIn(state.season)) {
        return contract.sponsorName;
      }
    }
    return null;
  }

  static CareerState _syncNamingRights(CareerState state) {
    final sponsor = _activeNamingSponsor(state);
    final stadium = state.userClub.stadium;
    final nextStadium = sponsor == null
        ? StadiumEngine.restoreOriginalName(stadium)
        : StadiumEngine.applyNamingRights(stadium, sponsor);
    if (nextStadium.name == stadium.name &&
        nextStadium.originalName == stadium.originalName) {
      return state;
    }
    final club = state.userClub.copyWith(stadium: nextStadium);
    return state.copyWith(clubs: _replaceUserClub(state, club));
  }
}
