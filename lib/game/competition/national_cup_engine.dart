import 'dart:math';
import '../../domain/match/match_models.dart';
import '../../domain/season/competition_state.dart';
import 'cup_fixture_calendar.dart';
import 'national_cup_qualification.dart';
import 'staged_cup_rules.dart';

/// REC 2026 bracket. Group numbers are stable across saves and draws.
/// This engine is deliberately independent of career activation.
abstract final class NationalCupEngine {
  static const rules = NationalCupRules.rules2026;
  static int _firstGroup(StagedCupRules rules, int index) =>
      1 + rules.phases.take(index).fold<int>(0, (sum, p) => sum + p.ties);
  static const _months = [2, 2, 3, 3, 4, 8, 9, 11, 12];
  static const _days = [18, 25, 11, 18, 22, 5, 2, 4, 6];
  static String _tie(int group) => 'G${group.toString().padLeft(3, '0')}';

  /// Returns null for incomplete ties, never advances a draw without penalties.
  static String? winner(List<MatchFixture> matches, int legs) {
    if ((legs != 1 && legs != 2) || matches.length != legs) return null;
    final ordered = [...matches]..sort((a,b) => a.leg.compareTo(b.leg));
    final first = ordered.first;
    if (first.leg != 1 || first.homeClubId == first.awayClubId ||
        ordered.any((f) => !f.played || f.score == null || f.score!.home < 0 || f.score!.away < 0 ||
          f.tieId != first.tieId || f.stageId != first.stageId || f.competitionId != first.competitionId)) {
      return null;
    }
    if (legs == 2 && (ordered.last.leg != 2 || ordered.last.homeClubId != first.awayClubId ||
        ordered.last.awayClubId != first.homeClubId)) {
      return null;
    }
    final last = ordered.last;
    final delta = first.score!.home - first.score!.away +
        (legs == 2 ? last.score!.away - last.score!.home : 0);
    if (delta != 0) return delta > 0 ? first.homeClubId : first.awayClubId;
    final penalties = last.penaltyScore;
    if (penalties == null || penalties.home == penalties.away || penalties.home < 0 || penalties.away < 0) return null;
    return penalties.home > penalties.away ? last.homeClubId : last.awayClubId;
  }

  static List<String>? phaseWinners(int index, List<MatchFixture> fixtures) {
    final cupGames = fixtures.where((f) => f.competitionId == rules.competitionId).toList();
    if (cupGames.isEmpty) return null;
    final seasonRules = NationalCupRules.forSeason(cupGames.first.date.year);
    final phase = seasonRules.phases[index];
    final current = cupGames.where((f) => f.competitionId == rules.competitionId && f.stageId == phase.id).toList();
    if (current.length != phase.matches) return null;
    final result = <String>[];
    final clubs = <String>{};
    for (var i = 0; i < phase.ties; i++) {
      final matches = current.where((f) => f.tieId == _tie(_firstGroup(seasonRules, index) + i)).toList();
      final id = winner(matches, phase.legs);
      if (id == null || !clubs.add(matches.first.homeClubId) || !clubs.add(matches.first.awayClubId)) return null;
      result.add(id);
    }
    return result;
  }

