enum CompetitionScope {
  nationalLeague,
  regionalLeague,
  domesticCup,
  continental,
  world,
}

enum CompetitionFormat {
  leagueDoubleRoundRobin,
  leagueSingleRoundRobin,
  knockout,
  groupAndKnockout,
  singleMatch,
}

extension CompetitionFormatX on CompetitionFormat {
  bool get hasLeagueTable => switch (this) {
        CompetitionFormat.leagueDoubleRoundRobin ||
        CompetitionFormat.leagueSingleRoundRobin => true,
        _ => false,
      };

  bool get hasAutomaticSchedule => switch (this) {
        CompetitionFormat.leagueDoubleRoundRobin ||
        CompetitionFormat.leagueSingleRoundRobin => true,
        _ => false,
      };
}

/// Valores de equilíbrio do jogo, não contratos ou prêmios oficiais.
class LeagueEconomyRules {
  const LeagueEconomyRules({
    this.tvBase = 250000,
    this.tvAudience = 100000,
    this.tvPerformance = 150000,
    this.prizeMinimum = 2000000,
    this.prizeMaximum = 12000000,
    this.sponsorPercent = 100,
    this.payrollPercent = 34,
    this.stadiumPercent = 22,
    this.youthPercent = 14,
    this.infrastructurePercent = 12,
    this.transferCashPercent = 100,
    this.groupTv = 0,
    this.finalTv = 0,
    this.groupPrize = 0,
    this.promotionPrize = 0,
    this.finalPrize = 0,
    this.titlePrize = 0,
    this.initialSalaryPercent = 100,
  });

  final int tvBase, tvAudience, tvPerformance;
  final int prizeMinimum, prizeMaximum, sponsorPercent;
  final int payrollPercent, stadiumPercent, youthPercent, infrastructurePercent;
  final int transferCashPercent;
  final int groupTv, finalTv, groupPrize, promotionPrize, finalPrize, titlePrize;
  final int initialSalaryPercent;

  int sponsorValue(int amount) => amount * sponsorPercent ~/ 100;
}

/// Regulamento independente dos participantes iniciais e do motor de partidas.
class LeagueDivisionRules {
  const LeagueDivisionRules({
    required this.tier,
    this.promoteTo,
    this.relegateTo,
    this.directPromotionPlaces = 0,
    this.relegationPlaces = 0,
    this.promotionPlayoffs = const [],
    this.promotionGroups,
  });

  final int tier;
  final String? promoteTo;
  final String? relegateTo;
  final int directPromotionPlaces;
  final int relegationPlaces;
  final List<PromotionPlayoffPair> promotionPlayoffs;
  final PromotionGroupRules? promotionGroups;

  int get promotionPlaces => directPromotionPlaces + promotionPlayoffs.length +
      (promotionGroups?.promotionPlaces ?? 0);
}

/// Configuração de fase de acesso após uma tabela regular. As posições são
/// relativas à classificação da fase anterior e começam em 1.
class PromotionGroupRules {
  const PromotionGroupRules({
    required this.seedRanks,
    this.roundTrips = 2,
    this.promotedPerGroup = 2,
    this.finalistsPerGroup = 1,
    this.finalLegs = 2,
  });

  final List<List<int>> seedRanks;
  final int roundTrips;
  final int promotedPerGroup;
  final int finalistsPerGroup;
  final int finalLegs;

  int get promotionPlaces => seedRanks.length * promotedPerGroup;
}

