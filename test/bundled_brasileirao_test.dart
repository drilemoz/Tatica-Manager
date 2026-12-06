import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tatica_manager/game/club/club_identity_engine.dart';
import 'package:tatica_manager/game/club/club_pack_importer.dart';

void main() {
  test('base opcional importa os 20 clubes e 480 jogadores', () {
    final file = File('assets/data/brasileirao_2026.tmpack');
    final pack = ClubIdentityEngine.normalizeAndValidatePack(
      ClubPackImporter.decodeBytes(file.readAsBytesSync(), fileName: file.path),
      expectedIds: ClubIdentityEngine.defaultClubIds.take(20),
      fallbackPack: ClubIdentityEngine.defaultPackFor(ClubIdentityEngine.defaultClubIds.take(20)),
    );
    expect(pack.clubs, hasLength(20));
    expect(pack.clubs.first.name, 'Flamengo');
    expect(pack.clubs.every((club) => club.players?.length == 24), isTrue);
    expect(pack.clubs.expand((club) => club.players!).map((p) => p.id).toSet(), hasLength(480));
    expect(ClubIdentityEngine.defaultPack().clubs.first.name, isNot('Flamengo'));
    expect(File('pubspec.yaml').readAsStringSync(), contains('assets/data/brasileirao_2026.tmpack'));
  });
}
