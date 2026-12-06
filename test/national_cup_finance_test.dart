import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/finance/finance.dart';
import 'package:tatica_manager/domain/match/match_models.dart';
import 'package:tatica_manager/domain/season/competition_season_record.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/competition/national_cup_progress.dart';
import 'package:tatica_manager/game/finance/finance_engine.dart';
import 'package:tatica_manager/game/finance/national_cup_finance_engine.dart';

void main() {
  test('cotas oficiais por fase e divisão; final por pênaltis', () {
    const phases = ['phase-1','phase-2','phase-3','phase-4','phase-5','round-16','quarterfinal','semifinal'];
    expect(phases.map((p) => NationalCupFinanceEngine.participationGrant(p, seriesB: false)),
      [400000,830000,950000,1070000,2000000,3000000,4000000,9000000]);
    expect(phases.map((p) => NationalCupFinanceEngine.participationGrant(p, seriesB: true)),
      [400000,1380000,1530000,1680000,2000000,3000000,4000000,9000000]);
    final f = MatchFixture(id:'final', round:9, homeClubId:'a', awayClubId:'b', date:DateTime(2026,12,6),
      competitionId:'br-national-cup', stageId:'final', played:true, score:const MatchScore(1,1),
      penaltyScore:const MatchScore(3,4), neutralVenue:true);
    expect(NationalCupFinanceEngine.finalPrize(f,'a'), 34000000);
    expect(NationalCupFinanceEngine.finalPrize(f,'b'), 78000000);
    expect(NationalCupFinanceEngine.finalPrize(f,'c'), 0);
    expect(NationalCupFinanceEngine.gateShare('final',10001,home:true),0);
    expect(NationalCupFinanceEngine.gateShare('phase-1',10001,home:true),6000);
    expect(NationalCupFinanceEngine.gateShare('phase-1',10001,home:false),4001);
    expect(NationalCupFinanceEngine.gateShare('phase-5',10001,home:true),10001);
    expect(NationalCupFinanceEngine.gateShare('phase-5',10001,home:false),0);
  });
  test('caixa dos dois clubes, segunda perna sem nova cota e replay protegido', () {
    final state = CareerFactory.create(careerId:'finance-cup', careerName:'Teste',
      manager:const ManagerProfile(displayName:'Teste'), userClubId:'br-club-001');
    final a = state.userClub;
    final b = state.clubs.firstWhere((c) => c.id != a.id);
    final first = MatchFixture(id:'cup-test-1',round:5,homeClubId:a.id,awayClubId:b.id,
      date:DateTime(2026,4,22),competitionId:'br-national-cup',stageId:'phase-5',tieId:'G001');
    final second = MatchFixture(id:'cup-test-2',round:5,homeClubId:b.id,awayClubId:a.id,
      date:DateTime(2026,4,29),competitionId:'br-national-cup',stageId:'phase-5',tieId:'G001',leg:2);
    final played = first.copyWith(played:true,score:const MatchScore(1,0));
    final initial = state.copyWith(fixtures:[first,second]);
    final result = FinanceEngine.settlePlayedFixture(career:initial,clubs:initial.clubs,
      fixtures:[played,second],fixture:first);
    final gate = NationalCupFinanceEngine.netGate(a,first);
    expect(result.clubs.firstWhere((c)=>c.id==a.id).money,a.money+2000000+gate);
    expect(result.clubs.firstWhere((c)=>c.id==b.id).money,b.money+2000000);
    expect(result.transactions.where((t)=>t.kind==FinanceKind.prizeMoney).single.amount,2000000);
    expect(result.transactions.any((t)=>t.kind==FinanceKind.tvRights || t.kind==FinanceKind.sponsorship),isFalse);
    final saved = initial.copyWith(clubs:result.clubs,fixtures:[played,second]);
    final returnLeg = second.copyWith(played:true,score:const MatchScore(0,0));
    final next = FinanceEngine.settlePlayedFixture(career:saved,clubs:saved.clubs,
      fixtures:[played,returnLeg],fixture:second);
    expect(next.transactions,isEmpty);
    expect(next.clubs.firstWhere((c)=>c.id==b.id).money,b.money+2000000+NationalCupFinanceEngine.netGate(b,second));
    final replay = FinanceEngine.settlePlayedFixture(career:saved,clubs:saved.clubs,
      fixtures:[played,second],fixture:first);
    expect(replay.transactions,isEmpty);
    expect(replay.clubs.map((c)=>c.money),saved.clubs.map((c)=>c.money));
  });
  test('histórico por faixas de eliminação e não por classificação de liga', () {
    final record = CompetitionSeasonRecord(season:2026,competitionId:'br-national-cup',
      rankedClubIds:List.generate(126,(i)=>'c$i'),promotedClubIds:const []);
    expect(NationalCupProgress.historicalPhase(record,'c0'),'Campeão');
    expect(NationalCupProgress.historicalPhase(record,'c1'),'Vice-campeão');
    expect(NationalCupProgress.historicalPhase(record,'c3'),'Semifinais');
    expect(NationalCupProgress.historicalPhase(record,'c4'),'Quartas de final');
    expect(NationalCupProgress.historicalPhase(record,'c125'),'Primeira fase');
    expect(NationalCupProgress.historicalPhase(record,'missing'),'Não participou');
  });
}
