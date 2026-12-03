import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/domain/career/manager_career.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/finance/club_administration.dart';
import 'package:tatica_manager/domain/finance/finance.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/domain/transfer/market_career.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/competition/competition_simulation_engine.dart';
import 'package:tatica_manager/game/cpu/cpu_financial_recovery_engine.dart';
import 'package:tatica_manager/game/cpu/cpu_manager_engine.dart';
import 'package:tatica_manager/game/cpu/cpu_loan_market_engine.dart';
import 'package:tatica_manager/game/cpu/cpu_market_news_engine.dart';
import 'package:tatica_manager/game/cpu/cpu_pre_contract_engine.dart';
import 'package:tatica_manager/game/season/career_news_archive.dart';
import 'package:tatica_manager/game/finance/club_administration_engine.dart';
import 'package:tatica_manager/game/season/calendar_engine.dart';
import 'package:tatica_manager/game/season/daily_career_engine.dart';
import 'package:tatica_manager/game/season/season_engine.dart';
import 'package:tatica_manager/game/transfer/market_career_engine.dart';
import 'package:tatica_manager/game/transfer/transfer_engine.dart';

CareerState _career() => CareerFactory.create(
      careerId: 'multi-season-financial-integration',
      careerName: 'Auditoria financeira',
      manager: const ManagerProfile(displayName: 'Teste'),
      userClubId: clubSeeds.first.id,
      season: 2026,
      seed: 20260824,
    );

CareerState _reconcile(CareerState state) =>
    MarketCareerEngine.reconcileTransferBudgets(
      ClubAdministrationEngine.reconcileBudgets(state),
    );

void _checkBudgets(CareerState state) {
  for (final club in state.clubs) {
    final free = max(0, MarketCareerEngine.availableCash(state, club.id));
    final committed = MarketCareerEngine.reservedTransferBudget(state, club.id);
    expect(club.transferBudget, inInclusiveRange(0, free + committed),
        reason: '${club.id} em ${state.currentDate}');
  }
  final plan = state.clubAdministration.budgetPlan;
  final user = state.userClub;
  final reserved = MarketCareerEngine.reservedTransferBudget(state, user.id);
  expect(plan.forDepartment(ClubDepartment.transfers), user.transferBudget);
  expect(plan.totalAvailable - min(reserved, user.transferBudget),
      lessThanOrEqualTo(max(0, MarketCareerEngine.availableCash(state, user.id))));
}

void _checkLedger(CareerState state, int initialCash) {
  final ledger = state.finances;
  expect(ledger.map((entry) => entry.id).toSet().length, ledger.length);
  expect(state.userClub.money,
      initialCash + ledger.fold<int>(0, (sum, entry) => sum + entry.amount),
      reason: 'Livro-caixa em ${state.currentDate}');
  expect(ledger.every((entry) => entry.season == entry.createdAt.year), isTrue);
}

void _checkMarket(CareerState state) {
  final active = state.clubs.expand((club) => club.squad).toList();
  final all = [...active, ...state.freeAgents];
  final clubIds = state.clubs.map((club) => club.id).toSet();
  for (final club in state.clubs) {
    expect(club.squad.length, lessThanOrEqualTo(TransferEngine.maximumSquadSize));
    expect(club.squad.every((p) => p.clubId == club.id), isTrue);
    expect(club.squad.every((p) => p.loan == null ||
      (p.loan!.parentClubId != club.id && clubIds.contains(p.loan!.parentClubId))), isTrue);
  }
  expect(all.map((p) => p.id).toSet().length, all.length,
      reason: 'Vínculos duplicados em ${state.currentDate}');
  expect(state.clubs.fold<int>(0, (sum, club) => sum + club.payroll),
      active.fold<int>(0, (sum, p) => sum + p.salary),
      reason: 'Conservação da folha salarial');
  expect(state.transferNegotiations.map((n) => n.id).toSet().length,
      state.transferNegotiations.length);
  expect(state.transferInstallments.map((p) => p.id).toSet().length,
      state.transferInstallments.length);
  expect(state.preContracts.where((a) => a.pending).map((a) => a.playerId).toSet().length,
      state.preContracts.where((a) => a.pending).length);
}

CareerState _reviewDailyMarket(CareerState state) {
  final pre = CpuPreContractEngine.review(state);
  final loans = CpuLoanMarketEngine.review(pre.state);
  final retained = CareerNewsArchive.append(recent: loans.state.news,
      archive: loans.state.newsArchive, events: [...pre.events, ...loans.events]);
  return loans.state.copyWith(news: retained.recent, newsArchive: retained.archive);
}