  /// Generates the next phase or safely restores identifiable future games.
  /// Repeated calls cannot duplicate fixtures; historical loss is not guessed.
  static List<MatchFixture> nextPhase(NationalCupQualification qualification,
      List<MatchFixture> calendar, {required DateTime notBefore}) {
    final rules = NationalCupRules.forSeason(qualification.season);
    if (notBefore.year != rules.season) throw ArgumentError('Temporada incompatível.');
    final cupGames = calendar.where((f) => f.competitionId == rules.competitionId).toList();
    final validStages = rules.phases.map((p) => p.id).toSet();
    if (cupGames.any((f) => f.date.year != rules.season || !validStages.contains(f.stageId)) ||
        cupGames.map((f) => f.id).toSet().length != cupGames.length) {
      throw StateError('Calendário da Copa contém temporada, fase ou ID inválido.');
    }
    var survivors = <String>[];
    for (var index = 0; index < rules.phases.length; index++) {
      final phase = rules.phases[index];
      final roster = rules.participantsFor(index, survivors, qualification.entries);
      final existing = cupGames.where((f) => f.stageId == phase.id).toList();
      if (existing.length == phase.matches) {
        // Full saved phases are authoritative, but still need structural
        // validation before any result (including pending fixtures) is used.
        final seenClubs = <String>{};
        for (var i = 0; i < phase.ties; i++) {
          final tie = _tie(_firstGroup(rules, index) + i);
          final legs = existing.where((f) => f.tieId == tie).toList()
            ..sort((a, b) => a.leg.compareTo(b.leg));
          if (legs.length != phase.legs) {
            throw StateError('Confronto incompleto na fase ${phase.id}: $tie.');
          }
          final first = legs.first;
          if (first.homeClubId == first.awayClubId || !seenClubs.add(first.homeClubId) ||
              !seenClubs.add(first.awayClubId)) {
            throw StateError('Clube duplicado na fase ${phase.id}.');
          }
          for (var leg = 1; leg <= phase.legs; leg++) {
            final f = legs[leg - 1];
            if (f.leg != leg || f.id != '${rules.competitionId}-${rules.season}-$tie-$leg' ||
                f.round != index + 1 || f.neutralVenue != (index == 8) ||
                f.homeClubId != (leg == 1 ? first.homeClubId : first.awayClubId) ||
                f.awayClubId != (leg == 1 ? first.awayClubId : first.homeClubId) ||
                (f.played && (f.score == null || f.score!.home < 0 || f.score!.away < 0)) ||
                (!f.played && (f.score != null || f.penaltyScore != null))) {
              throw StateError('Partida incompatível na fase ${phase.id}: ${f.id}.');
            }
          }
          if (phase.legs == 2 && (legs.last.date.isBefore(first.date.add(const Duration(days: 7))) ||
              (legs.last.played && !first.played))) {
            throw StateError('Ordem das pernas inválida: $tie.');
          }
        }
        final winners = phaseWinners(index, existing);
        final ids = {for (final f in existing) ...[f.homeClubId, f.awayClubId]};
        if (ids.length != roster.length || !ids.containsAll(roster) ||
            existing.map((f) => f.id).toSet().length != phase.matches) {
          throw StateError('Participantes ou IDs inválidos na fase ${phase.id}.');
        }
        if (winners == null) {
          if (existing.every((f) => f.played)) {
            throw StateError('Resultados inválidos na fase ${phase.id}.');
          }
          if (cupGames.any((f) => rules.phases.skip(index + 1).any((p) => p.id == f.stageId))) {
            throw StateError('Fase posterior existe antes do encerramento de ${phase.id}.');
          }
          return const [];
        }
        survivors = winners;
        continue;
      }
      if (existing.length > phase.matches) throw StateError('Fase com jogos excedentes: ${phase.id}.');
      if (calendar.any((f) => f.competitionId == rules.competitionId &&
          rules.phases.skip(index + 1).any((p) => p.id == f.stageId))) {
        throw StateError('Fase posterior já existe.');
      }
      final pairs = _pairs(index, survivors, qualification);
      final date = rules.season > 2026 && index == 0
          ? DateTime(rules.season, 1, 6, 16)
          : DateTime(rules.season, _months[index], _days[index], 16);
      var earliest = notBefore;
      final previousStages = rules.phases.take(index).map((p) => p.id).toSet();
      for (final f in calendar.where((f) => f.competitionId == rules.competitionId && previousStages.contains(f.stageId))) {
        final after = f.date.add(const Duration(days: 3));
        if (after.isAfter(earliest)) earliest = after;
      }
      final additions = <MatchFixture>[];
      for (var i = 0; i < pairs.length; i++) {
        final (home, away) = pairs[i];
        final tie = _tie(_firstGroup(rules, index) + i);
        for (var leg = 1; leg <= phase.legs; leg++) {
          additions.add(MatchFixture(id: '${rules.competitionId}-${rules.season}-$tie-$leg',
            round: index + 1, homeClubId: leg == 1 ? home : away,
            awayClubId: leg == 1 ? away : home, date: date.add(Duration(days: (leg - 1) * 7)),
            competitionId: rules.competitionId, stageId: phase.id, tieId: tie, leg: leg, neutralVenue: index == 8));
        }
      }
      // Keep saved matches as the source of truth. Only recover missing
      // future matches when their deterministic draw agrees with saved IDs.
      if (existing.isNotEmpty) {
        final expected = {for (final f in additions) f.id: f};
        final seen = <String>{};
        for (final f in existing) {
          final original = expected[f.id];
          if (!seen.add(f.id) || original == null || original.homeClubId != f.homeClubId ||
              original.awayClubId != f.awayClubId || original.tieId != f.tieId || original.leg != f.leg ||
              original.round != f.round || original.neutralVenue != f.neutralVenue ||
              (f.played && f.score == null) || (!f.played && (f.score != null || f.penaltyScore != null))) {
            throw StateError('Chaveamento salvo incompatível: ${phase.id}.');
          }
        }
        additions.removeWhere((f) => seen.contains(f.id));
        final tomorrow = DateTime(notBefore.year, notBefore.month, notBefore.day + 1);
        if (additions.any((f) => f.date.isBefore(tomorrow) || existing.any((e) =>
            e.tieId == f.tieId && e.leg > f.leg && e.played))) {
          throw StateError('Resultado histórico ausente; restauração manual necessária: ${phase.id}.');
        }
      }
      // Reserve the theoretical minimum for all subsequent stages (three
      // days between stages, seven between legs). Existing games never move.
      final reservedDays = rules.phases.skip(index + 1).fold<int>(0,
        (days, p) => days + 3 + (p.legs - 1) * 7);
      final deadline = DateTime(rules.season, 12, 31).subtract(Duration(days: reservedDays));
      try {
        return CupFixtureCalendar.insert(calendar, additions, earliest: earliest, deadline: deadline);
      } on StateError {
        // The preferred dates may be congested. Retry from the earliest
        // legal date rather than spilling the season or reducing rest.
        // Do not move a recovered fixture earlier than its original date.
        if (existing.isNotEmpty) rethrow;
        final start = DateTime(earliest.year, earliest.month, earliest.day, 16);
        return CupFixtureCalendar.insert(calendar, [for (final f in additions)
          f.copyWith(date: start.add(Duration(days: (f.leg - 1) * 7)))],
          earliest: earliest, deadline: deadline);
      }
    }
    return const [];
  }

