import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/competition_catalog.dart';
import 'package:tatica_manager/domain/club/club_identity.dart';
import 'package:tatica_manager/domain/season/league_loading.dart';
import 'package:tatica_manager/game/career/career_league_planner.dart';
import 'package:tatica_manager/game/club/club_identity_engine.dart';
import 'package:tatica_manager/game/club/club_pack_importer.dart';
import 'package:tatica_manager/game/competition/competition_schedule_engine.dart';

void main() {
  const cId = 'br-series-c';

  test('Série C cadastra fases e expansão planejada com motor de turno único', () {
    final c = CompetitionCatalog.seriesById(cId);
    final rules = c.divisionRules!;
    final groups = rules.promotionGroups!;
    expect(c.clubIds, hasLength(20));
    expect(c.openingLeagueFormat, CompetitionFormat.leagueSingleRoundRobin);
    expect(groups.seedRanks, [[1, 4, 5, 8], [2, 3, 6, 7]]);
    expect(groups.roundTrips, 2);
    expect(groups.finalLegs, 2);
    expect(rules.promotionPlaces, 4);
    expect(rules.relegationPlaces, 2);
    expect(c.plannedParticipantCount(2026), 20);
    expect(c.plannedParticipantCount(2027), 24);
    expect(c.plannedParticipantCount(2029), 28);
    expect(c.careerEnabled, isTrue);
    expect(CompetitionScheduleEngine.canGenerate(c), isTrue);
    for (final preset in CareerWorldPreset.values) {
      final setup = CareerLeaguePlanner.forPreset(userClubId: 'br-club-021', preset: preset);
      expect(setup.isLoaded(cId), isTrue);
      expect(CareerLeaguePlanner.activeClubIds(setup), hasLength(preset == CareerWorldPreset.broad ? 156 : 60));
    }
  });

  test('migração do banco A+B preserva personalizações e acrescenta C', () {
    final old = ClubIdentityEngine.defaultPackFor(ClubIdentityEngine.defaultClubIds.take(40));
    final edited = ClubIdentityPack(
      name: 'Meu banco',
      clubs: [old.clubs.first.copyWith(name: 'Clube Particular', shortName: 'TC41'), ...old.clubs.skip(1)],
      managers: old.managers,
      freeAgents: old.freeAgents,
    );
    final upgraded = ClubIdentityEngine.upgradeStoredDefaultPack(edited);
    expect(upgraded.clubs, hasLength(156));
    expect(upgraded.clubs.first.name, 'Clube Particular');
    expect(upgraded.clubs.first.shortName, 'TC41');
    expect(upgraded.clubs.map((club) => club.shortName).toSet(), hasLength(156));
    expect(upgraded.clubs.take(40).expand((club) => club.players!).map((player) => player.id), edited.clubs.expand((club) => club.players!).map((player) => player.id));
    expect(upgraded.managers, hasLength(156));
    expect(upgraded.freeAgents!.map((player) => player.id), old.freeAgents!.map((player) => player.id));
    expect(ClubIdentityEngine.upgradeStoredDefaultPack(upgraded).clubs.map((club) => club.toJson()), upgraded.clubs.map((club) => club.toJson()));
  });

  test('importação de C e de A+B preserva as divisões não selecionadas', () {
    ClubIdentityPack read(String file) => ClubPackImporter.decodeBytes(File('assets/data/$file').readAsBytesSync());
    final base = ClubIdentityEngine.defaultPack();
    final c = ClubIdentityEngine.mergeDivisionPack(base, read('brasileirao_serie_c_2026.tmpack'));
    expect(c.clubs[40].name, 'Ferroviária');
    expect(c.clubs.take(40).map((club) => club.toJson()), ClubIdentityEngine.normalizeAndValidatePack(base).clubs.take(40).map((club) => club.toJson()));
    final a = read('brasileirao_2026.tmpack');
    final b = read('brasileirao_serie_b_2026.tmpack');
    final combined = ClubIdentityEngine.mergeDivisionPack(c, ClubIdentityPack(clubs: [...a.clubs, ...b.clubs]));
    expect(combined.clubs.first.name, 'Flamengo');
    expect(combined.clubs[20].name, 'América-MG');
    expect(combined.clubs.skip(40).map((club) => club.toJson()), c.clubs.skip(40).map((club) => club.toJson()));
    expect(combined.clubs.expand((club) => club.players!).map((player) => player.id).toSet(), hasLength(3744));
    expect(combined.managers!.map((manager) => manager.displayName).toSet(), hasLength(156));
  });
}