void main() {
  test('cinco campeonatos completos conciliam caixa, parcelas, elencos e orçamentos', () {
    var state = _career();
    final openingCash = state.userClub.money;
    final seller = state.clubs.firstWhere((club) => club.id != state.userClubId);
    final payment = TransferInstallmentPayment(
      id: 'integration-installment',
      negotiationId: 'integration-debt',
      playerId: seller.squad.first.id,
      fromClubId: state.userClubId,
      toClubId: seller.id,
      amount: 1000,
      dueDate: DateTime(2027, 1, 1),
    );
    state = _reconcile(state.copyWith(transferInstallments: [payment]));
    for (var year = 2026; year <= 2030; year++) {
      var days = 0;
      while (!state.seasonComplete) {
        expect(++days, lessThanOrEqualTo(366), reason: 'Calendário travado');
        final previousRound = state.roundIndex;
        // Usa o motor real de partidas, automatizando também o clube humano
        // para que o teste não dependa de gestos ou da apresentação gráfica.
        state = CompetitionSimulationEngine.resolveCpuFixturesThroughDate(
          state, throughDate: state.currentDate, protectUserFixtures: false,
        );
        if (state.roundIndex > previousRound) {
          final market = CpuManagerEngine.runRound(
            clubs: state.clubs, freeAgents: state.freeAgents,
            userClubId: state.userClubId, season: state.season,
            round: state.roundIndex, currentDate: state.currentDate,
            careerId: state.careerId,
            protectedPlayerIds: {...state.preContractPlayerIds, ...state.transferNegotiations
                .where((item) => item.status.isOpen).map((item) => item.playerId)},
            preContractSlots: {for (final club in state.clubs)
              club.id: state.pendingPreContractSlots(club.id)},
            reservedCash: {
              for (final club in state.clubs)
                club.id: MarketCareerEngine.reservedCash(state, club.id) +
                    3 * state.pendingPreContractPayroll(club.id),
            },
            reservedBudget: {
              for (final club in state.clubs)
                club.id: MarketCareerEngine.reservedTransferBudget(state, club.id),
            },
          );
          state = state.copyWith(clubs: market.clubs, freeAgents: market.freeAgents,
            transferNegotiations: CpuMarketNewsEngine.recordMoves(result: market,
              date: state.currentDate, season: state.season, round: state.roundIndex,
              existing: state.transferNegotiations));
        }
        state = _reconcile(state);
        _checkBudgets(state);
        _checkLedger(state, openingCash);
        if (state.seasonComplete) break;
        state = CareerCalendarEngine.advanceDay(state);
        state = MarketCareerEngine.advanceDay(state).state;
        state = ClubAdministrationEngine.advanceDay(state);
        state = _reconcile(_reviewDailyMarket(CpuFinancialRecoveryEngine.review(_reconcile(state))));
        _checkMarket(state);
        _checkBudgets(state);
        _checkLedger(state, openingCash);
      }
      expect(state.fixtures.where((fixture) => fixture.played), hasLength(380));
      state = SeasonEngine.advance(state);
      expect(state.season, year + 1);
      expect(state.transferInstallments.singleWhere((p) => p.id == payment.id).paid, isTrue);
      _checkBudgets(state);
      _checkLedger(state, openingCash);
      // Confere o estado persistível antes de continuar o exercício seguinte.
      state = CareerState.fromJson(state.toJson());
      _checkMarket(state);
      _checkBudgets(state);
      _checkLedger(state, openingCash);
    }
    expect(state.seasonHistory, hasLength(5));
    expect(state.finances.where((entry) => entry.kind == FinanceKind.prizeMoney),
        hasLength(5));
  }, timeout: const Timeout(Duration(minutes: 25)));

  test('último jogo CPU encerra a temporada sem perder sua receita', () {
    final initial = _career();
    final last = initial.fixtures.last;
    final state = initial.copyWith(
      managerCareer: initial.managerCareer.copyWith(
        status: ManagerEmploymentStatus.unemployed,
      ),
      currentDate: last.date,
      fixtures: [
        for (final fixture in initial.fixtures)
          if (fixture.id == last.id) fixture
          else fixture.copyWith(played: true, score: const MatchScore(0, 0)),
      ],
    );
    final result = DailyCareerEngine.advance(state).state;
    expect(result.seasonComplete, isTrue);
    expect(result.currentDate, state.currentDate);
    final before = state.clubs.firstWhere((club) => club.id == last.homeClubId);
    final after = result.clubs.firstWhere((club) => club.id == last.homeClubId);
    expect(after.money, greaterThan(before.money));
  });
}
