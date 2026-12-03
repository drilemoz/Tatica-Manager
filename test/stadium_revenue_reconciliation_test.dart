import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/finance/finance.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/finance/finance_engine.dart';
import 'package:tatica_manager/game/stadium/stadium_engine.dart';

void main() {
  final career = CareerFactory.create(
    careerId: 'stadium-reconciliation',
    careerName: 'Teste',
    manager: const ManagerProfile(displayName: 'Teste'),
    userClubId: clubSeeds.first.id,
  );
  final club = career.userClub.copyWith(
    stadium: career.userClub.stadium.copyWith(parkingLevel: 2, museumLevel: 3),
  );
  final home = career.fixtures.firstWhere((f) => f.homeClubId == club.id);
  final away = career.fixtures.firstWhere((f) => f.awayClubId == club.id);

  test('liga principal e competição adicional creditam todas as receitas', () {
    final projected = StadiumEngine.settleMatchday(club: club, tablePosition: 5);
    final results = [
      FinanceEngine.settleUserRound(
        club: club, fixture: home, season: career.season,
        round: home.round, home: true, tablePosition: 5,
      ),
      FinanceEngine.settleAdditionalCompetitionMatch(
        club: club, fixture: home, season: career.season,
        home: true, tablePosition: 5,
      ),
    ];
    for (final result in results) {
      final stadium = result.transactions.where(
        (t) => t.kind.category == FinanceCategory.stadium,
      );
      expect(stadium.fold<int>(0, (sum, t) => sum + t.amount), projected.total);
      expect(result.club.money - club.money,
          result.transactions.fold<int>(0, (sum, t) => sum + t.amount));
      expect(result.club.transferBudget, club.transferBudget);
      for (final kind in [FinanceKind.stadiumParking, FinanceKind.stadiumMuseum]) {
        final entry = stadium.singleWhere((t) => t.kind == kind);
        expect(entry.amount, greaterThan(0));
        expect(FinanceTransaction.fromJson(entry.toJson()).kind, kind);
      }
    }
  });

  test('preços excessivos reduzem público e bilheteria', () {
    final normal = club.copyWith(stadium: club.stadium.copyWith(ticketPrice: 120));
    final expensive = club.copyWith(stadium: club.stadium.copyWith(ticketPrice: 500));
    final ordinary = StadiumEngine.settleMatchday(club: normal, tablePosition: 5);
    final overpriced = StadiumEngine.settleMatchday(club: expensive, tablePosition: 5);
    expect(overpriced.attendance, lessThan(ordinary.attendance));
    expect(overpriced.ticketing, lessThan(ordinary.ticketing));
  });

  test('visitante e instalações bloqueadas não recebem receitas indevidas', () {
    final results = [
      FinanceEngine.settleUserRound(
        club: club, fixture: away, season: career.season,
        round: away.round, home: false, tablePosition: 5,
      ),
      FinanceEngine.settleAdditionalCompetitionMatch(
        club: club, fixture: away, season: career.season,
        home: false, tablePosition: 5,
      ),
      FinanceEngine.settleUserRound(
        club: club.copyWith(stadium: club.stadium.copyWith(parkingLevel: 0, museumLevel: 0)),
        fixture: home, season: career.season, round: home.round,
        home: true, tablePosition: 5,
      ),
    ];
    for (final result in results) {
      expect(result.transactions.any((t) =>
          t.kind == FinanceKind.stadiumParking ||
          t.kind == FinanceKind.stadiumMuseum), isFalse);
    }
  });
}
