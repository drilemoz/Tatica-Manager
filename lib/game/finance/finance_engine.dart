import 'dart:math';

import '../competition/opening_group_engine.dart';

import '../../data/competition_catalog.dart';

import '../../domain/club/club.dart';
import '../../domain/finance/finance.dart';
import '../../domain/finance/sponsorship.dart';
import '../../domain/match/match_models.dart';
import '../../domain/league/standing.dart';
import '../../domain/season/career_state.dart';
import '../league/league_engine.dart';
import '../competition/competition_state_engine.dart';
import '../competition/national_cup_engine.dart';
import '../competition/promotion_group_engine.dart';
import '../competition/group_knockout_progression_engine.dart';
import '../competition/division_progression_engine.dart';
import '../../domain/season/competition_season_record.dart';
import '../stadium/stadium_engine.dart';
import 'sponsorship_engine.dart';
import 'national_cup_finance_engine.dart';

class FinanceRoundResult {
  const FinanceRoundResult({required this.club, required this.transactions});
  final Club club;
  final List<FinanceTransaction> transactions;
}

class FixtureFinanceResult {
  const FixtureFinanceResult({required this.clubs, required this.transactions});

  final List<Club> clubs;
  // O livro-caixa atual pertence ao clube acompanhado pela carreira.
  final List<FinanceTransaction> transactions;
}

