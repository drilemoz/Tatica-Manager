import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/domain/career/manager_profile.dart';
import 'package:tatica_manager/domain/player/player.dart';
import 'package:tatica_manager/game/career/career_factory.dart';
import 'package:tatica_manager/game/cpu/cpu_financial_recovery_engine.dart';
import 'package:tatica_manager/game/cpu/cpu_squad_needs_engine.dart';
import 'package:tatica_manager/game/transfer/transfer_engine.dart';

void main() {
  test('CPU em crise lista excedentes sem inventar receita ou alterar contratos', () {
    final initial = CareerFactory.create(
      careerId: 'recovery-test', careerName: 'Teste',
      manager: const ManagerProfile(displayName: 'Teste'),
      userClubId: clubSeeds.first.id,
    );
    final base = initial.clubs[1];
    final reserve = base.squad.lastWhere((p) => p.primaryPosition == PlayerPosition.gol);
    final distressed = base.copyWith(money: -1000000, squad: [
      for (final player in base.squad)
        if (player.id == reserve.id)
          player.copyWith(overall: 50, potential: 51, age: 33, listed: false,
            contract: player.contract.copyWith(salary: base.payroll))
        else player,
    ]);
    var state = initial.copyWith(
      currentDate: DateTime(2026, 4, 13), // segunda-feira
      clubs: [for (final club in initial.clubs)
        if (club.id == distressed.id) distressed else club],
    );
    final original = state;
    for (var week = 0; week < 6; week++) {
      state = CpuFinancialRecoveryEngine.review(state.copyWith(
        currentDate: DateTime(2026, 4, 13 + 7 * week),
      ));
    }
    final reviewed = state.clubs.firstWhere((club) => club.id == distressed.id);
    final listed = reviewed.squad.where((player) => player.listed).toList();
    expect(listed, isNotEmpty);
    expect(listed.length, lessThanOrEqualTo(CpuFinancialRecoveryEngine.maximumListed));
    expect(reviewed.squad.length - listed.length,
        greaterThanOrEqualTo(TransferEngine.minimumSquadSize));
    for (final position in listed.map((player) => player.primaryPosition).toSet()) {
      expect(reviewed.squad.where((player) =>
          player.primaryPosition == position && !player.listed).length,
          greaterThanOrEqualTo(CpuSquadNeedsEngine.minimumDepthFor(position)));
    }
    expect(reviewed.money, distressed.money);
    expect(reviewed.payroll, distressed.payroll);
    expect(reviewed.transferBudget, distressed.transferBudget);
    expect(state.userClub.toJson(), original.userClub.toJson());
    expect(state.finances, original.finances);
    expect(listed.every((player) => player.loan == null), isTrue);
  });

  test('clube saudável e elenco mínimo não são obrigados a vender', () {
    final initial = CareerFactory.create(
      careerId: 'recovery-protection', careerName: 'Teste',
      manager: const ManagerProfile(displayName: 'Teste'),
      userClubId: clubSeeds.first.id,
    );
    final healthy = initial.clubs[1].copyWith(money: 1000000000);
    final small = initial.clubs[2].copyWith(money: -1000000,
      squad: initial.clubs[2].squad.take(20).toList());
    final state = initial.copyWith(currentDate: DateTime(2026, 4, 13),
      clubs: [for (final club in initial.clubs)
        if (club.id == healthy.id) healthy else if (club.id == small.id) small else club]);
    final result = CpuFinancialRecoveryEngine.review(state);
    expect(result.clubs[1].toJson(), healthy.toJson());
    expect(result.clubs[2].toJson(), small.toJson());
    final tuesday = state.copyWith(currentDate: DateTime(2026, 4, 14));
    expect(CpuFinancialRecoveryEngine.review(tuesday), same(tuesday));
  });
}
