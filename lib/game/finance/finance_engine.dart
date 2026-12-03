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
  }) {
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
            )
          : settleAdditionalCompetitionMatch(
              club: accountingClub, fixture: fixture, season: career.season,
              home: home, tablePosition: position,
            );
      if (club.id == career.userClubId) transactions.addAll(result.transactions);
      return result.club;
    }).toList(growable: false);
    return FixtureFinanceResult(clubs: updated, transactions: transactions);
  }
  static FinanceRoundResult settleUserRound({
    required Club club,
    required MatchFixture fixture,
    required int season,
    required int round,
    required bool home,
    required int tablePosition,
    int roundsPerSeason = 38,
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
      400000,
      FinanceKind.tvRights,
    );

    final sponsorships = SponsorshipEngine.settleRound(
      club: club,
      season: season,
      tablePosition: tablePosition,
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
    }

    final wageCost = -(club.payroll / 4).round();
    add('wages', 'Salários — parcela semanal', wageCost, FinanceKind.wages);

    final operations = -StadiumEngine.operatingCost(club.stadium);
    add(
      'ops',
      'Custos operacionais da rodada',
      operations,
      FinanceKind.operations,
    );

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

    return FinanceRoundResult(
      club: club.copyWith(money: balance),
      transactions: transactions,
    );
  }

}