/// Fase inicial regional seguida de eliminatórias. Cotas por participação
/// são liquidadas na primeira partida disputada por clube e fase.
class GroupKnockoutRules {
  const GroupKnockoutRules({required this.groupCount, required this.groupSize,
    required this.qualifiersPerGroup, this.roundTrips = 2,
    this.knockoutLegs = 2, required this.knockoutEntrants,
    this.playoffAfterEntrants, this.playoffPromotions = 0,
    this.semifinalPromotions = 0, this.phaseParticipationGrants = const {},
    this.regionalPairSeeds = const [], this.playoffBetterCampaignOnTie = false});
  final int groupCount, groupSize, qualifiersPerGroup, roundTrips, knockoutLegs;
  final List<int> knockoutEntrants;
  final int? playoffAfterEntrants;
  final int playoffPromotions, semifinalPromotions;
  final Map<String, int> phaseParticipationGrants;
  /// Positive rank: odd group; negative rank: adjacent even group.
  /// Pair order is the official bracket order, first club hosts the return.
  final List<(int, int)> regionalPairSeeds;
  final bool playoffBetterCampaignOnTie;
  int get openingRounds => (groupSize - 1) * roundTrips;
  int get openingMatches => groupCount * groupSize * openingRounds ~/ 2;
  int get totalMatches => openingMatches + knockoutEntrants.fold<int>(0,
      (sum, entrants) => sum + entrants ~/ 2 * knockoutLegs) +
      (playoffAfterEntrants == null ? 0 : playoffAfterEntrants! ~/ 4 * knockoutLegs);
  int get promotionPlaces => semifinalPromotions + playoffPromotions;
}

class PromotionPlayoffPair {
  const PromotionPlayoffPair(this.higherRank, this.lowerRank, {this.legs = 2});

  final int higherRank;
  final int lowerRank;
  final int legs;
}

class CountryCompetition {
  const CountryCompetition({
    required this.id,
    required this.name,
    required this.code,
    required this.championships,
  });

  final String id;
  final String name;
  final String code;
  final List<ChampionshipCompetition> championships;
}

class ChampionshipCompetition {
  const ChampionshipCompetition({
    required this.id,
    required this.name,
    required this.series,
  });

  final String id;
  final String name;
  final List<CompetitionSeries> series;
}

/// Definição de competição disponível na instalação.
///
/// O nome histórico `CompetitionSeries` é preservado para não quebrar a
/// navegação/editor existentes. Os campos [scope] e [format] tornam a mesma
/// definição apta a representar futuramente ligas nacionais/regionais e a
/// conviver no catálogo com copas, torneios continentais e mundiais sem
/// alterar IDs já persistidos.
class CompetitionSeries {
  const CompetitionSeries({
    required this.id,
    required this.name,
    required this.clubIds,
    this.displayName,
    this.divisionRules,
    this.economyRules,
    this.activationPendingReason,
    this.scope = CompetitionScope.nationalLeague,
    this.format = CompetitionFormat.leagueDoubleRoundRobin,
    this.calendarPriority = 100,
    this.calendarStartMonth = 4,
    this.calendarStartDay = 12,
    this.referenceSeason = 2026,
    this.openingLeagueFormat,
    this.groupKnockoutRules,
    this.plannedParticipantCounts = const {},
    this.plannedLowerDivisionAccess = const {},
    this.plannedRelegationCounts = const {},
  });

  final String id;
  final String name;
  final String? displayName;
  final LeagueDivisionRules? divisionRules;
  final LeagueEconomyRules? economyRules;
  final String? activationPendingReason;
  bool get careerEnabled => activationPendingReason == null;
  final List<String> clubIds;
  final CompetitionScope scope;
  final CompetitionFormat format;

  /// Menor número = maior prioridade ao conciliar datas entre torneios.
  /// A definição atual usa um único valor; futuros calendários podem priorizar
  /// finais/copas sem mover essa responsabilidade para a UI.
  final int calendarPriority;

  /// Janela inicial usada pelos geradores automáticos. Competições com regras
  /// próprias (copas/grupos) podem ignorar estes campos quando tiverem seu
  /// gerador específico.
  final int calendarStartMonth;
  final int calendarStartDay;
  final int referenceSeason;
  final CompetitionFormat? openingLeagueFormat;
  final GroupKnockoutRules? groupKnockoutRules;

