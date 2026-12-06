import '../competition/opening_group_engine.dart';
import 'dart:math';

import '../../data/competition_catalog.dart';
import '../../domain/career/manager_profile.dart';
import '../../domain/club/club.dart';
import '../../domain/league/standing.dart';
import '../../domain/finance/finance.dart';
import '../../domain/match/match_models.dart';
import '../../domain/player/player.dart';
import '../../domain/season/career_event.dart';
import '../../domain/season/career_state.dart';
import '../../domain/season/competition_state.dart';
import '../../domain/season/league_loading.dart';
import '../../domain/transfer/market_career.dart';
import '../contract/contract_engine.dart';
import '../cpu/cpu_pre_contract_engine.dart';
import '../cpu/cpu_loan_market_engine.dart';
import '../contract/contract_lifecycle_engine.dart';
import '../competition/competition_calendar_engine.dart';
import '../competition/competition_schedule_engine.dart';
import '../competition/division_progression_engine.dart';
import '../competition/reserve_club_pool.dart';
import '../competition/competition_state_engine.dart';
import '../competition/national_cup_career_engine.dart';
import '../finance/club_administration_engine.dart';
import '../finance/finance_engine.dart';
import '../transfer/market_career_engine.dart';
import '../transfer/transfer_engine.dart';
import '../league/league_engine.dart';
import '../lineup/lineup_engine.dart';
import '../career/board_objective_engine.dart';
import '../player/player_development_engine.dart';
import '../player/player_factory.dart';
import 'calendar_engine.dart';
import 'career_news_archive.dart';
import 'inbox_engine.dart';

abstract final class SeasonEngine {
  /// Provisional regional continuity: survivors retain their slots. Incoming
  /// clubs fill vacancies by permanent ID until geographic seeding is available.
  static List<String> _retainGroupSlots(List<String> previous, Set<String> next) {
    final incoming = next.difference(previous.toSet()).toList()..sort();
    var cursor = 0;
    final ordered = [for (final id in previous) next.contains(id) ? id : incoming[cursor++]];
    if (cursor != incoming.length || ordered.toSet().length != next.length) {
      throw StateError('Reposição de grupos incompatível.');
    }
    return ordered;
  }

  static SeasonSummary summaryFor(CareerState state) {
    final userStanding =
        state.standings.firstWhere((row) => row.clubId == state.userClubId);
    final position =
        state.standings.indexWhere((row) => row.clubId == state.userClubId) + 1;
    return SeasonSummary(
      season: state.season,
      clubId: state.userClubId,
      position: position,
      points: userStanding.points,
      wins: userStanding.wins,
      draws: userStanding.draws,
      losses: userStanding.losses,
    );
  }

