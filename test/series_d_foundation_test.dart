import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/data/club_seed.dart';
import 'package:tatica_manager/data/competition_catalog.dart';
import 'package:tatica_manager/game/club/club_identity_engine.dart';
import 'package:tatica_manager/game/club/club_pack_importer.dart';
import 'package:tatica_manager/game/competition/competition_schedule_engine.dart';
import 'package:tatica_manager/game/competition/group_knockout_schedule_engine.dart';
import 'package:tatica_manager/game/career/career_league_planner.dart';
import 'package:tatica_manager/domain/season/league_loading.dart';

void main() {
  final d = CompetitionCatalog.seriesById('br-series-d');
  test('regulamento 2026 e ativação opcional', () {
    final rules = d.groupKnockoutRules!;
    expect(d.clubIds, hasLength(96));
    expect(rules.openingRounds, 10);
    expect(rules.openingMatches, 480);
    expect(rules.totalMatches, 610);
    expect(rules.promotionPlaces, 6);
    expect(rules.playoffBetterCampaignOnTie, isTrue);
    expect(d.careerEnabled, isTrue);
    expect(CompetitionScheduleEngine.canGenerate(d), isTrue);
    final setup = CareerLeaguePlanner.forPreset(userClubId: 'br-club-001', preset: CareerWorldPreset.broad);
    expect(setup.isLoaded(d.id), isTrue);
    expect(CareerLeaguePlanner.activeClubIds(setup), hasLength(156));
    expect(CareerLeaguePlanner.forPreset(userClubId: 'br-club-001').isLoaded(d.id), isFalse);
  });
  test('calendário por grupos com mandos equilibrados e IDs únicos', () {
    final clubs = seriesDClubSeeds2026.map((s) => s.toClub()).toList();
    final groups = GroupKnockoutScheduleEngine.groups(d, d.clubIds);
    final fixtures = GroupKnockoutScheduleEngine.opening(competition: d,
        orderedClubIds: d.clubIds, clubs: clubs, season: 2026);
    expect(groups, hasLength(16));
    expect(fixtures, hasLength(480));
    expect(fixtures.map((f) => f.id).toSet(), hasLength(480));
    for (final id in d.clubIds) {
      expect(fixtures.where((f) => f.homeClubId == id), hasLength(5));
      expect(fixtures.where((f) => f.awayClubId == id), hasLength(5));
      expect(fixtures.where((f) => f.homeClubId == id || f.awayClubId == id).map((f) => f.round).toSet(), hasLength(10));
    }
    for (final f in fixtures) {
      expect(groups[f.groupId], containsAll([f.homeClubId, f.awayClubId]));
    }
    final pairs = GroupKnockoutScheduleEngine.firstKnockoutPairs(
        competition: d, rankedGroups: groups, orderedClubIds: d.clubIds);
    expect(pairs, hasLength(32));
    expect(pairs.take(4), [('br-club-061', 'br-club-070'), ('br-club-068', 'br-club-063'), ('br-club-067', 'br-club-064'), ('br-club-062', 'br-club-069')]);
    expect(pairs.expand((pair) => [pair.$1, pair.$2]).toSet(), hasLength(64));
    expect(() => GroupKnockoutScheduleEngine.groups(d, [...d.clubIds.skip(1), d.clubIds.last]), throwsArgumentError);
  });
  test('migração de 60 clubes e importação D preservam A/B/C', () {
    final old = ClubIdentityEngine.defaultPackFor(ClubIdentityEngine.defaultClubIds.take(60));
    final upgraded = ClubIdentityEngine.upgradeStoredDefaultPack(old);
    expect(upgraded.clubs, hasLength(156));
    expect(upgraded.managers, hasLength(156));
    expect(upgraded.clubs.take(60).expand((c) => c.players!).map((p) => p.id), old.clubs.expand((c) => c.players!).map((p) => p.id));
    final incoming = ClubPackImporter.decodeBytes(File('assets/data/brasileirao_serie_d_2026.tmpack').readAsBytesSync());
    final imported = ClubIdentityEngine.mergeDivisionPack(upgraded, incoming);
    expect(imported.clubs[60].name, 'Nacional-AM');
    expect(imported.clubs.take(60).map((c) => c.toJson()), upgraded.clubs.take(60).map((c) => c.toJson()));
    expect(imported.clubs.expand((c) => c.players!).map((p) => p.id).toSet(), hasLength(3744));
  });
}
