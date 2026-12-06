import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/data/competition_catalog.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/finance/finance.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/domain/season/career_state.dart';
import 'package:tatica_manager/domain/season/competition_state.dart';
import 'package:tatica_manager/domain/season/league_loading.dart';
import 'package:tatica_manager/game/career/board_objective_engine.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/competition/competition_match_result_engine.dart';
import 'package:tatica_manager/game/competition/group_knockout_progression_engine.dart';
import 'package:tatica_manager/game/competition/group_knockout_schedule_engine.dart';
import 'package:tatica_manager/game/competition/reserve_club_pool.dart';
import 'package:tatica_manager/game/finance/finance_engine.dart';
import 'package:tatica_manager/game/finance/sponsorship_engine.dart';

void main() {
  final d = CompetitionCatalog.seriesById('br-series-d');
  final clubs = seriesDClubSeeds2026.map((s) => s.toClub()).toList();
  final opening = GroupKnockoutScheduleEngine.opening(competition: d,
      orderedClubIds: d.clubIds, clubs: clubs, season: 2026);
  final userId = opening.first.awayClubId;
  // Synthetic D state: the public career selector remains intentionally locked.
  final legacy = CareerFactory.create(careerId: 'd-admin', careerName: 'Teste',
      manager: const ManagerProfile(displayName: 'Teste'), userClubId: 'br-club-001');
  final initial = legacy.copyWith(primaryCompetitionId: d.id, userClubId: userId,
      clubs: clubs, fixtures: opening, finances: [], competitionHistory: [],
      leagueSetup: CareerLeagueSetup(competitions: {d.id: LeagueLoadLevel.full}),
      competitionStates: [CompetitionSeasonState(competitionId: d.id,
          participantClubIds: d.clubIds)]);
  MatchFixture draw(MatchFixture f, List<MatchFixture> previous) =>
    CompetitionMatchResultEngine.record(f, MatchResult(fixtureId: f.id,
      homeClubId: f.homeClubId, awayClubId: f.awayClubId, score: const MatchScore(0, 0),
      events: const [], statistics: MatchStatistics.fromJson({}), seed: 27), previous);

  test('cotas e patrocínios em ambas as equipes; fase paga apenas uma vez', () {
    final sponsorClub = initial.userClub.copyWith(sponsorships: SponsorshipEngine.defaultContracts(
      initial.userClub, season: 2026, competitionId: d.id));
    final state = initial.copyWith(clubs: clubs.map((c) => c.id == userId ? sponsorClub : c).toList());
    final first = opening.first;
    final games = opening.map((f) => f.id == first.id ? draw(f, []) : f).toList();
    final paid = FinanceEngine.settlePlayedFixture(career: state, clubs: state.clubs,
        fixtures: games, fixture: first);
    expect(paid.transactions.where((t) => t.kind == FinanceKind.prizeMoney).single.amount, 500000);
    expect(paid.transactions.where((t) => t.kind == FinanceKind.sponsorship), isNotEmpty);
    expect(paid.transactions.where((t) => t.kind == FinanceKind.tvRights), isEmpty);
    expect(paid.clubs.singleWhere((c) => c.id == first.homeClubId).money,
        greaterThan(clubs.singleWhere((c) => c.id == first.homeClubId).money + 500000));
    final next = games.firstWhere((f) => !f.played && (f.homeClubId == userId || f.awayClubId == userId));
    final games2 = games.map((f) => f.id == next.id ? draw(f, games) : f).toList();
    final paid2 = FinanceEngine.settlePlayedFixture(career: state, clubs: paid.clubs,
        fixtures: games2, fixture: next);
    expect(paid2.transactions.where((t) => t.kind == FinanceKind.prizeMoney), isEmpty);
    final saved = state.copyWith(fixtures: games2, clubs: paid2.clubs);
    expect(FinanceEngine.settlePlayedFixture(career: saved, clubs: saved.clubs,
        fixtures: games2, fixture: next).transactions, isEmpty);
  });

  test('eliminatória paga cota apenas na ida e não repete patrocínio', () {
    final playedOpening = opening.map((f) => draw(f, [])).toList();
    final next = GroupKnockoutProgressionEngine.nextFixtures(competition: d,
      orderedClubIds: d.clubIds, clubs: clubs, fixtures: playedOpening,
      season: 2026, currentDate: DateTime(2026, 4, 5));
    final first = next.first;
    final second = next.singleWhere((f) => f.tieId == first.tieId && f.leg == 2);
    final state = initial.copyWith(userClubId: first.awayClubId,
      fixtures: [...playedOpening, ...next]);
    final games = state.fixtures.map((f) => f.id == first.id ? draw(f, playedOpening) : f).toList();
    final paid = FinanceEngine.settlePlayedFixture(career: state, clubs: state.clubs,
        fixtures: games, fixture: first);
    expect(paid.transactions.where((t) => t.kind == FinanceKind.prizeMoney).single.amount, 100000);
    expect(paid.transactions.where((t) => t.kind == FinanceKind.sponsorship), isEmpty);
    final games2 = games.map((f) => f.id == second.id ? draw(f, games) : f).toList();
    final paid2 = FinanceEngine.settlePlayedFixture(career: state, clubs: paid.clubs,
        fixtures: games2, fixture: second);
    expect(paid2.transactions.where((t) => t.kind == FinanceKind.prizeMoney), isEmpty);
    expect(paid2.transactions.where((t) => t.kind == FinanceKind.sponsorship), isEmpty);
  });

  test('histórico definitivo D sem pagamento anual duplicado', () {
    final games = opening.map((f) => draw(f, [])).toList();
    expect(FinanceEngine.settleLeaguePrizes(initial.copyWith(fixtures: games)).competitionHistory, isEmpty);
    for (final count in [64, 32, 16, 8, 8, 2]) {
      final scheduled = GroupKnockoutProgressionEngine.nextFixtures(competition: d,
        orderedClubIds: d.clubIds, clubs: clubs, fixtures: games, season: 2026,
        currentDate: DateTime(2026, 4, 5));
      expect(scheduled, hasLength(count));
      for (final f in scheduled) { games.add(draw(f, games)); }
    }
    final state = initial.copyWith(fixtures: games);
    final closed = FinanceEngine.settleLeaguePrizes(state);
    final result = closed.competitionHistory.single;
    expect(result.promotedClubIds, hasLength(6));
    expect(result.rankedClubIds, hasLength(96));
    expect(closed.clubs.map((c) => c.money), state.clubs.map((c) => c.money));
    final restored = CareerState.fromJson(closed.toJson());
    expect(restored.competitionHistory.single.toJson(), result.toJson());
    expect(FinanceEngine.settleLeaguePrizes(restored), same(restored));
  });

  test('metas da diretoria e reposição sem recriar clubes', () {
    final favorite = initial.copyWith(clubs: clubs.map((c) => c.id == userId ? c.copyWith(reputation: 100) : c).toList());
    expect(BoardObjectiveEngine.create(favorite).targetLabel, 'Conquistar o acesso');
    final ids = ReserveClubPool.candidateIds.take(4).toList();
    expect(ReserveClubPool.candidateIds.intersection(clubSeeds.map((s) => s.id).toSet()), isEmpty);
    final prepared = ReserveClubPool.prepare(qualifiedIds: ids, activeClubIds: d.clubIds.toSet(),
      registeredClubs: clubs, registeredManagers: [], season: 2027);
    expect(prepared.clubs, hasLength(4));
    expect(prepared.clubs.expand((c) => c.squad).map((p) => p.id).toSet(), hasLength(96));
    expect(prepared.managers, hasLength(4));
    final reused = ReserveClubPool.prepare(qualifiedIds: ids, activeClubIds: d.clubIds.toSet(),
      registeredClubs: [...clubs, ...prepared.clubs], registeredManagers: prepared.managers, season: 2028);
    expect(reused.clubs, isEmpty);
    expect(reused.managers, isEmpty);
    expect(() => ReserveClubPool.prepare(qualifiedIds: ids, activeClubIds: {ids.first},
      registeredClubs: clubs, registeredManagers: [], season: 2027), throwsStateError);
  });
}
