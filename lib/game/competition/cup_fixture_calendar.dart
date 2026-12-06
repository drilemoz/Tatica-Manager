import '../../domain/match/match_models.dart';
import 'competition_calendar_engine.dart';

/// Inserts a new phase without moving existing (including played) fixtures.
/// Fails atomically if no slot remains in the season. Dates are game dates.
abstract final class CupFixtureCalendar {
  static List<MatchFixture> insert(List<MatchFixture> existing,
      List<MatchFixture> additions, {required DateTime earliest, required DateTime deadline}) {
    final occupied = <String, List<DateTime>>{};
    final ids = <String>{};
    DateTime day(DateTime d) => DateTime.utc(d.year, d.month, d.day);
    void reserve(MatchFixture f) {
      for (final id in [f.homeClubId, f.awayClubId]) {
        occupied.putIfAbsent(id, () => []).add(day(f.date));
      }
    }
    for (final f in existing) { ids.add(f.id); reserve(f); }
    final result = <MatchFixture>[];
    // Include persisted legs when recovering a partially stored phase.
    final legsByTie = <String, Map<int, DateTime>>{};
    String? key(MatchFixture f) => f.tieId == null ? null :
        '${f.competitionId}/${f.stageId}/${f.tieId}';
    for (final f in existing) {
      final tie = key(f);
      if (tie != null) (legsByTie[tie] ??= {})[f.leg] = day(f.date);
    }
    for (final f in additions) {
      if (!ids.add(f.id) || f.homeClubId == f.awayClubId) {
        throw ArgumentError('Fixture duplicado ou inválido: ${f.id}');
      }
      var date = day(f.date);
      if (date.isBefore(day(earliest))) date = day(earliest);
      final tieKey = key(f);
      final legs = tieKey == null ? null : legsByTie[tieKey];
      final previous = legs?[f.leg - 1];
      final following = legs?[f.leg + 1];
      var latest = day(deadline);
      if (following != null && following.subtract(const Duration(days: 7)).isBefore(latest)) {
        latest = following.subtract(const Duration(days: 7));
      }
      if (previous != null && date.isBefore(previous.add(const Duration(days: 7)))) {
        date = previous.add(const Duration(days: 7));
      }
      bool busy(String id) => (occupied[id] ?? const <DateTime>[]).any((d) =>
        d.difference(date).inDays.abs() <= CompetitionCalendarEngine.minimumCompleteRestDays);
      while (busy(f.homeClubId) || busy(f.awayClubId)) {
        date = date.add(const Duration(days: 1));
        if (date.isAfter(latest)) break;
      }
      if (date.isAfter(latest)) throw StateError('Sem data livre para ${f.id}.');
      final scheduled = f.copyWith(date: DateTime(date.year, date.month, date.day,
        f.kickoffHour, f.kickoffMinute));
      reserve(scheduled);
      if (tieKey != null) (legsByTie[tieKey] ??= {})[f.leg] = date;
      result.add(scheduled);
    }
    return List.unmodifiable(result);
  }
}
