import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/finance/finance.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/domain/player/player.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/domain/transfer/market_career.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/finance/finance_engine.dart';
import 'package:tatica_manager/game/stadium/stadium_engine.dart';
import 'package:tatica_manager/game/league/league_engine.dart';
import 'package:tatica_manager/game/season/season_engine.dart';
import 'package:tatica_manager/game/transfer/market_career_engine.dart';

CareerState makeCareer() => CareerFactory.create(
      careerId: 'offseason-finance',
      careerName: 'Teste',
      manager: const ManagerProfile(displayName: 'Teste'),
      userClubId: clubSeeds.first.id,
      season: 2026,
      seed: 20260826,
    );

void main() {
  test('virada cobra dias saltados e paga parcela sem contratar pelo usuário', () {
    final initial = makeCareer();
    final keeper = initial.userClub.squad.firstWhere(
      (player) => player.primaryPosition == PlayerPosition.gol,
    );
    final squad = [keeper, ...initial.userClub.squad.where(
      (player) => player.id != keeper.id,
    ).take(19)].map((player) => player.copyWith(
      contract: player.contract.copyWith(endSeason: 2028),
    )).toList();
    final user = initial.userClub.copyWith(squad: squad, money: 1000000000);
    final cpu = initial.clubs.firstWhere((club) => club.id != user.id);
    final indebted = cpu.copyWith(money: -100000000, transferBudget: 10000000);
    final clubs = initial.clubs.map((club) => club.id == user.id ? user :
        club.id == cpu.id ? indebted : club).toList();
    final fixtures = initial.fixtures.map((fixture) => fixture.copyWith(
      played: true, score: const MatchScore(0, 0),
    )).toList();
    final payment = TransferInstallmentPayment(
      id: 'offseason-payment', negotiationId: 'previous',
      playerId: cpu.squad.first.id, fromClubId: user.id,
      toClubId: cpu.id, amount: 500000, dueDate: DateTime(2027, 1, 1),
    );
    final before = initial.copyWith(
      clubs: clubs, fixtures: fixtures,
      standings: LeagueEngine.rebuildStandings(clubs, fixtures),
      currentDate: DateTime(2026, 12, 21), roundIndex: 38,
      transferInstallments: [payment],
    );
    final after = SeasonEngine.advance(before);
    var wages = 0;
    var operations = 0;
    for (var date = before.currentDate; date.isBefore(after.currentDate);
        date = DateTime(date.year, date.month, date.day + 1)) {
      wages += FinanceEngine.dailyWageCost(user.payroll, date);
      operations += FinanceEngine.dailyWageCost(StadiumEngine.operatingCost(user.stadium), date);
    }
    final prize = after.finances.singleWhere((t) => t.kind == FinanceKind.prizeMoney);
    expect(after.userClub.money, user.money + prize.amount - wages - operations - payment.amount);
    expect(after.userClub.squad.map((player) => player.id).toSet(),
        user.squad.map((player) => player.id).toSet());
    expect(after.transferInstallments.single.paid, isTrue);
    expect(after.transferInstallments.single.paidAt, payment.dueDate);
    final paidEntry = after.finances.singleWhere(
      (item) => item.id.startsWith('${payment.id}-'),
    );
    expect(paidEntry.season, 2027);
    expect(paidEntry.createdAt, payment.dueDate);
    final entries = after.finances.where((item) => item.kind == FinanceKind.wages);
    expect(entries.fold<int>(0, (total, item) => total + item.amount), -wages);
    expect(entries.map((item) => item.id).toSet().length, entries.length);
    final operatingEntries = after.finances.where((item) => item.kind == FinanceKind.operations);
    expect(operatingEntries.fold<int>(0, (total, item) => total + item.amount), -operations);
    final nextCpu = after.clubs.firstWhere((club) => club.id == cpu.id);
    expect(nextCpu.transferBudget, 0);
    expect(nextCpu.squad.length, greaterThanOrEqualTo(16));
    expect(nextCpu.money, lessThan(0));
  });

  test('retorno de empréstimo entre dois clubes CPU persiste sem notícia', () {
    final state = makeCareer();
    final parent = state.clubs[1];
    final borrower = state.clubs[2];
    final player = parent.squad.last;
    final loaned = player.copyWith(clubId: borrower.id, loan: PlayerLoan(
      parentClubId: parent.id, endsAt: state.currentDate,
    ));
    final before = state.copyWith(clubs: state.clubs.map((club) {
      if (club.id == parent.id) {
        return club.copyWith(
          squad: club.squad.where((item) => item.id != player.id).toList(),
        );
      }
      if (club.id == borrower.id) return club.copyWith(squad: [...club.squad, loaned]);
      return club;
    }).toList());
    final result = MarketCareerEngine.advanceDay(before);
    final returned = result.state.clubs[1].squad.singleWhere((item) => item.id == player.id);
    expect(returned.clubId, parent.id);
    expect(returned.loan, isNull);
    expect(result.state.clubs[2].squad.any((item) => item.id == player.id), isFalse);
    expect(result.events, isEmpty);
  });
}
