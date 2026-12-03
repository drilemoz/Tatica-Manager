import 'dart:math';

import '../../data/competition_catalog.dart';
import '../../domain/club/club.dart';
import '../../domain/finance/finance.dart';
import '../../domain/finance/sponsorship.dart';
import '../../domain/match/match_models.dart';
import '../../domain/season/career_state.dart';
import '../league/league_engine.dart';
import '../stadium/stadium_engine.dart';
import 'sponsorship_engine.dart';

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
    final competitionFixtures = fixtures
        .where((item) => item.competitionId == fixture.competitionId)
        .toList(growable: false);
    final participantIds = <String>{
      for (final item in competitionFixtures) ...[item.homeClubId, item.awayClubId],
    };
    final standings = LeagueEngine.rebuildStandings(
      clubs.where((club) => participantIds.contains(club.id)).toList(),
      competitionFixtures,
    );
    final rounds = competitionFixtures.fold<int>(
      0, (total, item) => max(total, item.round),
    );
    final transactions = <FinanceTransaction>[];
    final updated = clubs.map((club) {
      if (club.id != fixture.homeClubId && club.id != fixture.awayClubId) {
        return club;
      }
      final primaryId = club.id == career.userClubId
          ? career.primaryCompetitionId
          : CompetitionCatalog.primarySeriesForClub(club.id).id;
      final home = club.id == fixture.homeClubId;
      final position = max(1, standings.indexWhere((row) => row.clubId == club.id) + 1);
      // A CPU não passa pelo painel de propostas do usuário. Mantém seus
      // contratos ativos e repõe apenas as cotas básicas ausentes da liga.
      var accountingClub = club;
      if (fixture.competitionId == primaryId &&
          (club.id != career.userClubId || career.managerUnemployed)) {
        final activeTypes = SponsorshipEngine.contractsFor(
          club, season: career.season,
        ).map((contract) => contract.type).toSet();
        final defaults = SponsorshipEngine.defaultContracts(
          club, season: career.season,
        ).where((contract) =>
            contract.type != SponsorshipType.stadium &&
            !activeTypes.contains(contract.type));
        accountingClub = club.copyWith(
          sponsorships: [...club.sponsorships, ...defaults],
        );
      }
      final result = fixture.competitionId == primaryId
          ? settleUserRound(
              club: accountingClub, fixture: fixture, season: career.season,
              round: fixture.round, home: home, tablePosition: position,
              roundsPerSeason: rounds > 0 ? rounds : 38,
              participants: participantIds.length,
            )
          : settleAdditionalCompetitionMatch(
              club: accountingClub, fixture: fixture, season: career.season,
              home: home, tablePosition: position,
            );
      if (club.id == career.userClubId) transactions.addAll(result.transactions);
      final won = score != null && (home ? score.home > score.away : score.away > score.home);
      final participants = participantsByClub[club.id] ?? const <String>{};
      final bonus = won ? club.squad.where((player) => player.loan == null &&
          participants.contains(player.id)).fold<int>(0, (sum, player) =>
              sum + max(0, player.contract.winBonus)) : 0;
      if (bonus == 0) return result.club;
      if (club.id == career.userClubId) {
        transactions.add(FinanceTransaction(
          id: 'match-bonus-${club.id}-${fixture.id}', season: career.season,
          round: fixture.round, kind: FinanceKind.matchBonus,
          description: 'Bônus por vitória — participantes', amount: -bonus,
          createdAt: fixture.date,
        ));
      }
      return result.club.copyWith(money: result.club.money - bonus);
    }).toList(growable: false);
    return FixtureFinanceResult(clubs: updated, transactions: transactions);
  }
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

  /// Cotas simuladas: base igualitária, torcida e desempenho na tabela.
  static int televisionRevenue(Club club, int position, int participants) {
    final count = max(2, participants);
    final rank = position.clamp(1, count).toInt();
    final audience = club.fanBase.clamp(0.0, 1.0).toDouble();
    return 250000 + (100000 * audience).round() +
        (150000 * (count - rank) / (count - 1)).round();
  }

  /// Premiação fictícia da Série A: R$ 2 a 12 milhões por posição.
  static int leaguePrize(int position, int participants) {
    if (participants < 2 || position < 1 || position > participants) return 0;
    return 2000000 + 10000000 * (participants - position) ~/ (participants - 1);
  }

  /// Executado somente dentro da transição atômica de temporada. A tabela
  /// vem dos resultados concluídos, sem conceder prêmios a torneios vazios.
  static CareerState settleLeaguePrizes(CareerState state) {
    const competitionId = 'br-series-a';
    final fixtures = state.fixturesForCompetition(competitionId);
    if (fixtures.isEmpty || fixtures.any((f) => !f.played || f.score == null)) {
      return state;
    }
    final ids = <String>{for (final f in fixtures) ...[f.homeClubId, f.awayClubId]};
    final participants = state.clubs.where((c) => ids.contains(c.id)).toList();
    if (participants.length != 20 || fixtures.length != 380 ||
        participants.length != ids.length) {
      return state;
    }
    final standings = LeagueEngine.rebuildStandings(participants, fixtures);
    if (standings.any((row) => row.played != 38)) return state;
    final awards = <String, int>{
      for (var i = 0; i < standings.length; i++)
        standings[i].clubId: leaguePrize(i + 1, standings.length),
    };
    final ledger = [...state.finances];
    final clubs = state.clubs.map((club) {
      final award = awards[club.id];
      if (award == null) return club;
      if (club.id == state.userClubId) {
        ledger.add(FinanceTransaction(
          id: 'league-prize-${state.season}-$competitionId-${club.id}',
          season: state.season, round: 38,
          kind: FinanceKind.prizeMoney,
          description: 'Premiação Série A — ${standings.indexWhere((r) => r.clubId == club.id) + 1}º lugar',
          amount: award, createdAt: state.currentDate,
        ));
      }
      return club.copyWith(money: club.money + award);
    }).toList(growable: false);
    return state.copyWith(clubs: clubs, finances: ledger);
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

    add(
      'tv',
      'Direitos de transmissão — rodada $round',
      televisionRevenue(club, tablePosition, participants),
      FinanceKind.tvRights,
    );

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
  /// operações, TV e patrocínio da rodada da liga principal. Nesta fundação o
  /// efeito financeiro compartilhado fica restrito ao matchday; premiações e
  /// cotas específicas entram quando o regulamento real da competição existir.
  static FinanceRoundResult settleAdditionalCompetitionMatch({
    required Club club,
    required MatchFixture fixture,
    required int season,
    required bool home,
    required int tablePosition,
  }) {
    if (!home) {
      return FinanceRoundResult(club: club, transactions: const []);
    }
    final stadium = StadiumEngine.settleMatchday(
      club: club,
      tablePosition: tablePosition,
    );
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
