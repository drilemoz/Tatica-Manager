import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/finance/finance.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/competition/competition_simulation_engine.dart';
import 'package:tatica_manager/game/finance/finance_engine.dart';

void main() {
  final career = CareerFactory.create(
    careerId: 'fixture-finance',
    careerName: 'Finanças',
    manager: const ManagerProfile(displayName: 'Teste'),
    userClubId: clubSeeds.first.id,
  );

  test('lançamentos da partida usam sua data e conciliam o caixa', () {
    final fixture = career.nextUserFixture!;
    final result = FinanceEngine.settlePlayedFixture(
      career: career,
      clubs: career.clubs,
      fixtures: [
        for (final item in career.fixtures)
          if (item.id == fixture.id)
            item.copyWith(played: true, score: const MatchScore(1, 0))
          else
            item,
      ],
      fixture: fixture,
    );
    final updated = result.clubs.firstWhere((c) => c.id == career.userClubId);
    expect(result.transactions, isNotEmpty);
    expect(result.transactions.every((t) => t.createdAt == fixture.date), isTrue);
    expect(result.transactions.map((t) => t.id).toSet().length,
        result.transactions.length);
    expect(updated.money, career.userClub.money +
        result.transactions.fold<int>(0, (sum, t) => sum + t.amount));
    expect(result.transactions.map((t) => t.kind), isNot(contains(FinanceKind.wages)));
    final opponentId = fixture.homeClubId == career.userClubId
        ? fixture.awayClubId : fixture.homeClubId;
    final opponent = result.clubs.firstWhere((c) => c.id == opponentId);
    expect(opponent.sponsorships.where((c) => c.isActiveIn(career.season)),
        isNotEmpty);
    expect(opponent.money, isNot(career.clubs.firstWhere((c) => c.id == opponentId).money));
  });

  test('calendário CPU liquida jogos novos sem duplicar cobranças', () {
    final date = career.nextUserFixture!.date;
    final advanced = CompetitionSimulationEngine.resolveCpuFixturesThroughDate(
      career, throughDate: date,
    );
    expect(advanced.userClub.money, career.userClub.money);
    expect(advanced.finances, career.finances);
    final cpuMatches = advanced.fixtures.where((f) => f.played);
    expect(cpuMatches, isNotEmpty);
    for (final fixture in cpuMatches) {
      for (final id in [fixture.homeClubId, fixture.awayClubId]) {
        final before = career.clubs.firstWhere((c) => c.id == id);
        final after = advanced.clubs.firstWhere((c) => c.id == id);
        expect(after.money, isNot(before.money));
      }
    }
    final repeated = CompetitionSimulationEngine.resolveCpuFixturesThroughDate(
      advanced, throughDate: date,
    );
    expect(repeated.clubs.map((c) => c.money), advanced.clubs.map((c) => c.money));
  });
}