  static CareerState advance(CareerState state) {
    if (!state.seasonComplete) {
      throw StateError('A temporada ainda não terminou.');
    }

    // Do not close a corrupted cup merely because the fixture count matches.
    state = NationalCupCareerEngine.schedule(state);
    final memberships = DivisionProgressionEngine.nextMembership(state);
    final summary = summaryFor(state);
    final nextSeason = state.season + 1;
    final random = Random(nextSeason * 997);
    final offseasonEvents = <CareerEvent>[];
    // Fecha o exercício anterior com os contratos ainda vigentes, inclusive
    // o dia da última partida (o calendário ainda não avançou nesse dia).
    final yearStart = DateTime(nextSeason, 1, 1);
    final awarded = FinanceEngine.settleLeaguePrizes(state);
    final closed = _accountUntil(awarded, yearStart, offseasonEvents);
    final evolvedClubs = <Club>[];

    for (final club in closed.clubs) {
      final squad = club.squad
          .map(
            (player) => PlayerDevelopmentEngine.advanceSeason(
              player,
              nextSeason,
              random,
              club.name,
            ),
          )
          .toList();
      evolvedClubs.add(club.copyWith(squad: squad, recentForm: const []));
    }

    // A temporada muda primeiro e o mesmo reconciliador usado no avanço diário
    // aplica a única regra de vencimento: endSeason < temporada atual.
    final existingIds = evolvedClubs.map((c) => c.id).toSet();
    final newIds = memberships.values.expand((ids) => ids).where((id) => !existingIds.contains(id)).toSet().toList()..sort();
    final reserves = newIds.isEmpty ? (clubs: <Club>[], managers: <ManagerProfile>[]) : ReserveClubPool.prepare(qualifiedIds: newIds, activeClubIds: existingIds,
      registeredClubs: evolvedClubs, registeredManagers: closed.managers, season: nextSeason);
    final lifecycle = ContractLifecycleEngine.reconcile(
      closed.copyWith(
        season: nextSeason,
        clubs: [...evolvedClubs, ...reserves.clubs],
        managers: [...closed.managers, ...reserves.managers],
        freeAgents: [...closed.freeAgents],
      ),
    );
    final protectedReleasedIds = lifecycle.releasedPlayerIds;
    final competitionClubsSnapshot = lifecycle.state.clubs;
    final generatedFixtures = <MatchFixture>[];
    var competitionStates = <CompetitionSeasonState>[];
    for (final previous in state.competitionStates) {
      if (!state.leagueSetup.isLoaded(previous.competitionId)) continue;
      final definition = CompetitionCatalog.competitionByIdOrNull(
        previous.competitionId,
      );
      if (definition == null) continue;
      final participantIds = memberships[previous.competitionId] ?? previous.participantClubIds.toSet();
      final competitionClubs = competitionClubsSnapshot
          .where((club) => participantIds.contains(club.id))
          .toList(growable: false);
      if (competitionClubs.length < 2) continue;
      final orderedIds = definition.groupKnockoutRules == null ? competitionClubs.map((c) => c.id).toList() :
          _retainGroupSlots(previous.participantClubIds, participantIds);
      final competitionFixtures = CompetitionScheduleEngine.generate(
        competition: definition,
        clubs: competitionClubs,
        season: nextSeason,
        orderedClubIds: orderedIds,
      );
      generatedFixtures.addAll(competitionFixtures);
      final participantClubIds = orderedIds;
      final initialStandings = definition.format.hasLeagueTable
          ? LeagueEngine.initialStandings(competitionClubs)
          : const <Standing>[];
      final initialState = CompetitionSeasonState(
          competitionId: definition.id,
          participantClubIds: participantClubIds,
          standings: initialStandings,
          stages: definition.format.hasLeagueTable
              ? [
                  CompetitionStageState(
                    id: 'main',
                    kind: CompetitionStageKind.league,
                    participantClubIds: participantClubIds,
                    standingsByGroup: {'main': initialStandings},
                  ),
                ]
              : const [],
        );
      competitionStates.add(definition.groupKnockoutRules == null && !OpeningGroupEngine.isGrouped(competitionFixtures) ? initialState :
        CompetitionStateEngine.rebuild(state: initialState, clubs: competitionClubs, fixtures: competitionFixtures));
    }
    var fixtures = CompetitionCalendarEngine.resolveClubConflicts(
      generatedFixtures,
    );
    final newPrimaryId = competitionStates.where((item) => item.participantClubIds.contains(state.userClubId) && CompetitionCatalog.competitionByIdOrNull(item.competitionId)?.scope == CompetitionScope.nationalLeague).firstOrNull?.competitionId ?? state.primaryCompetitionId;
    final nextSetup = state.leagueSetup.preset == CareerWorldPreset.fast && newPrimaryId != state.primaryCompetitionId
        ? state.leagueSetup.withLevel(state.primaryCompetitionId, LeagueLoadLevel.background).ensureFull(newPrimaryId)
        : state.leagueSetup.ensureFull(newPrimaryId);
    final primaryState = competitionStates.firstWhere(
      (item) => item.competitionId == newPrimaryId,
      orElse: () => CompetitionSeasonState(
        competitionId: newPrimaryId,
        participantClubIds: state.primaryCompetitionClubIds.toList(),
        standings: LeagueEngine.initialStandings(
          competitionClubsSnapshot
              .where((club) => state.primaryCompetitionClubIds.contains(club.id))
              .toList(growable: false),
        ),
      ),
    );
    if (state.leagueSetup.isLoaded(NationalCupCareerEngine.id)) {
      final special = <String>[
        for (final r in closed.competitionHistory)
          if (r.season == state.season && (r.competitionId == 'br-series-c' || r.competitionId == 'br-series-d'))
            ...r.rankedClubIds.take(2),
      ];
      final cupWorld = NationalCupCareerEngine.initialize(lifecycle.state.copyWith(
        currentDate: yearStart, primaryCompetitionId: newPrimaryId,
        leagueSetup: nextSetup, fixtures: fixtures, competitionStates: competitionStates,
        standings: primaryState.standings, roundIndex: primaryState.roundIndex,
      ), seed: nextSeason * 997, specialCandidates: special);
      fixtures = cupWorld.fixtures;
      competitionStates = cupWorld.competitionStates;
    }
    final initialDate = CareerCalendarEngine.initialDateFor(
      fixtures: fixtures,
      userClubId: state.userClubId,
      season: nextSeason,
    );
    // As despesas de janeiro em diante usam os vínculos reconciliados.
    // A data de chegada ainda não é cobrada: será paga no próximo avanço.
    final prepared = _accountUntil(
      lifecycle.state.copyWith(
        primaryCompetitionId: newPrimaryId,
        leagueSetup: nextSetup,
        roundIndex: primaryState.roundIndex,
        fixtures: fixtures,
        standings: primaryState.standings,
        competitionStates: competitionStates,
      ),
      initialDate,
      offseasonEvents,
    );
    final newSeasonEvents = <CareerEvent>[
      if (newPrimaryId != state.primaryCompetitionId)
        CareerEvent(
          id: 'division-change-$nextSeason-${state.userClubId}',
          date: initialDate, type: CareerEventType.info,
          title: 'Mudança de divisão',
          message: 'O clube disputará ${CompetitionCatalog.displayNameForId(newPrimaryId)} na temporada $nextSeason.',
          clubId: state.userClubId,
        ),
    ];
    final replenished = _replenishSquads(
      prepared, protectedReleasedIds, random, newSeasonEvents,
    );
    final userClub = replenished.userClub;
    final starters = LineupEngine.autoSelect(userClub.squad, state.formation);
    if (MarketCareerEngine.availableCash(replenished, userClub.id) < 0) {
      newSeasonEvents.add(CareerEvent(
        id: 'season-financial-pressure-$nextSeason-${userClub.id}',
        date: initialDate,
        type: CareerEventType.info,
        title: 'Restrição financeira',
        message: 'O caixa livre está negativo. Compras e investimentos que '
            'exigem recursos ficam bloqueados até recuperar o caixa.',
        clubId: userClub.id,
      ));
    }
    final seasonStarted = CareerEvent(
      id: 'season-started-$nextSeason',
      date: initialDate,
      type: CareerEventType.seasonStarted,
      title: 'Nova temporada',
      message:
          'A temporada $nextSeason começou. A equipe já iniciou a preparação para a primeira rodada.',
      clubId: state.userClubId,
    );
    final retainedNews = CareerNewsArchive.append(
      recent: replenished.news,
      archive: replenished.newsArchive,
      events: [...newSeasonEvents, seasonStarted],
    );
    final managerHistoryBase = state.managerHistory.isEmpty
        ? [
            ManagerCareerHistoryEntry.fromProfile(
              state.manager,
              season: state.season,
              clubId: state.userClubId,
            ),
          ]
        : state.managerHistory;
    final managerHistory = managerHistoryBase.any((entry) => entry.season == nextSeason)
        ? managerHistoryBase
        : [
            ...managerHistoryBase,
            ManagerCareerHistoryEntry.fromProfile(
              state.manager,
              season: nextSeason,
              clubId: state.userClubId,
            ),
          ];

    final next = replenished.copyWith(
      season: nextSeason,
      roundIndex: primaryState.roundIndex,
      currentDate: initialDate,
      fixtures: fixtures,
      standings: primaryState.standings,
      competitionStates: competitionStates,
      starterIds: starters,
      seasonHistory: [...state.seasonHistory, summary],
      managerHistory: managerHistory,
      news: retainedNews.recent,
      newsArchive: retainedNews.archive,
      matchHistory: const [],
      clearLastMatch: true,
    );
    final initialized = ClubAdministrationEngine.ensureInitialized(
      InboxEngine.appendEvents(
        ClubAdministrationEngine.applySeasonTransferLimits(next),
        [...offseasonEvents, ...newSeasonEvents, seasonStarted],
      ),
    );
    final reconciled = MarketCareerEngine.reconcileTransferBudgets(
      ClubAdministrationEngine.reconcileBudgets(initialized),
    );
    return reconciled.copyWith(
      boardObjective: BoardObjectiveEngine.create(reconciled),
    );
  }

