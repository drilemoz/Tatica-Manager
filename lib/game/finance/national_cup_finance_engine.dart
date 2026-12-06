import 'dart:math';
import '../../domain/club/club.dart';
import '../../domain/match/match_models.dart';
import '../competition/national_cup_engine.dart';
import '../stadium/stadium_engine.dart';

/// CBF 04/02/2026 and REC arts. 26–32, 38. Subsequent seasons reuse
/// the 2026 amounts provisionally. No additional league TV or sponsorship.
abstract final class NationalCupFinanceEngine {
  static int participationGrant(String stage, {required bool seriesB}) => switch (stage) {
    'phase-1' => 400000,
    'phase-2' => seriesB ? 1380000 : 830000,
    'phase-3' => seriesB ? 1530000 : 950000,
    'phase-4' => seriesB ? 1680000 : 1070000,
    'phase-5' => 2000000,
    'round-16' => 3000000,
    'quarterfinal' => 4000000,
    'semifinal' => 9000000,
    _ => 0,
  };

  static int finalPrize(MatchFixture played, String clubId) {
    if (played.stageId != 'final' ||
        (clubId != played.homeClubId && clubId != played.awayClubId)) {
      return 0;
    }
    final winner = NationalCupEngine.winner([played], 1);
    if (winner == null) return 0;
    return winner == clubId ? 78000000 : 34000000;
  }

  /// A single shared net gate. The 20% deduction and 20% half-price
  /// attendance are game assumptions, not published RGC rates.
  static int netGate(Club home, MatchFixture fixture) {
    if (fixture.neutralVenue || fixture.stageId == 'final') return 0;
    final price = max(30, home.stadium.ticketPrice);
    final pricing = home.copyWith(stadium: home.stadium.copyWith(ticketPrice: price));
    final attendance = StadiumEngine.attendanceFor(club: pricing, tablePosition: 10);
    final half = attendance ~/ 5;
    final gross = (attendance - half) * price + half * (price ~/ 2);
    return gross * 80 ~/ 100;
  }

  static int gateShare(String stage, int net, {required bool home}) {
    if (stage == 'final') return 0;
    if (const ['phase-1', 'phase-2', 'phase-3', 'phase-4'].contains(stage)) {
      final host = net * 60 ~/ 100;
      return home ? host : net - host;
    }
    return home ? net : 0;
  }
}
