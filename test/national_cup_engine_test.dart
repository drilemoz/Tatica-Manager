import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/domain/season/competition_state.dart';
import 'package:tatica_manager/game/competition/national_cup_engine.dart';
import 'package:tatica_manager/game/competition/national_cup_qualification.dart';
import 'package:tatica_manager/game/competition/competition_match_result_engine.dart';

void main() {
  final ids = List.generate(156, (i) => 'club-$i');
  final plan = NationalCupQualification.provisional(rankedClubIds: ids,
    seriesAIds: ids.take(20).toList(), specialCandidates: [ids[55],ids[100]], seed: 123);
  test('qualificação congelada e serializável, sem duplicidade', () {
    final copy = NationalCupQualification.fromJson(jsonDecode(jsonEncode(plan.toJson())) as Map<String,dynamic>);
    expect(copy.entries, plan.entries);
    expect(copy.entries.values.expand((v) => v).toSet(), hasLength(126));
    expect(copy.entries['phase-5'], ids.take(20));
    expect(copy.entries['phase-3'], containsAll([ids[55],ids[100]]));
  });
  test('nove fases completas, 155 jogos, progresso e calendário global', () {
    final league = MatchFixture(id:'league',round:1,homeClubId:plan.entries['phase-1']!.first,
      awayClubId:ids.first,date:DateTime(2026,2,18,16));
    final fixtures = <MatchFixture>[league];
    final initial = CompetitionSeasonState(competitionId: NationalCupEngine.rules.competitionId,
      participantClubIds: plan.entries.values.expand((v) => v).toList());
    for (var i=0;i<9;i++) {
      final phase = NationalCupEngine.rules.phases[i];
      final next = NationalCupEngine.nextPhase(plan,fixtures,notBefore:DateTime(2026,1,1));
      expect(next,hasLength(phase.matches));
      fixtures.addAll(next);
      expect(NationalCupEngine.nextPhase(plan,fixtures,notBefore:DateTime(2026,1,1)),isEmpty);
      for (var j=fixtures.length-next.length;j<fixtures.length;j++) {
        final f=fixtures[j];
        final played=f.copyWith(played:true,score:const MatchScore(0,0),
          penaltyScore:f.leg==phase.legs?const MatchScore(5,4):null);
        fixtures[j]=MatchFixture.fromJson(played.toJson());
      }
      expect(NationalCupEngine.phaseWinners(i,fixtures),hasLength(phase.ties));
      expect(NationalCupEngine.rebuild(initial,fixtures).completed,i==8);
    }
    expect(fixtures,hasLength(156));
    expect(fixtures.map((f)=>f.id).toSet(),hasLength(156));
    expect(NationalCupEngine.champion(fixtures),isNotNull);
    expect(NationalCupEngine.nextPhase(plan,fixtures,notBefore:DateTime(2026,1,1)),isEmpty);
    for (final id in ids) {
      final games=fixtures.where((f)=>f.homeClubId==id||f.awayClubId==id).toList()..sort((a,b)=>a.date.compareTo(b.date));
      for(var i=1;i<games.length;i++) {
        expect(games[i].date.difference(games[i-1].date).inDays,greaterThanOrEqualTo(3));
      }
    }
    expect(fixtures.first.date,league.date);
  });
  test('empate exige pênaltis; gols fora não decidem', () {
    final f=NationalCupEngine.nextPhase(plan,[],notBefore:DateTime(2026,1,1)).first;
    final draw=f.copyWith(played:true,score:const MatchScore(1,1));
    expect(NationalCupEngine.winner([draw],1),isNull);
    final result=MatchResult(fixtureId:f.id,homeClubId:f.homeClubId,awayClubId:f.awayClubId,
      score:const MatchScore(1,1),events:const [],statistics:MatchStatistics.fromJson({}),seed:5);
    final recorded=CompetitionMatchResultEngine.record(f,result,[]);
    expect(recorded.penaltyScore,isNotNull);
    expect(NationalCupEngine.winner([recorded],1),isNotNull);
    final first=f.copyWith(played:true,score:const MatchScore(2,1));
    final second=MatchFixture(id:'return',round:1,homeClubId:f.awayClubId,awayClubId:f.homeClubId,
      date:f.date.add(const Duration(days:7)),competitionId:f.competitionId,stageId:f.stageId,tieId:f.tieId,
      leg:2,played:true,score:const MatchScore(1,0));
    expect(NationalCupEngine.winner([first,second],2),isNull);
    expect(NationalCupEngine.winner([first,second.copyWith(penaltyScore:const MatchScore(3,4))],2),f.homeClubId);
  });
}
