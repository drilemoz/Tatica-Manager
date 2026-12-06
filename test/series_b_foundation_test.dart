import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/data/competition_catalog.dart';
import 'package:tatica_manager/domain/club/club_identity.dart';
import 'package:tatica_manager/domain/season/league_loading.dart';
import 'package:tatica_manager/game/career/career_league_planner.dart';
import 'package:tatica_manager/game/club/club_identity_engine.dart';
import 'package:tatica_manager/game/club/club_pack_importer.dart';
import 'package:tatica_manager/game/competition/competition_schedule_engine.dart';

void main() {
  test('Séries A e B têm 20 participantes independentes e IDs permanentes', () {
    final a = CompetitionCatalog.seriesById('br-series-a');
    final b = CompetitionCatalog.seriesById('br-series-b');
    expect(a.clubIds, hasLength(20));
    expect(b.clubIds, hasLength(20));
    expect(a.clubIds.toSet().intersection(b.clubIds.toSet()), isEmpty);
    expect(clubSeeds.take(40).map((club) => club.id).toSet(), {...a.clubIds, ...b.clubIds});
    expect(b.divisionRules!.directPromotionPlaces, 2);
    expect(b.divisionRules!.relegationPlaces, 4);
    expect(b.divisionRules!.promotionPlayoffs.map((pair) => (pair.higherRank, pair.lowerRank, pair.legs)), [(3, 6, 2), (4, 5, 2)]);
    expect(a.divisionRules!.relegateTo, b.id);
    expect(b.divisionRules!.promoteTo, a.id);
    expect(CompetitionScheduleEngine.canGenerate(b), isTrue);
  });

  test('divisões conectadas são carregadas juntas e a do usuário é completa', () {
    for (final preset in CareerWorldPreset.values) {
      final setup = CareerLeaguePlanner.forPreset(userClubId: 'br-club-001', preset: preset);
      expect(setup.isLoaded('br-series-b'), isTrue);
      expect(CareerLeaguePlanner.activeClubIds(setup), hasLength(preset == CareerWorldPreset.broad ? 156 : 60));
      expect(setup.levelFor('br-series-a'), LeagueLoadLevel.full);
    }
    final setup = CareerLeaguePlanner.forPreset(userClubId: 'br-club-021');
    expect(setup.levelFor('br-series-b'), LeagueLoadLevel.full);
    expect(setup.isLoaded('br-series-a'), isTrue);
  });

  test('banco antigo é ampliado sem perder identidades, jogadores e técnicos', () {
    final original = ClubIdentityEngine.defaultPackFor(CompetitionCatalog.seriesById('br-series-a').clubIds);
    final old = ClubIdentityPack(
      name: 'Meu banco',
      clubs: [original.clubs.first.copyWith(name: 'Meu Clube', shortName: 'BHU'), ...original.clubs.skip(1)],
      managers: original.managers,
      freeAgents: original.freeAgents,
    );
    final migrated = ClubIdentityEngine.upgradeStoredDefaultPack(old);
    expect(migrated.clubs, hasLength(156));
    expect(migrated.name, old.name);
    expect(migrated.clubs.first.name, 'Meu Clube');
    expect(migrated.clubs.first.shortName, 'BHU');
    expect(migrated.clubs.map((club) => club.shortName).toSet(), hasLength(156));
    expect(migrated.clubs.first.players!.map((player) => player.id), old.clubs.first.players!.map((player) => player.id));
    expect(migrated.freeAgents!.map((player) => player.id), old.freeAgents!.map((player) => player.id));
    expect(migrated.managers, hasLength(156));
  });

  test('pacote de nomes da B preserva a A, jogadores fictícios e livres', () {
    final base = ClubIdentityEngine.defaultPack();
    final a = File('assets/data/brasileirao_2026.tmpack');
    final b = File('assets/data/brasileirao_serie_b_2026.tmpack');
    final first = ClubIdentityEngine.mergeDivisionPack(base, ClubPackImporter.decodeBytes(a.readAsBytesSync()));
    final second = ClubIdentityEngine.mergeDivisionPack(first, ClubPackImporter.decodeBytes(b.readAsBytesSync()));
    expect(second.clubs, hasLength(156));
    expect(second.clubs.first.name, 'Flamengo');
    expect(second.clubs[20].name, 'América-MG');
    expect(second.clubs.take(20).map((club) => club.toJson()), first.clubs.take(20).map((club) => club.toJson()));
    expect(second.clubs[20].players!.map((player) => player.id), base.clubs[20].players!.map((player) => player.id));
    expect(second.freeAgents!.map((player) => player.id), base.freeAgents!.map((player) => player.id));
    expect(second.clubs.expand((club) => club.players!).map((player) => player.id).toSet(), hasLength(3744));
    expect(() => ClubIdentityEngine.mergeDivisionPack(base, ClubIdentityPack(clubs: [base.clubs.first])), throwsFormatException);
  });
}