abstract final class FinanceEngine {
  /// Aplica a mesma regra financeira aos dois participantes de um jogo novo.
  /// O chamador deve processar apenas a transição de não jogado para jogado.
  static FixtureFinanceResult settlePlayedFixture({
    required CareerState career,
    required List<Club> clubs,
    required List<MatchFixture> fixtures,
    required MatchFixture fixture,
    Map<String, Set<String>> participantsByClub = const {},
  }) {
    if (career.fixtures.any((item) => item.id == fixture.id && item.played)) {
      return FixtureFinanceResult(clubs: clubs, transactions: const []);
    }
    final played = fixtures.where((item) => item.id == fixture.id && item.played).firstOrNull;
    final score = played?.score;
    if (score == null) {
      return FixtureFinanceResult(clubs: clubs, transactions: const []);
    }
    final isCup = fixture.competitionId == NationalCupEngine.rules.competitionId;
    final cupHome = isCup ? clubs.where((c) => c.id == fixture.homeClubId).firstOrNull : null;
    final cupGate = cupHome == null ? 0 : NationalCupFinanceEngine.netGate(cupHome, fixture);
    final groupRules = CompetitionCatalog.competitionByIdOrNull(
      fixture.competitionId,
    )?.groupKnockoutRules;
    final isOpeningGroup = groupRules != null &&
        fixture.stageId == GroupKnockoutProgressionEngine.groupsStage;
    final competitionFixtures = fixtures
        .where((item) => item.competitionId == fixture.competitionId)
        .toList(growable: false);
    final participantIds = <String>{
      for (final item in competitionFixtures) ...[item.homeClubId, item.awayClubId],
    };
    final isGroupedC = fixture.competitionId == 'br-series-c' &&
        fixture.stageId == 'main' && OpeningGroupEngine.isGrouped(competitionFixtures);
    final tableFixtures = isOpeningGroup || isGroupedC
        ? competitionFixtures.where((f) => f.stageId == fixture.stageId &&
            f.groupId == fixture.groupId).toList()
        : competitionFixtures;
    final tableIds = <String>{
      for (final f in tableFixtures) ...[f.homeClubId, f.awayClubId],
    };
    final tableClubs = clubs.where((c) => tableIds.contains(c.id)).toList();
    final standings = isCup ? const <Standing>[] : groupRules != null
        ? GroupKnockoutProgressionEngine.rank(tableClubs, tableFixtures,
            seed: '${fixture.competitionId}|${career.season}|${fixture.groupId}',
            group: isOpeningGroup)
        : LeagueEngine.rebuildStandings(tableClubs, tableFixtures);
    final rounds = competitionFixtures.fold<int>(
      0, (total, item) => item.stageId == 'main' ? max(total, item.round) : total,
    );
    final transactions = <FinanceTransaction>[];
    final updated = clubs.map((club) {
      if (club.id != fixture.homeClubId && club.id != fixture.awayClubId) {
        return club;
      }
      final primaryId = club.id == career.userClubId
          ? career.primaryCompetitionId
          : career.nationalLeagueIdForClub(club.id);
      final home = club.id == fixture.homeClubId;
      final rank = max(1, standings.indexWhere((row) => row.clubId == club.id) + 1);
      // Map group standings to the commercial scale used by the existing
      // sponsorship and attendance engines (1–20, not 1–96).
      final position = groupRules == null ? rank :
          1 + (rank - 1) * 19 ~/ max(1, standings.length - 1);
      // A CPU não passa pelo painel de propostas do usuário. Mantém seus
      // contratos ativos e repõe apenas as cotas básicas ausentes da liga.
      var accountingClub = club;
      if (fixture.competitionId == primaryId &&
          (club.id != career.userClubId || career.managerUnemployed)) {
        final activeTypes = SponsorshipEngine.contractsFor(
          club, season: career.season,
        ).map((contract) => contract.type).toSet();
        final defaults = SponsorshipEngine.defaultContracts(
          club, season: career.season, competitionId: primaryId,
        ).where((contract) =>
            contract.type != SponsorshipType.stadium &&
            !activeTypes.contains(contract.type));
        accountingClub = club.copyWith(
          sponsorships: [...club.sponsorships, ...defaults],
        );
      }
      final result = isCup ? _settleNationalCupMatch(
          club: accountingClub, fixture: played!, season: career.season,
          seriesB: career.nationalLeagueIdForClub(club.id) == 'br-series-b',
          netGate: cupGate, earlierFixtures: competitionFixtures,
        ) : fixture.competitionId == primaryId &&
          (fixture.stageId == 'main' || isOpeningGroup)
          ? settleUserRound(
              club: accountingClub, fixture: fixture, season: career.season,
              round: fixture.round, home: home, tablePosition: position,
              roundsPerSeason: groupRules != null && isOpeningGroup ? groupRules.openingRounds :
                  (rounds > 0 ? rounds : 38),
              participants: isOpeningGroup ? 20 : isGroupedC ? OpeningGroupEngine.size : participantIds.length,
            )
          : settleAdditionalCompetitionMatch(
              club: accountingClub, fixture: fixture, season: career.season,
              home: home, tablePosition: position,
            );
      if (club.id == career.userClubId) transactions.addAll(result.transactions);
      // The processed fixtures list includes earlier games in this CPU batch.
      // A phase grant is due on the first played fixture, not on both legs.
      final grant = groupRules?.phaseParticipationGrants[fixture.stageId] ?? 0;
      final alreadyPlayedPhase = grant > 0 && competitionFixtures.any((f) =>
          f.id != fixture.id && f.stageId == fixture.stageId &&
          f.played && f.score != null &&
          (f.homeClubId == club.id || f.awayClubId == club.id));
      var settled = result.club;
      if (grant > 0 && !alreadyPlayedPhase) {
        settled = settled.copyWith(money: settled.money + grant);
        if (club.id == career.userClubId) {
          transactions.add(FinanceTransaction(
            id: 'phase-grant-${career.season}-${fixture.competitionId}-${club.id}-${fixture.stageId}',
            season: career.season, round: fixture.round, kind: FinanceKind.prizeMoney,
            description: 'Cota de participação — ${_phaseLabel(fixture.stageId)}',
            amount: grant, createdAt: fixture.date,
          ));
        }
      }
      final won = home ? score.home > score.away : score.away > score.home;
      final participants = participantsByClub[club.id] ?? const <String>{};
      final bonus = won ? club.squad.where((player) => player.loan == null &&
          participants.contains(player.id)).fold<int>(0, (sum, player) =>
              sum + max(0, player.contract.winBonus)) : 0;
      if (bonus == 0) return settled;
      if (club.id == career.userClubId) {
        transactions.add(FinanceTransaction(
          id: 'match-bonus-${club.id}-${fixture.id}', season: career.season,
          round: fixture.round, kind: FinanceKind.matchBonus,
          description: 'Bônus por vitória — participantes', amount: -bonus,
          createdAt: fixture.date,
        ));
      }
      return settled.copyWith(money: settled.money - bonus);
    }).toList(growable: false);
    return FixtureFinanceResult(clubs: updated, transactions: transactions);
  }
  static FinanceRoundResult _settleNationalCupMatch({required Club club,
    required MatchFixture fixture, required int season, required bool seriesB,
    required int netGate, required List<MatchFixture> earlierFixtures}) {
    final transactions = <FinanceTransaction>[];
    var balance = club.money;
    void add(String suffix, String label, int amount, FinanceKind kind) {
      if (amount <= 0) return;
      balance += amount;
      transactions.add(FinanceTransaction(
        id: 'cup-$season-${club.id}-$suffix', season: season, round: fixture.round,
        kind: kind, description: 'Copa Nacional — $label', amount: amount,
        createdAt: fixture.date,
      ));
    }
    final prior = earlierFixtures.any((f) => f.id != fixture.id &&
      f.stageId == fixture.stageId && f.played && f.score != null &&
      (f.homeClubId == club.id || f.awayClubId == club.id));
    if (!prior) {
      final grant = fixture.stageId == 'final'
          ? NationalCupFinanceEngine.finalPrize(fixture, club.id)
          : NationalCupFinanceEngine.participationGrant(fixture.stageId, seriesB: seriesB);
      add('grant-${fixture.stageId}', 'Cota: ${_phaseLabel(fixture.stageId)}', grant, FinanceKind.prizeMoney);
    }
    add('gate-${fixture.id}', 'Bilheteria líquida', NationalCupFinanceEngine.gateShare(
      fixture.stageId, netGate, home: fixture.homeClubId == club.id), FinanceKind.matchday);
    return FinanceRoundResult(club: club.copyWith(money: balance), transactions: transactions);
  }

