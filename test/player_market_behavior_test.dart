import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/domain/player/player.dart';
import 'package:tatica_manager/game/match/match_career_impact_engine.dart';
import 'package:tatica_manager/game/player/player_market_behavior_engine.dart';
import 'loan_finance_regression_test.dart' as fixtures;

void main() {
  test('valor muda somente na quinta participação, com limites e efeito da idade', () {
    final player = fixtures.fixture().userClub.squad.first.copyWith(marketValue: 1000000, age: 22, overall: 70, potential: 82);
    const ratings = [9.0, 9.0, 9.0, 9.0, 9.0];
    expect(PlayerMarketBehaviorEngine.afterAppearance(player, const PlayerSeasonStats(appearances: 4), ratings), 1000000);
    expect(PlayerMarketBehaviorEngine.afterAppearance(player, const PlayerSeasonStats(appearances: 5), ratings), 1035000);
    expect(PlayerMarketBehaviorEngine.afterAppearance(player, const PlayerSeasonStats(appearances: 5), List.filled(5, 3.0)), 975000);
    expect(PlayerMarketBehaviorEngine.nextSeasonValue(player, 70, 23), 1030000);
    expect(PlayerMarketBehaviorEngine.nextSeasonValue(player, 70, 34), 880000);
  });

  test('contador persiste, é retrocompatível e reinicia na troca de clube', () {
    final player = fixtures.fixture().userClub.squad.first;
    final waiting = player.copyWith(matchesWithoutOpportunity: 5);
    expect(Player.fromJson(waiting.toJson()).matchesWithoutOpportunity, 5);
    expect(Player.fromJson(waiting.toJson()..remove('matchesWithoutOpportunity')).matchesWithoutOpportunity, 0);
    expect(waiting.copyWith(clubId: 'new-club').matchesWithoutOpportunity, 0);
    expect(PlayerMarketBehaviorEngine.wantsMoreMinutes(waiting), isTrue);
    expect(PlayerMarketBehaviorEngine.missedOpportunity(waiting, eligible: false), 5);
    expect(PlayerMarketBehaviorEngine.missedOpportunity(waiting.copyWith(matchesWithoutOpportunity: 30), eligible: true), 30);
  });

  test('reputação e busca por espaço afetam a aceitação salarial', () {
    final state = fixtures.fixture();
    final seller = state.userClub.copyWith(reputation: 90);
    final buyer = state.clubs.last.copyWith(reputation: 55);
    final player = seller.squad.first.copyWith(morale: 70, listed: false,
      matchesWithoutOpportunity: 0, contract: seller.squad.first.contract.copyWith(salary: 100000));
    final waiting = player.copyWith(matchesWithoutOpportunity: 15, morale: 30, listed: true);
    expect(PlayerMarketBehaviorEngine.moveInterest(waiting, buyer, seller), greaterThan(PlayerMarketBehaviorEngine.moveInterest(player, buyer, seller)));
    expect(PlayerMarketBehaviorEngine.minimumSalary(waiting, buyer, seller), lessThan(PlayerMarketBehaviorEngine.minimumSalary(player, buyer, seller)));
  });

  test('pós-jogo conta apenas atleta apto e reinicia quando participa', () {
    final state = fixtures.fixture();
    final original = state.userClub;
    final player = original.squad.first.copyWith(condition: 100, clearInjury: true,
      discipline: const PlayerDiscipline(), matchesWithoutOpportunity: 4);
    final home = original.copyWith(squad: [player, ...original.squad.skip(1)]);
    final away = state.clubs.firstWhere((c) => c.id != home.id);
    final result = MatchResult(fixtureId: 'test', homeClubId: home.id, awayClubId: away.id,
      score: const MatchScore(0, 0), events: const [], statistics: MatchStatistics.fromJson({}), seed: 1);
    Player apply(Player target, {bool plays = false, bool suspended = false}) {
      final impact = MatchCareerImpactEngine.apply(
        clubs: [home.copyWith(squad: [target, ...home.squad.skip(1)]), away], result: result,
        participantsByClub: {home.id: {if (plays) target.id}}, startersByClub: const {},
        competitionPlayerStats: const {}, competitionPlayerDiscipline: {
          if (suspended) target.id: const PlayerDiscipline(suspendedRounds: 1),
        });
      return impact.clubs.first.squad.first;
    }
    expect(apply(player).matchesWithoutOpportunity, 5);
    expect(apply(player, suspended: true).matchesWithoutOpportunity, 4);
    expect(apply(player.copyWith(injury: const PlayerInjury(name: 'Teste', roundsRemaining: 1))).matchesWithoutOpportunity, 4);
    expect(apply(player, plays: true).matchesWithoutOpportunity, 0);
  });
}