  /// Rebuild the generic competition state from persisted fixtures.
  static CompetitionSeasonState rebuild(CompetitionSeasonState state, List<MatchFixture> fixtures) {
    final stages = <CompetitionStageState>[];
    final cupGames = fixtures.where((f) => f.competitionId == NationalCupEngine.rules.competitionId);
    final rules = NationalCupRules.forSeason(state.nationalCupQualification?.season ??
        (cupGames.isEmpty ? 2026 : cupGames.first.date.year));
    for (var i = 0; i < rules.phases.length; i++) {
      final phase = rules.phases[i];
      final games = fixtures.where((f) => f.competitionId == rules.competitionId && f.stageId == phase.id).toList();
      if (games.isEmpty) break;
      final completed = phaseWinners(i, games) != null;
      var completedLegs = 0;
      for (var leg = 1; leg <= phase.legs; leg++) {
        final matches = games.where((f) => f.leg == leg).toList();
        if (matches.length != phase.ties || matches.any((f) => !f.played || f.score == null)) break;
        completedLegs = leg;
      }
      stages.add(CompetitionStageState(id: phase.id,
        kind: phase.legs == 1 ? CompetitionStageKind.singleMatch : CompetitionStageKind.knockout,
        participantClubIds: {for (final f in games) ...[f.homeClubId, f.awayClubId]}.toList(),
        index: i, roundIndex: completedLegs, completed: completed));
      if (!completed) break;
    }
    return state.copyWith(stages: stages, stageId: stages.isEmpty ? rules.phases.first.id : stages.last.id,
      stageIndex: stages.isEmpty ? 0 : stages.last.index,
      roundIndex: stages.where((s) => s.completed).length,
      completed: stages.length == rules.phases.length && stages.last.completed);
  }