  static String _phaseLabel(String id) => switch (id) {
    'phase-1' => 'Primeira fase',
    'phase-2' => 'Segunda fase',
    'phase-3' => 'Terceira fase',
    'phase-4' => 'Quarta fase',
    'phase-5' => 'Quinta fase',
    'groups' => 'Fase de grupos',
    'round-64' => 'Segunda fase',
    'round-32' => 'Terceira fase',
    'round-16' => 'Oitavas de final',
    'quarterfinal' => 'Quartas de final',
    'access-playoff' => 'Playoffs de acesso',
    'semifinal' => 'Semifinal',
    'final' => 'Final',
    _ => id,
  };

  /// Distribui um custo mensal pelos dias reais do mês. Com valor constante,
  /// a soma das parcelas inteiras é exatamente o custo mensal.
  static int dailyWageCost(int monthlyPayroll, DateTime date) {
    final days = DateTime(date.year, date.month + 1, 0).day;
    final payroll = max(0, monthlyPayroll);
    return payroll * date.day ~/ days - payroll * (date.day - 1) ~/ days;
  }

  /// Cobrança do dia que acaba de ser vivido, uma vez por avanço do calendário.
  /// O estado e a mudança de data são persistidos juntos pelo chamador.
  static CareerState settleCalendarDay(CareerState state) {
    final date = state.currentDate;
    final dateKey = '${date.year}-${date.month}-${date.day}';
    final transactions = [...state.finances];
    final clubs = state.clubs.map((club) {
      final cost = dailyWageCost(club.payroll, date);
      final operations = dailyWageCost(StadiumEngine.operatingCost(club.stadium), date);
      if (cost == 0 && operations == 0) return club;
      if (club.id == state.userClubId && cost > 0) {
        transactions.add(FinanceTransaction(
          id: 'wages-${club.id}-$dateKey',
          season: state.season,
          round: state.currentRound,
          kind: FinanceKind.wages,
          description: 'Salários — competência diária',
          amount: -cost,
          createdAt: date,
        ));
      }
      if (club.id == state.userClubId && operations > 0) {
        transactions.add(FinanceTransaction(
          id: 'operations-${club.id}-$dateKey',
          season: state.season,
          round: state.currentRound,
          kind: FinanceKind.operations,
          description: 'Operações — competência diária',
          amount: -operations,
          createdAt: date,
        ));
      }
      return club.copyWith(money: club.money - cost - operations);
    }).toList(growable: false);
    return state.copyWith(clubs: clubs, finances: transactions);
  }

  /// Cotas simuladas conforme a competição disputada, não o clube original.
  static int televisionRevenue(Club club, int position, int participants, {
    String competitionId = 'br-series-a',
  }) {
    final rules = CompetitionCatalog.economyFor(competitionId);
    final count = max(2, participants);
    final rank = position.clamp(1, count).toInt();
    final audience = club.fanBase.clamp(0.0, 1.0).toDouble();
    return rules.tvBase + (rules.tvAudience * audience).round() +
        (rules.tvPerformance * (count - rank) / (count - 1)).round();
  }

