import 'dart:convert';

import '../../domain/player/player.dart';
import '../../domain/season/career_state.dart';
import '../../domain/season/competition_state.dart';
import '../../domain/season/league_loading.dart';
import 'national_cup_engine.dart';
import 'national_cup_qualification.dart';
import 'staged_cup_rules.dart';

/// Internal opt-in only. Never changes a legacy career or a world preset.
abstract final class NationalCupCareerEngine {
  static const id = 'br-national-cup';

  static CareerState initialize(CareerState state, {required int seed,
    List<String> specialCandidates = const []}) {
    if (state.competitionStateOrNull(id) != null ||
        state.fixturesForCompetition(id).isNotEmpty) {
      throw StateError('Copa já inicializada.');
    }
    if (state.currentDate.year != state.season || state.fixtures.any((f) => f.played)) {
      throw StateError('Inicialize a Copa antes do primeiro jogo da temporada.');
    }
    final clubs = [...state.clubs]..sort((a,b) {
      final rep = b.reputation.compareTo(a.reputation);
      return rep != 0 ? rep : a.id.compareTo(b.id);
    });
    final known = clubs.map((c) => c.id).toSet();
    final plan = NationalCupQualification.provisional(
      rankedClubIds: clubs.map((c) => c.id).toList(),
      seriesAIds: state.clubIdsForCompetition('br-series-a').toList()..sort(),
      specialCandidates: specialCandidates.where(known.contains).toList(),
      seed: seed, season: state.season,
    );
    final cup = CompetitionSeasonState(competitionId: id,
      participantClubIds: plan.entries.values.expand((v) => v).toList(),
      nationalCupQualification: plan);
    return schedule(state.copyWith(
      leagueSetup: state.leagueSetup.withLevel(id, LeagueLoadLevel.full),
      competitionStates: [...state.competitionStates, cup],
    ));
  }

  /// Called after CPU/user results and before discovering pending CPU games.
  static CareerState schedule(CareerState state) {
    if (!state.leagueSetup.isLoaded(id)) return state;
    final cup = state.competitionStateOrNull(id);
    final plan = cup?.nationalCupQualification;
    if (cup == null || plan == null || plan.season != state.season) {
      throw StateError('Copa carregada sem qualificação da temporada.');
    }
    final known = state.clubs.map((c) => c.id).toSet();
    final participants = plan.entries.values.expand((v) => v).toSet();
    if (!known.containsAll(participants) || cup.participantClubIds.length != participants.length ||
        cup.participantClubIds.toSet().length != participants.length ||
        !participants.containsAll(cup.participantClubIds)) {
      throw StateError('Participantes da Copa incompatíveis com o cadastro da carreira.');
    }
    final cupFixtures = state.fixturesForCompetition(id);
    final rules = NationalCupRules.forSeason(state.season);
    for (final stage in cup.stages.where((s) => s.completed)) {
      final phase = rules.phases.firstWhere((p) => p.id == stage.id);
      if (cupFixtures.where((f) => f.stageId == phase.id && f.played).length != phase.matches) {
        throw StateError('Fase encerrada da Copa com resultados ausentes: ${stage.id}.');
      }
    }
    final additions = NationalCupEngine.nextPhase(plan, state.fixtures,
      notBefore: state.currentDate);
    if (additions.isEmpty) {
      // Reconcile a stale derived phase state after loading a save.
      final rebuilt = NationalCupEngine.rebuild(cup, state.fixtures);
      if (rebuilt.stageId != cup.stageId || rebuilt.roundIndex != cup.roundIndex ||
          rebuilt.completed != cup.completed || rebuilt.stageIndex != cup.stageIndex ||
          jsonEncode(rebuilt.stages.map((s) => s.toJson()).toList()) !=
              jsonEncode(cup.stages.map((s) => s.toJson()).toList())) {
        return state.withCompetitionState(rebuilt);
      }
      return state;
    }
    if (cup.completed) throw StateError('Copa encerrada com partidas ausentes.');
    // A result or a gate transaction is evidence that a missing fixture
    // was played. Never regenerate it (even on the same calendar day).
    final missingIds = additions.map((f) => f.id).toSet();
    if (state.matchHistory.any((m) => missingIds.contains(m.fixtureId)) ||
        state.finances.any((t) => missingIds.any((id) => t.id.endsWith('-gate-$id')))) {
      throw StateError('Partida da Copa ausente com registro histórico; restauração manual necessária.');
    }
    final fixtures = [...state.fixtures, ...additions]..sort((a,b) {
      final date = a.date.compareTo(b.date);
      return date != 0 ? date : a.id.compareTo(b.id);
    });
    // REC art. 25: clear accumulated yellows once, upon entering semifinals.
    // Existing suspension counters are preserved (including red-card bans).
    final reset = additions.first.stageId == 'semifinal' &&
        !state.fixturesForCompetition(id).any((f) => f.stageId == 'semifinal');
    final next = reset ? cup.copyWith(playerDiscipline: <String, PlayerDiscipline>{
      for (final e in cup.playerDiscipline.entries)
        e.key: e.value.copyWith(yellowCards: 0),
    }) : cup;
    return state.copyWith(fixtures: fixtures, competitionStates: [
      for (final c in state.competitionStates)
        if (c.competitionId == id) NationalCupEngine.rebuild(next, fixtures) else c,
    ]);
  }
}