  static String? champion(List<MatchFixture> fixtures) => phaseWinners(8, fixtures)?.single;

  static List<(String, String)> _pairs(int index, List<String> winners, NationalCupQualification q) {
    final random = Random(q.seed + index * 1009);
    final rules = NationalCupRules.forSeason(q.season);
    final phase = rules.phases[index];
    final entrants = q.entries[phase.id] ?? const <String>[];
    final rank = {for (var i = 0; i < q.rankedClubIds.length; i++) q.rankedClubIds[i]: i};
    List<String> ranked(Iterable<String> ids) => ids.toList()..sort((a,b) => rank[a]!.compareTo(rank[b]!));
    (String,String) drawHome(String a, String b) => random.nextBool() ? (a,b) : (b,a);
    if (q.season > 2026 && index <= 3) {
      // Provisional draws: rank-seeded opening; seeded pots in phases 2–3;
      // fourth phase follows bracket order. No claim of official Annex B.
      final pool = index == 3 ? [...winners] : ranked([...winners, ...entrants]);
      if (index == 3) return [for (var i=0;i<pool.length;i+=2) drawHome(pool[i],pool[i+1])];
      final half = pool.length ~/ 2;
      final top = pool.sublist(0, half);
      final bottom = pool.sublist(half).reversed.toList();
      if (index != 0) { top.shuffle(random); bottom.shuffle(random); }
      return [for (var i=0;i<half;i++) drawHome(top[i],bottom[i])];
    }
    if (index == 0) return NationalCupRules.openingPairs(ranked(entrants)).map((p) => drawHome(p.$1,p.$2)).toList();
    if (index == 1) {
      final sorted = ranked(entrants);
      final pots = [for (var i = 0; i < 6; i++) sorted.sublist(i*11, i*11+11),
        [...sorted.sublist(66), ...winners.take(3)], winners.skip(3).toList()];
      for (final pot in pots) { pot.shuffle(random); }
      const homes = ['1011','0100','1011','0100','1011','0110','1101','0010','1101','0010','1101'];
      return [for (var slot = 0; slot < 11; slot++) for (var p = 0; p < 4; p++)
        if (homes[slot][p] == '1') (pots[p][slot],pots[7-p][slot]) else (pots[7-p][slot],pots[p][slot])];
    }
    if (index == 2) {
      final special = ranked(entrants);
      String w(int group) => winners[group - 15];
      return [(special[3],w(15)),(w(16),w(17)),(w(19),w(18)),(w(21),w(20)),
        (w(22),w(23)),(w(24),w(25)),(w(27),w(26)),(w(29),w(28)),
        (w(30),w(31)),(w(32),w(33)),(w(35),w(34)),(special[2],w(36)),
        (special[1],w(37)),(w(38),w(39)),(w(41),w(40)),(w(43),w(42)),
        (w(44),w(45)),(w(46),w(47)),(w(49),w(48)),(w(51),w(50)),
        (w(52),w(53)),(w(54),w(55)),(w(57),w(56)),(special[0],w(58))];
    }
    if (index == 3) {
      return [for (var i = 0; i < winners.length; i += 2)
        if ((i ~/ 2).isEven) (winners[i+1],winners[i]) else (winners[i],winners[i+1])];
    }
    if (index == 4) {
      final sorted = ranked([...winners,...entrants]);
      final top = sorted.sublist(0,16)..shuffle(random);
      final bottom = sorted.sublist(16)..shuffle(random);
      return [for (var i = 0; i < 16; i++) drawHome(top[i],bottom[i])];
    }
    final pool = [...winners];
    if (index == 5 || index == 6) pool.shuffle(random);
    return [for (var i = 0; i < pool.length; i += 2)
      if (index == 8) (pool[i],pool[i+1]) else drawHome(pool[i],pool[i+1])];
  }
}