  static int leaguePrize(int position, int participants, {
    String competitionId = 'br-series-a',
  }) {
    if (participants < 2 || position < 1 || position > participants) return 0;
    final rules = CompetitionCatalog.economyFor(competitionId);
    return rules.prizeMinimum + (rules.prizeMaximum - rules.prizeMinimum) *
        (participants - position) ~/ (participants - 1);
  }

  /// Chamado uma vez na transição atômica de temporada. Cada liga tem a
  /// própria premiação. Grupos de acesso usam classificação final e bônus.
  static CareerState settleLeaguePrizes(CareerState state) {
    final awards = <String, int>{};
    final ledger = [...state.finances];
    final history = [...state.competitionHistory];
    final cupId = NationalCupEngine.rules.competitionId;
    final cup = state.competitionStateOrNull(cupId);
    final cupFixtures = state.fixturesForCompetition(cupId);
    if (cup?.completed == true && !history.any((r) => r.season == state.season && r.competitionId == cupId)) {
      final champion = NationalCupEngine.champion(cupFixtures);
      if (champion != null) {
        final finalMatch = cupFixtures.singleWhere((f) => f.stageId == 'final');
        final runnerUp = finalMatch.homeClubId == champion ? finalMatch.awayClubId : finalMatch.homeClubId;
        // Participant list ordered by deepest phase, not an official ranking.
        final ranked = <String>{champion, runnerUp};
        for (final stage in cup!.stages.reversed) { ranked.addAll(stage.participantClubIds); }
        history.add(CompetitionSeasonRecord(season: state.season, competitionId: cupId,
          rankedClubIds: ranked.toList(), promotedClubIds: const []));
      }
    }
    for (final competition in CompetitionCatalog.allCompetitions) {
      if (competition.economyRules == null ||
          (!competition.format.hasLeagueTable && competition.groupKnockoutRules == null)) {
        continue;
      }
      final id = competition.id;
      if (!state.leagueSetup.isLoaded(id)) continue;
      if (history.any((r) => r.season == state.season && r.competitionId == id)) continue;
      final fixtures = state.fixturesForCompetition(id);
      if (fixtures.isEmpty || fixtures.any((f) => !f.played || f.score == null)) {
        continue;
      }
      if (competition.groupKnockoutRules != null) {
        final members = state.competitionStateFor(id).participantClubIds;
        final ids = members.toSet();
        final registered = state.clubs.where((c) => ids.contains(c.id)).toList();
        final rules = competition.groupKnockoutRules!;
        if (members.length != rules.groupCount * rules.groupSize ||
            ids.length != members.length || registered.length != ids.length ||
            registered.map((c) => c.id).toSet().length != ids.length) {
          continue;
        }
        final record = GroupKnockoutProgressionEngine.outcome(
          competition: competition, orderedClubIds: members, clubs: registered,
          fixtures: fixtures, season: state.season,
        );
        // Participation grants were paid per phase, so annual closing only
        // persists the validated outcome; it does not pay them a second time.
        if (record != null) history.add(record);
        continue;
      }
      final regular = fixtures.where((f) => f.stageId == 'main').toList();
      final ids = state.clubIdsForCompetition(id);
      final participants = state.clubs.where((c) => ids.contains(c.id)).toList();
      final count = participants.length;
      final rounds = OpeningGroupEngine.isGrouped(regular) ? OpeningGroupEngine.rounds : (count - 1) *
          (competition.format == CompetitionFormat.leagueDoubleRoundRobin ? 2 : 1);
      final playoffGames = competition.divisionRules?.promotionPlayoffs
          .fold<int>(0, (sum, pair) => sum + pair.legs) ?? 0;
      if (count < 2 || count != ids.length ||
          regular.length != count * rounds ~/ 2 ||
          fixtures.where((f) => f.stageId == 'promotion-playoff').length != playoffGames ||
          regular.any((f) => !ids.contains(f.homeClubId) || !ids.contains(f.awayClubId))) {
        continue;
      }
      final rebuilt = CompetitionStateEngine.rebuild(state: state.competitionStateFor(id), clubs: state.clubs, fixtures: fixtures);
      if (!rebuilt.completed) continue;
      final standings = rebuilt.standings;
      if (standings.any((row) => row.played != rounds)) continue;
      final groupRules = competition.divisionRules?.promotionGroups;
      var ranking = standings.map((r) => r.clubId).toList();
      var promoted = <String>{};
      final groupIds = <String>{};
      if (groupRules != null) {
        final groups = rebuilt.stages.singleWhere((s) => s.id == PromotionGroupEngine.groupStage);
        final finals = fixtures.where((f) => f.stageId == PromotionGroupEngine.finalStage).toList();
        ranking = PromotionGroupEngine.finalRanking(groupRules, groups, standings, finals, fixtures: fixtures);
        promoted = PromotionGroupEngine.promoted(groupRules, groups);
        groupIds.addAll(groups.participantClubIds);
      } else {
        final rules = competition.divisionRules;
        if (rules != null) {
          promoted.addAll(ranking.take(rules.directPromotionPlaces));
          for (final pair in rules.promotionPlayoffs) {
            final higher = ranking[pair.higherRank - 1];
            final lower = ranking[pair.lowerRank - 1];
            final legs = fixtures.where((f) => f.stageId == 'promotion-playoff' &&
              {f.homeClubId, f.awayClubId}.containsAll([higher, lower])).toList();
            final winner = DivisionProgressionEngine.playoffWinner(legs, higher, lower);
            if (winner != null) promoted.add(winner);
          }
        }
      }
      if (ranking.length != count || ranking.toSet().length != count || !ids.containsAll(ranking)) continue;
      final economy = competition.economyRules!;
      for (var i = 0; i < ranking.length; i++) {
        final clubId = ranking[i];
        void credit(String suffix, String label, int amount) {
          if (amount <= 0) return;
          awards.update(clubId, (value) => value + amount, ifAbsent: () => amount);
          if (clubId == state.userClubId) {
            ledger.add(FinanceTransaction(id: 'league-prize-${state.season}-$id-$clubId$suffix',
              season: state.season, round: rounds, kind: FinanceKind.prizeMoney,
              description: 'Premiação ${competition.name} — $label', amount: amount, createdAt: state.currentDate));
          }
        }
        credit('', '${i + 1}º lugar', leaguePrize(i + 1, count, competitionId: id));
        if (groupIds.contains(clubId)) credit('-group', 'Quadrangulares', economy.groupPrize);
        if (promoted.contains(clubId)) credit('-promotion', 'Acesso', economy.promotionPrize);
        if (groupRules != null && i < 2) credit('-final', 'Final', economy.finalPrize);
        if (groupRules != null && i == 0) credit('-title', 'Título', economy.titlePrize);
      }
      history.add(CompetitionSeasonRecord(season: state.season, competitionId: id,
        rankedClubIds: ranking, promotedClubIds: ranking.where(promoted.contains).toList()));
    }
    if (awards.isEmpty && history.length == state.competitionHistory.length) return state;
    return state.copyWith(
      clubs: state.clubs.map((club) => awards.containsKey(club.id)
          ? club.copyWith(money: club.money + awards[club.id]!) : club).toList(),
      finances: ledger,
      competitionHistory: history,
    );
  }

