import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/game/competition/cup_fixture_calendar.dart';
import 'package:tatica_manager/game/competition/national_cup_engine.dart';
import 'package:tatica_manager/game/competition/national_cup_qualification.dart';
import 'package:tatica_manager/game/competition/national_cup_progress.dart';
import 'package:tatica_manager/game/competition/national_cup_career_engine.dart';
import 'package:tatica_manager/game/career/board_objective_engine.dart';
import 'package:tatica_manager/game/finance/finance_engine.dart';
import 'package:tatica_manager/game/finance/national_cup_finance_engine.dart';
import 'package:tatica_manager/game/competition/staged_cup_rules.dart';
import 'national_cup_career_integration_test.dart' as integration;

void main() {
  final ids = List.generate(156, (i) => 'club-$i');
  final plan = NationalCupQualification.provisional(rankedClubIds: ids,
    seriesAIds: ids.take(20).toList(), seed: 42);
  final opening = NationalCupEngine.nextPhase(plan, [], notBefore: DateTime(2026,1,1));
  test('recupera partida futura sem mudar os jogos preservados', () {
    final existing = opening.skip(1).toList();
    final restored = NationalCupEngine.nextPhase(plan, existing, notBefore: DateTime(2026,1,1));
    expect(restored.single.toJson(), opening.first.toJson());
    expect(NationalCupEngine.nextPhase(plan, [...existing,...restored],
      notBefore: DateTime(2026,1,1)), isEmpty);
    expect(() => NationalCupEngine.nextPhase(plan, existing, notBefore: DateTime(2026,3,1)), throwsStateError);
    expect(() => NationalCupEngine.nextPhase(plan, [existing.first,existing.first],
      notBefore: DateTime(2026,1,1)), throwsStateError);
  });
  test('perna recuperada respeita a volta ou ida persistida', () {
    final first = MatchFixture(id:'a',round:5,homeClubId:'x',awayClubId:'y',
      date:DateTime(2026,4,25),competitionId:'br-national-cup',stageId:'phase-5',tieId:'G001');
    final second = MatchFixture(id:'b',round:5,homeClubId:'y',awayClubId:'x',
      date:DateTime(2026,4,29),competitionId:'br-national-cup',stageId:'phase-5',tieId:'G001',leg:2);
    final recovered = CupFixtureCalendar.insert([first],[second],
      earliest:DateTime(2026,4,26),deadline:DateTime(2026,5,5)).single;
    expect(recovered.date, DateTime(2026,5,2,16));
    expect(() => CupFixtureCalendar.insert([second],[first],
      earliest:DateTime(2026,4,25),deadline:DateTime(2026,5,5)), throwsStateError);
    expect(first.date,DateTime(2026,4,25));
  });
  test('congestionamento força nova tentativa sem deslocar liga', () {
    final blockedClub = opening.first.homeClubId;
    final league = <MatchFixture>[
      for (var date = DateTime(2026,2,18); date.isBefore(DateTime(2026,12,1));
          date = date.add(const Duration(days:3)))
        MatchFixture(id:'league-${date.toIso8601String()}',round:1,homeClubId:blockedClub,
          awayClubId:'external',date:date),
    ];
    final recovered = NationalCupEngine.nextPhase(plan,league,notBefore:DateTime(2026,1,1));
    expect(recovered,hasLength(14));
    expect(recovered.singleWhere((f)=>f.id==opening.first.id).date.isBefore(DateTime(2026,2,18)),isTrue);
    expect(league.first.date,DateTime(2026,2,18));
  });
  test('estádio neutro não usa o patrimônio do mandante e sobrevive ao JSON', () {
    final f = MatchFixture(id:'final',round:9,homeClubId:'x',awayClubId:'y',
      date:DateTime(2026,12,6),competitionId:'br-national-cup',stageId:'final',neutralVenue:true);
    expect(MatchFixture.fromJson(f.toJson()).venueLabel('Estádio do clube'),'Estádio Nacional — Brasília');
    expect(f.copyWith(date:DateTime(2027,12,5)).venueLabel('Estádio do clube'),'Estádio neutro da federação');
    expect(f.copyWith(neutralVenue:false).venueLabel('Estádio do clube'),'Estádio do clube');
  });
  test('diretoria: bônus/penalidade de Copa não se acumula; save sem Copa neutro', () {
    final legacy = integration.create(cup:false);
    expect(NationalCupProgress.confidenceAdjustment(legacy,legacy.userClubId),0);
    var state = integration.create();
    final first = state.fixturesForCompetition(NationalCupCareerEngine.id).first;
    final leagueId = state.nationalLeagueIdForClub(first.awayClubId);
    final league = state.competitionStateFor(leagueId);
    state = state.copyWith(userClubId:first.awayClubId,primaryCompetitionId:leagueId,
      competitionStates:[for (final c in state.competitionStates)
        if (c.competitionId == leagueId) league.copyWith(standings:league.standings.map((r) =>
          r.clubId == first.awayClubId ? r.copyWith(played:1) : r).toList()) else c]);
    expect(NationalCupProgress.confidenceAdjustment(state,state.userClubId),0);
    final fixtures = state.fixtures.map((f) => f.id == first.id ? f.copyWith(played:true,score:const MatchScore(1,0)) : f).toList();
    state = state.copyWith(fixtures:fixtures);
    expect(NationalCupProgress.confidenceAdjustment(state,state.userClubId),-5);
    final evaluated = BoardObjectiveEngine.evaluate(state);
    final withoutCup = state.copyWith(competitionStates:state.competitionStates.where((c) =>
      c.competitionId != NationalCupCareerEngine.id).toList());
    // Evaluate against the exact same league/finances, avoiding clamp edges.
    expect(evaluated.currentConfidence, lessThanOrEqualTo(BoardObjectiveEngine.evaluate(withoutCup).currentConfidence));
    expect(BoardObjectiveEngine.evaluate(state.copyWith(boardObjective:evaluated)).currentConfidence,evaluated.currentConfidence);
  });
  test('liquidação sintética integral da Copa por três temporadas', () {
    final base = integration.create(cup:false);
    final ranked = base.clubs.map((c)=>c.id).toList();
    for (final year in [2026,2027,2028]) {
      final q = NationalCupQualification.provisional(rankedClubIds:ranked,
        seriesAIds:base.clubIdsForCompetition('br-series-a').toList(),seed:year,season:year);
      var state = base.copyWith(season:year,fixtures:[],currentDate:DateTime(year,1,1));
      final rules = NationalCupRules.forSeason(year);
      final startCash = state.clubs.fold<int>(0,(sum,c)=>sum+c.money);
      var expected = 0;
      for (var i=0;i<rules.phases.length;i++) {
        final next = NationalCupEngine.nextPhase(q,state.fixtures,notBefore:DateTime(year,1,1));
        state = state.copyWith(fixtures:[...state.fixtures,...next]);
        for (final f in next) {
          final played = f.copyWith(played:true,score:const MatchScore(1,0),
            penaltyScore:f.leg==rules.phases[i].legs && rules.phases[i].legs==2 ? const MatchScore(4,3) : null);
          final all = state.fixtures.map((g)=>g.id==f.id?played:g).toList();
          final home = state.clubs.firstWhere((c)=>c.id==f.homeClubId);
          expected += NationalCupFinanceEngine.netGate(home,f);
          if (f.stageId=='final') {
            expected += 112000000;
          } else if (f.leg==1) {
            for (final id in [f.homeClubId,f.awayClubId]) {
              expected += NationalCupFinanceEngine.participationGrant(f.stageId,
                seriesB:state.nationalLeagueIdForClub(id)=='br-series-b');
            }
          }
          final settled = FinanceEngine.settlePlayedFixture(career:state,clubs:state.clubs,fixtures:all,fixture:f);
          state = state.copyWith(clubs:settled.clubs,fixtures:all,finances:[...state.finances,...settled.transactions]);
          final replay = FinanceEngine.settlePlayedFixture(career:state,clubs:state.clubs,fixtures:all,fixture:f);
          expect(replay.transactions,isEmpty);
        }
      }
      expect(state.fixtures,hasLength(rules.totalMatches));
      expect(state.clubs.fold<int>(0,(sum,c)=>sum+c.money)-startCash,expected);
      expect(NationalCupEngine.champion(state.fixtures),isNotNull);
    }
  },timeout:const Timeout(Duration(minutes:5)));

}