  static CareerState _accountUntil(
    CareerState state,
    DateTime end,
    List<CareerEvent> events,
  ) {
    var next = state;
    var date = DateTime(state.currentDate.year, state.currentDate.month,
        state.currentDate.day);
    while (date.isBefore(end)) {
      next = FinanceEngine.settleCalendarDay(next.copyWith(currentDate: date));
      date = DateTime(date.year, date.month, date.day + 1);
      final market = MarketCareerEngine.advanceDay(next.copyWith(currentDate: date));
      next = market.state;
      final preContracts = CpuPreContractEngine.review(next);
      next = preContracts.state;
      final loans = CpuLoanMarketEngine.review(next);
      next = loans.state;
      final dayEvents = [...market.events, ...preContracts.events, ...loans.events];
      // Persiste notícias durante o intervalo para evitar alertas repetidos
      // de uma mesma parcela vencida em cada dia da entressafra.
      final retained = CareerNewsArchive.append(
        recent: next.news, archive: next.newsArchive, events: dayEvents,
      );
      next = next.copyWith(news: retained.recent, newsArchive: retained.archive);
      events.addAll(dayEvents);
    }
    return next;
  }

  static CareerState _replenishSquads(
    CareerState state,
    Set<String> protectedReleasedIds,
    Random random,
    List<CareerEvent> events,
  ) {
    final factory = PlayerFactory(random: random);
    final freeAgents = [...state.freeAgents];
    final finances = [...state.finances];
    final clubs = <Club>[];
    for (var club in state.clubs) {
      final isManaged = state.managerEmployed && club.id == state.userClubId;
      final committed = MarketCareerEngine.reservedCash(state, club.id) +
          3 * state.pendingPreContractPayroll(club.id);
      final oldCount = club.squad.length;
      // O treinador humano decide as contratações normais. A CPU só pode
      // contratar se pagar as luvas e preservar três folhas projetadas.
      bool hasSpace() => TransferEngine.occupiedSlots(club, state.clubs,
        preContracts: state.pendingPreContractSlots(club.id)) < TransferEngine.maximumSquadSize;
      while (!isManaged && club.squad.length < 22 && hasSpace()) {
        final candidates = freeAgents.where((player) =>
            !protectedReleasedIds.contains(player.id)).toList()
          ..sort((a, b) => b.overall.compareTo(a.overall));
        Player? chosen;
        Player? signing;
        for (final candidate in candidates) {
          final proposed = ContractEngine.signFreeAgent(
            player: candidate, clubId: club.id, season: state.season,
          );
          final cost = proposed.salary * 2;
          if (club.money - committed - cost >=
              (club.payroll + proposed.salary) * 3) {
            chosen = candidate;
            signing = proposed;
            break;
          }
        }
        if (chosen == null || signing == null) break;
        final cost = signing.salary * 2;
        final chosenId = chosen.id;
        freeAgents.removeWhere((player) => player.id == chosenId);
        if (club.id == state.userClubId) {
          finances.add(FinanceTransaction(
            id: 'season-signing-${state.season}-${signing.id}',
            season: state.season, round: state.currentRound,
            kind: FinanceKind.signingBonus,
            description: 'Luvas — ${signing.displayName}',
            amount: -cost, createdAt: state.currentDate,
          ));
        }
        club = club.copyWith(
          squad: [...club.squad, signing], money: club.money - cost,
        );
      }
      // Exceção de continuidade: atletas fictícios emergenciais, sem luvas,
      // salário mínimo da simulação e vínculo curto. Não geram crédito.
      const minimum = 16;
      var emergencyCount = 0;
      while (club.squad.length < minimum ||
          (hasSpace() &&
          !club.squad.any((player) => player.primaryPosition == PlayerPosition.gol))) {
        final needsKeeper = !club.squad.any(
          (player) => player.primaryPosition == PlayerPosition.gol,
        );
        final position = needsKeeper ? PlayerPosition.gol :
            PlayerPosition.values[random.nextInt(PlayerPosition.values.length)];
        final generated = factory.generatePlayer(
          clubId: club.id, position: position, baseOverall: 45,
          season: state.season,
        );
        final emergency = generated.copyWith(contract: generated.contract.copyWith(
          salary: 2000, endSeason: state.season,
        ));
        club = club.copyWith(squad: [...club.squad, emergency]);
        emergencyCount++;
      }
      final unpaid = TransferInstallmentPayment.uniquePayments(
          state.transferInstallments).where((item) =>
          item.isValid && !item.paid && item.fromClubId == club.id)
          .fold<int>(0, (sum, item) => sum + item.amount);
      club = club.copyWith(transferBudget: min(club.transferBudget,
          max(0, club.money - unpaid)));
      if (club.id == state.userClubId && emergencyCount > 0) {
        events.add(CareerEvent(
          id: 'season-emergency-${state.season}-${club.id}',
          date: state.currentDate,
          type: CareerEventType.info,
          title: 'Reposição emergencial do elenco',
          message: '$emergencyCount atleta(s) de baixo custo foram inscritos '
              'para preservar uma escalação mínima. Elenco: $oldCount → '
              '${club.squad.length}. Sem luvas; salário mensal de R\$ 2.000 por atleta.',
          clubId: club.id,
        ));
      }
      clubs.add(club);
    }
    while (freeAgents.length < 24) {
      freeAgents.addAll(factory.generateFreeAgents(
        count: 1, season: state.season, baseOverall: 68,
      ));
    }
    return state.copyWith(clubs: clubs, freeAgents: freeAgents, finances: finances);
  }

}