  /// Projeção de tamanho por temporada, apenas informativa até o motor
  /// suportar expansão e entrada de participantes de outras divisões.
  final Map<int, int> plannedParticipantCounts;
  /// Planning only: keys identify the season that is ending.
  final Map<int, int> plannedLowerDivisionAccess, plannedRelegationCounts;

  /// Most recent published parameter; after 2028 the game provisionally
  /// retains the last known exchange until a new regulation is installed.
  int? exchangeValue(Map<int, int> values, int season) {
    final years = values.keys.where((year) => year <= season).toList()..sort();
    return years.isEmpty ? null : values[years.last];
  }

  int plannedParticipantCount(int season) {
    var count = clubIds.length;
    var latest = referenceSeason;
    for (final entry in plannedParticipantCounts.entries) {
      if (entry.key <= season && entry.key >= latest) {
        latest = entry.key;
        count = entry.value;
      }
    }
    return count;
  }
}

abstract final class CompetitionCatalog {
  static const brazil = CountryCompetition(
    id: 'br',
    name: 'Brasil',
    code: 'BR',
    championships: [
      ChampionshipCompetition(
        id: 'br-national-league',
        name: 'Liga Nacional',
        series: [
          CompetitionSeries(
            id: 'br-series-a',
            name: 'Série A',
            displayName: 'Campeonato Brasileiro Série A',
            economyRules: LeagueEconomyRules(),
            divisionRules: LeagueDivisionRules(
              tier: 1, relegateTo: 'br-series-b', relegationPlaces: 4,
            ),
            clubIds: [
              'br-club-001',
              'br-club-002',
              'br-club-003',
              'br-club-004',
              'br-club-005',
              'br-club-006',
              'br-club-007',
              'br-club-008',
              'br-club-009',
              'br-club-010',
              'br-club-011',
              'br-club-012',
              'br-club-013',
              'br-club-014',
              'br-club-015',
              'br-club-016',
              'br-club-017',
              'br-club-018',
              'br-club-019',
              'br-club-020',
            ],
          ),
          CompetitionSeries(
            id: 'br-series-b',
            name: 'Série B',
            displayName: 'Campeonato Brasileiro Série B',
            economyRules: LeagueEconomyRules(
              tvBase: 100000, tvAudience: 40000, tvPerformance: 60000,
              prizeMinimum: 500000, prizeMaximum: 3000000,
              sponsorPercent: 45, payrollPercent: 45, stadiumPercent: 14,
              youthPercent: 15, infrastructurePercent: 10,
              transferCashPercent: 35,
            ),
            calendarStartMonth: 3,
            calendarStartDay: 21,
            divisionRules: LeagueDivisionRules(
              tier: 2,
              promoteTo: 'br-series-a',
              relegateTo: 'br-series-c',
              directPromotionPlaces: 2,
              relegationPlaces: 4,
              promotionPlayoffs: [PromotionPlayoffPair(3, 6), PromotionPlayoffPair(4, 5)],
            ),
            clubIds: [
              'br-club-021',
              'br-club-022',
              'br-club-023',
              'br-club-024',
              'br-club-025',
              'br-club-026',
              'br-club-027',
              'br-club-028',
              'br-club-029',
              'br-club-030',
              'br-club-031',
              'br-club-032',
              'br-club-033',
              'br-club-034',
              'br-club-035',
              'br-club-036',
              'br-club-037',
              'br-club-038',
              'br-club-039',
              'br-club-040',
            ],
          ),
          CompetitionSeries(
            id: 'br-series-c',
            name: 'Série C',
            displayName: 'Campeonato Brasileiro Série C',
            // Valores provisórios do jogo, não receitas oficiais.
            economyRules: LeagueEconomyRules(
              tvBase: 50000, tvAudience: 20000, tvPerformance: 30000,
              prizeMinimum: 250000, prizeMaximum: 1500000,
              sponsorPercent: 25, payrollPercent: 45, stadiumPercent: 14,
              youthPercent: 15, infrastructurePercent: 10,
              transferCashPercent: 25,
              groupTv: 75000, finalTv: 125000,
              groupPrize: 250000, promotionPrize: 350000,
              finalPrize: 200000, titlePrize: 300000,
              initialSalaryPercent: 75,
            ),
            format: CompetitionFormat.leagueSingleRoundRobin,
            openingLeagueFormat: CompetitionFormat.leagueSingleRoundRobin,
            calendarStartMonth: 4,
            calendarStartDay: 5,
            plannedParticipantCounts: {2027: 24, 2028: 28},
            plannedLowerDivisionAccess: {2026: 6, 2027: 6, 2028: 6},
            plannedRelegationCounts: {2026: 2, 2027: 2, 2028: 6},
            divisionRules: LeagueDivisionRules(
              tier: 3,
              promoteTo: 'br-series-b',
              relegateTo: 'br-series-d',
              relegationPlaces: 2,
              promotionGroups: PromotionGroupRules(
                seedRanks: [[1, 4, 5, 8], [2, 3, 6, 7]],
              ),
            ),
            clubIds: [
              'br-club-041',
              'br-club-042',
              'br-club-043',
              'br-club-044',
              'br-club-045',
              'br-club-046',
              'br-club-047',
              'br-club-048',
              'br-club-049',
              'br-club-050',
              'br-club-051',
              'br-club-052',
              'br-club-053',
              'br-club-054',
              'br-club-055',
              'br-club-056',
              'br-club-057',
              'br-club-058',
              'br-club-059',
              'br-club-060',
            ],
          ),
          CompetitionSeries(
            id: 'br-series-d', name: 'Série D',
            displayName: 'Campeonato Brasileiro Série D',
            format: CompetitionFormat.groupAndKnockout,
            calendarStartMonth: 4, calendarStartDay: 5,
            divisionRules: LeagueDivisionRules(tier: 4, promoteTo: 'br-series-c'),
            groupKnockoutRules: GroupKnockoutRules(
              groupCount: 16, groupSize: 6, qualifiersPerGroup: 4,
              knockoutEntrants: [64, 32, 16, 8, 4, 2],
              regionalPairSeeds: [(1, -4), (-2, 3), (-1, 4), (2, -3)],
              playoffBetterCampaignOnTie: true,
              playoffAfterEntrants: 8, playoffPromotions: 2, semifinalPromotions: 4,
              phaseParticipationGrants: {'groups': 500000, 'round-64': 100000,
                'round-32': 150000, 'round-16': 180000, 'quarterfinal': 180000,
                'access-playoff': 180000, 'semifinal': 180000, 'final': 300000},
            ),
            // Economia simulada, distinta das cotas informativas acima.
            economyRules: LeagueEconomyRules(tvBase: 0, tvAudience: 0,
              tvPerformance: 0, prizeMinimum: 0, prizeMaximum: 0,
              sponsorPercent: 12, payrollPercent: 50, stadiumPercent: 12,
              youthPercent: 10, infrastructurePercent: 8,
              transferCashPercent: 15, initialSalaryPercent: 50),
            clubIds: [
              'br-club-061', 'br-club-062', 'br-club-063', 'br-club-064', 'br-club-065', 'br-club-066',
              'br-club-067', 'br-club-068', 'br-club-069', 'br-club-070', 'br-club-071', 'br-club-072',
              'br-club-073', 'br-club-074', 'br-club-075', 'br-club-076', 'br-club-077', 'br-club-078',
              'br-club-079', 'br-club-080', 'br-club-081', 'br-club-082', 'br-club-083', 'br-club-084',
              'br-club-085', 'br-club-086', 'br-club-087', 'br-club-088', 'br-club-089', 'br-club-090',
              'br-club-091', 'br-club-092', 'br-club-093', 'br-club-094', 'br-club-095', 'br-club-096',
              'br-club-097', 'br-club-098', 'br-club-099', 'br-club-100', 'br-club-101', 'br-club-102',
              'br-club-103', 'br-club-104', 'br-club-105', 'br-club-106', 'br-club-107', 'br-club-108',
              'br-club-109', 'br-club-110', 'br-club-111', 'br-club-112', 'br-club-113', 'br-club-114',
              'br-club-115', 'br-club-116', 'br-club-117', 'br-club-118', 'br-club-119', 'br-club-120',
              'br-club-121', 'br-club-122', 'br-club-123', 'br-club-124', 'br-club-125', 'br-club-126',
              'br-club-127', 'br-club-128', 'br-club-129', 'br-club-130', 'br-club-131', 'br-club-132',
              'br-club-133', 'br-club-134', 'br-club-135', 'br-club-136', 'br-club-137', 'br-club-138',
              'br-club-139', 'br-club-140', 'br-club-141', 'br-club-142', 'br-club-143', 'br-club-144',
              'br-club-145', 'br-club-146', 'br-club-147', 'br-club-148', 'br-club-149', 'br-club-150',
              'br-club-151', 'br-club-152', 'br-club-153', 'br-club-154', 'br-club-155', 'br-club-156',
            ],
          ),
        ],
      ),
    ],
  );

