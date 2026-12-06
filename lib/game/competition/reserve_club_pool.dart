import 'dart:math';

import '../../data/competition_catalog.dart';
import '../../data/series_d_reserve_seed.dart';
import '../../domain/career/manager_profile.dart';
import '../../domain/club/club.dart';
import '../career/manager_factory.dart';
import '../player/player_factory.dart';

/// Prepares only the qualified fictional reserve IDs explicitly supplied by
/// the caller. Does not change a save or assert that a club qualified officially.
abstract final class ReserveClubPool {
  static Set<String> get candidateIds => seriesDReserveSeeds.map((s) => s.id).toSet();

  static ({List<Club> clubs, List<ManagerProfile> managers}) prepare({
    required List<String> qualifiedIds,
    required Set<String> activeClubIds,
    required List<Club> registeredClubs,
    required List<ManagerProfile> registeredManagers,
    required int season,
  }) {
    if (qualifiedIds.toSet().length != qualifiedIds.length ||
        !candidateIds.containsAll(qualifiedIds) ||
        activeClubIds.intersection(qualifiedIds.toSet()).isNotEmpty) {
      throw StateError('Reservas inválidas, duplicadas ou já participantes.');
    }
    final clubs = {for (final club in registeredClubs) club.id: club};
    if (clubs.length != registeredClubs.length) {
      throw StateError('Cadastro de clubes duplicado.');
    }
    final newClubs = <Club>[];
    final newManagers = <ManagerProfile>[];
    final managerIds = registeredManagers.map((m) => m.id).toSet();
    final occupied = registeredManagers.map((m) => m.currentClubId).toSet();
    final playerIds = registeredClubs.expand((c) => c.squad).map((p) => p.id).toSet();
    for (final id in qualifiedIds) {
      // Already registered: preserve the complete club and its finances.
      if (clubs.containsKey(id)) continue;
      final seed = seriesDReserveSeeds.singleWhere((s) => s.id == id);
      final manager = ManagerFactory.forClub(clubId: id,
          clubReputation: seed.reputation, season: season);
      if (!managerIds.add(manager.id) || !occupied.add(id)) {
        throw StateError('Técnico de reserva já cadastrado sem o clube.');
      }
      final random = Random(season * 1000 + int.parse(id.split('-').last));
      final squad = PlayerFactory(random: random).generateSquad(clubId: id,
        clubReputation: seed.reputation, season: season,
        salaryPercent: CompetitionCatalog.economyFor('br-series-d').initialSalaryPercent);
      if (squad.any((p) => !playerIds.add(p.id))) {
        throw StateError('Atleta de reserva duplicado.');
      }
      newClubs.add(seed.toClub().copyWith(squad: squad, managerName: manager.displayName));
      newManagers.add(manager);
    }
    return (clubs: newClubs, managers: newManagers);
  }
}