  static FinanceRoundResult settleUserRound({
    required Club club,
    required MatchFixture fixture,
    required int season,
    required int round,
    required bool home,
    required int tablePosition,
    int roundsPerSeason = 38,
    int participants = 20,
  }) {
    final transactions = <FinanceTransaction>[];
    var balance = club.money;
    var budget = club.transferBudget;

    void add(String id, String description, int amount, FinanceKind kind) {
      balance += amount;
      if (kind == FinanceKind.transferIn || kind == FinanceKind.transferOut) {
        budget += amount;
      }
      transactions.add(
        FinanceTransaction(
          id: '${season}_${fixture.id}_${club.id}_$id',
          season: season,
          round: round,
          description: description,
          amount: amount,
          kind: kind,
          createdAt: fixture.date,
        ),
      );
    }

    final tv = televisionRevenue(club, tablePosition, participants,
        competitionId: fixture.competitionId);
    if (tv > 0) {
      add('tv', 'Direitos de transmissão — rodada $round',
          tv, FinanceKind.tvRights);
    }

    final sponsorships = SponsorshipEngine.settleRound(
      club: club,
      season: season,
      tablePosition: tablePosition,
      round: round,
      roundsPerSeason: roundsPerSeason,
    );
    for (final revenue in sponsorships) {
      add(
        'sponsor-${revenue.contract.id}',
        '${revenue.contract.type.shortLabel} — ${revenue.contract.sponsorName}',
        revenue.total,
        FinanceKind.sponsorship,
      );
    }

    if (home) {
      final stadium = StadiumEngine.settleMatchday(
        club: club,
        tablePosition: tablePosition,
      );
      add(
        'tickets',
        'Bilheteria — ${fixture.id} (${stadium.attendance} torcedores)',
        stadium.ticketing,
        FinanceKind.matchday,
      );
      add(
        'hospitality',
        'Camarotes e hospitalidade — ${fixture.id}',
        stadium.hospitality,
        FinanceKind.hospitality,
      );
      add(
        'retail',
        'Lojas e produtos oficiais — ${fixture.id}',
        stadium.retail,
        FinanceKind.retail,
      );
      add(
        'food',
        'Alimentação — ${fixture.id}',
        stadium.food,
        FinanceKind.food,
      );
      add(
        'stadium-ads',
        'Publicidade no estádio — ${fixture.id}',
        stadium.advertising,
        FinanceKind.stadiumAdvertising,
      );
      if (stadium.parking > 0) {
        add(
          'parking',
          'Estacionamento — ${fixture.id}',
          stadium.parking,
          FinanceKind.stadiumParking,
        );
      }
      if (stadium.museum > 0) {
        add(
          'museum',
          'Museu do clube — ${fixture.id}',
          stadium.museum,
          FinanceKind.stadiumMuseum,
        );
      }
    }

    return FinanceRoundResult(
      club: club.copyWith(money: balance, transferBudget: max(0, budget)),
      transactions: transactions,
    );
  }