  static const countries = [brazil];

  /// Definition only: excluded from allSeries/allCompetitions until a
  /// qualification provider and cup engine can generate valid careers.
  static const plannedNationalCup = CompetitionSeries(
    id: 'br-national-cup', name: 'Copa Nacional', clubIds: [],
    scope: CompetitionScope.domesticCup, format: CompetitionFormat.knockout,
    calendarStartMonth: 2, calendarStartDay: 18,
    activationPendingReason: 'Aguarda validação integrada, finanças e interface.',
  );

  /// Torneios que não pertencem a um único país, como competições
  /// continentais ou mundiais. A lista permanece vazia até os dados reais
  /// serem cadastrados; ela existe para evitar encaixar Libertadores/Mundial
  /// artificialmente dentro do catálogo de um país.
  static const List<CompetitionSeries> internationalCompetitions = [];

  /// Competições domésticas organizadas por país. O nome histórico é mantido
  /// por compatibilidade com editor e navegação já existentes.
  static List<CompetitionSeries> get allSeries => [
        for (final country in countries)
          for (final championship in country.championships)
            ...championship.series,
      ];

  static List<CompetitionSeries> get allCompetitions => [
        ...allSeries,
        ...internationalCompetitions,
      ];

  static CompetitionSeries primarySeriesForClub(String clubId) {
    final national = allCompetitions.where(
      (competition) =>
          competition.scope == CompetitionScope.nationalLeague &&
          competition.clubIds.contains(clubId),
    );
    if (national.isNotEmpty) return national.first;
    for (final competition in allCompetitions) {
      if (competition.clubIds.contains(clubId)) return competition;
    }
    return allCompetitions.first;
  }

  static String displayNameFor(CompetitionSeries series) =>
      series.displayName ?? series.name;

  static CompetitionSeries? competitionByIdOrNull(String id) {
    for (final competition in allCompetitions) {
      if (competition.id == id) return competition;
    }
    return null;
  }

  static CompetitionSeries seriesById(String id) =>
      competitionByIdOrNull(id) ?? allCompetitions.first;

  static LeagueEconomyRules economyFor(String competitionId) =>
      competitionByIdOrNull(competitionId)?.economyRules ??
      const LeagueEconomyRules();

  static String displayNameForId(String id) {
    final competition = competitionByIdOrNull(id);
    if (id == plannedNationalCup.id) return plannedNationalCup.name;
    return competition == null ? id : displayNameFor(competition);
  }
}