  /// Partidas de competições adicionais não podem cobrar novamente salários,
  /// operações e patrocínio da rodada regular. Cotas de TV adicionais só
  /// existem quando configuradas para uma fase decisiva.
  static FinanceRoundResult settleAdditionalCompetitionMatch({
    required Club club,
    required MatchFixture fixture,
    required int season,
    required bool home,
    required int tablePosition,
  }) {
    final economy = CompetitionCatalog.economyFor(fixture.competitionId);
    final phaseTv = switch (fixture.stageId) {
      PromotionGroupEngine.groupStage => economy.groupTv,
      PromotionGroupEngine.finalStage => economy.finalTv,
      _ => 0,
    };
    var balance = club.money;
    final transactions = <FinanceTransaction>[];

    void add(String suffix, String description, int amount, FinanceKind kind) {
      balance += amount;
      transactions.add(
        FinanceTransaction(
          id: '${season}_${fixture.id}_${club.id}_$suffix',
          season: season,
          round: fixture.round,
          description: description,
          amount: amount,
          kind: kind,
          createdAt: fixture.date,
        ),
      );
    }

    if (phaseTv > 0) add('phase-tv', 'Direitos de transmissão — fase decisiva', phaseTv, FinanceKind.tvRights);
    if (!home || fixture.neutralVenue) return FinanceRoundResult(club: club.copyWith(money: balance), transactions: transactions);
    final stadium = StadiumEngine.settleMatchday(club: club, tablePosition: tablePosition);
    add(
      'tickets',
      'Bilheteria — ${fixture.id} (${stadium.attendance} torcedores)',
      stadium.ticketing,
      FinanceKind.matchday,
    );
    add(
      'hospitality',
      'Camarotes e hospitalidade — ${fixture.id}',
      stadium.hospitality,
      FinanceKind.hospitality,
    );
    add(
      'retail',
      'Lojas e produtos oficiais — ${fixture.id}',
      stadium.retail,
      FinanceKind.retail,
    );
    add(
      'food',
      'Alimentação — ${fixture.id}',
      stadium.food,
      FinanceKind.food,
    );
    add(
      'stadium-ads',
      'Publicidade no estádio — ${fixture.id}',
      stadium.advertising,
      FinanceKind.stadiumAdvertising,
    );
    if (stadium.parking > 0) {
      add(
        'parking',
        'Estacionamento — ${fixture.id}',
        stadium.parking,
        FinanceKind.stadiumParking,
      );
    }
    if (stadium.museum > 0) {
      add(
        'museum',
        'Museu do clube — ${fixture.id}',
        stadium.museum,
        FinanceKind.stadiumMuseum,
      );
    }

    return FinanceRoundResult(
      club: club.copyWith(money: balance),
      transactions: transactions,
    );
  }

}
