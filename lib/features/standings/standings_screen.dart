import '../../game/competition/opening_group_engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/state/game_controller.dart';
import '../../app/widgets/common.dart';
import '../../core/theme/app_colors.dart';
import '../../data/competition_catalog.dart';
import '../../game/league/league_engine.dart';
import '../../game/competition/division_progression_engine.dart';
import '../../game/competition/promotion_group_engine.dart';
import '../../game/competition/group_knockout_progression_engine.dart';
import '../clubs/club_profile_screen.dart';
import 'national_cup_screen.dart';

class StandingsScreen extends ConsumerStatefulWidget {
  const StandingsScreen({super.key});

  @override
  ConsumerState<StandingsScreen> createState() => _StandingsScreenState();
}

class _StandingsScreenState extends ConsumerState<StandingsScreen> {
  static const _continentalSecondary = Color(0xFF55A8FF);
  String? _selectedSeriesId;
  String? _selectedGroupId;
  String? _selectedKnockoutStage;

  @override
  Widget build(BuildContext context) {
    final career = ref.watch(gameControllerProvider).career!;
    final availableSeries = career.competitionStates
        .map(
          (state) => CompetitionCatalog.competitionByIdOrNull(
            state.competitionId,
          ),
        )
        .whereType<CompetitionSeries>()
        .toList(growable: false);
    final fallback = CompetitionCatalog.seriesById(career.primaryCompetitionId);
    final series = availableSeries.firstWhere(
      (item) => item.id == _selectedSeriesId,
      orElse: () => availableSeries.firstWhere((item) => item.id == career.primaryCompetitionId, orElse: () => fallback),
    );
    final competitionName = CompetitionCatalog.displayNameFor(series);
    final competitionState = career.competitionStateFor(series.id);
    final seriesClubIds = competitionState.participantClubIds.toSet();
    final seriesClubs = career.clubs
        .where((club) => seriesClubIds.contains(club.id))
        .toList(growable: false);
    final seriesFixtures = career.fixturesForCompetition(series.id);
    final knockout = series.groupKnockoutRules;
    final groupedOpening = OpeningGroupEngine.isGrouped(seriesFixtures);
    final groupTables = groupedOpening
        ? competitionState.stages.where((s) => s.id == 'main').firstOrNull?.standingsByGroup
        : knockout == null || competitionState.stages.isEmpty
          ? null : competitionState.stages.first.standingsByGroup;
    final groupIds = groupTables?.keys.toList() ?? <String>[];
    final defaultGroup = groupTables?.entries.where((e) => e.value.any((r) => r.clubId == career.userClubId)).firstOrNull?.key
        ?? groupIds.firstOrNull;
    final selectedGroup = _selectedGroupId == 'overall' || groupIds.contains(_selectedGroupId)
        ? _selectedGroupId : defaultGroup;
    final standings = groupTables?[selectedGroup] ?? competitionState.standings;
    final movements = knockout == null && !groupedOpening ? LeagueEngine.positionMovement(seriesClubs, seriesFixtures) : <String, int>{};
    final knockoutStages = competitionState.stages.where((s) => s.id != 'groups' && knockout != null).toList();
    final selectedStage = knockoutStages.any((s) => s.id == _selectedKnockoutStage)
        ? _selectedKnockoutStage : knockoutStages.lastOrNull?.id;
    const stageLabels = {'round-64': 'Segunda fase', 'round-32': 'Terceira fase',
      'round-16': 'Oitavas de final', 'quarterfinal': 'Quartas de final',
      'semifinal': 'Semifinais', 'access-playoff': 'Playoffs de acesso', 'final': 'Final'};
    final dOutcome = knockout != null && competitionState.completed
        ? GroupKnockoutProgressionEngine.outcome(competition: series,
          orderedClubIds: competitionState.participantClubIds, clubs: seriesClubs,
          fixtures: seriesFixtures, season: career.season) : null;
    final showSerieAZones = series.id == 'br-series-a';
    final rules = series.divisionRules;
    final descent = series.id == 'br-series-c' && career.leagueSetup.isLoaded('br-series-d')
        ? series.exchangeValue(series.plannedRelegationCounts, career.season) ?? 2
        : rules?.relegationPlaces ?? 0;
    final showPromotion = (rules?.directPromotionPlaces ?? 0) > 0;
    final groupRules = rules?.promotionGroups;
    final groupStages = competitionState.stages.where((s) => s.id == PromotionGroupEngine.groupStage);
    final groups = groupStages.isEmpty ? null : groupStages.first;
    final finals = seriesFixtures.where((f) => f.stageId == PromotionGroupEngine.finalStage).toList();
    final champion = PromotionGroupEngine.champion(finals);
    final finalRanking = groupRules != null && groups != null && competitionState.completed
        ? PromotionGroupEngine.finalRanking(groupRules, groups, competitionState.standings, finals, fixtures: seriesFixtures) : const <String>[];
    final history = career.competitionHistory.where((r) => r.competitionId == series.id).toList().reversed;
    final promoted = groupRules != null && groups != null
        ? PromotionGroupEngine.promoted(groupRules, groups) : <String>{};
    String clubName(String id) => career.clubs.where((c) => c.id == id).firstOrNull?.name ?? id;
    final playoffs = seriesFixtures.where((fixture) => fixture.stageId == DivisionProgressionEngine.playoffStage).toList();

    final playoffWinners = <String>[];
    for (final pair in rules?.promotionPlayoffs ?? const <PromotionPlayoffPair>[]) {
      if (standings.length < pair.lowerRank) {
        continue;
      }
      final higher = standings[pair.higherRank - 1].clubId;
      final lower = standings[pair.lowerRank - 1].clubId;
      final legs = playoffs.where((fixture) =>
          {fixture.homeClubId, fixture.awayClubId}.containsAll([higher, lower])).toList();
      final winner = DivisionProgressionEngine.playoffWinner(legs, higher, lower);
      if (winner != null) {
        playoffWinners.add(career.clubs.firstWhere((club) => club.id == winner).name);
      }
    }

    return PremiumScaffold(
      appBar: GameTopBar(
        title: competitionName,
        subtitle:
            'Classificação • Temporada ${career.season} • após ${competitionState.roundIndex} rodada(s)',
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionCard(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.emoji_events_rounded,
                        size: 18,
                        color: AppColors.green,
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          competitionName,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (availableSeries.length > 1) ...[
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: series.id,
                      decoration: const InputDecoration(
                        labelText: 'Competição',
                        isDense: true,
                      ),
                      items: availableSeries
                          .map(
                            (item) => DropdownMenuItem(
                              value: item.id,
                              child: Text(CompetitionCatalog.displayNameFor(item)),
                            ),
                          )
                          .toList(growable: false),
                      onChanged: (value) => setState(() { _selectedSeriesId = value; _selectedGroupId = null; _selectedKnockoutStage = null; }),
                    ),
                  ],
                ],
              ),
            ),
            if (career.competitionStateOrNull('br-national-cup') != null)
              OutlinedButton.icon(
                icon: const Icon(Icons.emoji_events_outlined),
                label: const Text('Copa Nacional'),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const NationalCupScreen(),
                )),
              ),
            if ((knockout != null || groupedOpening) && groupIds.isNotEmpty)
              SectionCard(padding: const EdgeInsets.all(10), child: DropdownButtonFormField<String>(
                key: ValueKey('group-${series.id}-$selectedGroup'), initialValue: selectedGroup,
                decoration: const InputDecoration(labelText: 'Grupo / campanha', isDense: true),
                items: [for (final id in groupIds) DropdownMenuItem(value: id, child: Text('Grupo $id')),
                  DropdownMenuItem(value: 'overall', child: Text(groupedOpening ? 'Ordem de vagas' : competitionState.completed ? 'Classificação final' : 'Campanha acumulada'))],
                onChanged: (value) => setState(() => _selectedGroupId = value),
              )),
            const SizedBox(height: 8),
            SectionCard(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 14,
                  horizontalMargin: 8,
                  columns: const [
                    DataColumn(label: Text('#')),
                    DataColumn(label: Text('Clube')),
                    DataColumn(label: Text('PTS')),
                    DataColumn(label: Text('J')),
                    DataColumn(label: Text('V')),
                    DataColumn(label: Text('E')),
                    DataColumn(label: Text('D')),
                    DataColumn(label: Text('GP')),
                    DataColumn(label: Text('GC')),
                    DataColumn(label: Text('SG')),
                  ],
                  rows: standings.asMap().entries.map((entry) {
                    final standing = entry.value;
                    final club = career.clubs.firstWhere(
                      (item) => item.id == standing.clubId,
                    );
                    final isUser = club.id == career.userClubId;
                    final zone = groupedOpening ? (entry.key < (selectedGroup == 'overall' ? 8 : 4) ? _continentalSecondary :
                        entry.key >= standings.length - (selectedGroup == 'overall' ? 6 : 3) ? AppColors.danger : null) : knockout != null ? (selectedGroup != 'overall' && entry.key < knockout.qualifiersPerGroup ? _continentalSecondary : selectedGroup == 'overall' && (dOutcome?.promotedClubIds.contains(standing.clubId) ?? false) ? AppColors.green : null) : showSerieAZones ? _zoneColor(entry.key) :
                        rules != null && (showPromotion || groupRules != null) ? (entry.key < rules.directPromotionPlaces ? AppColors.green :
                          (rules.promotionPlayoffs.any((pair) => pair.higherRank == entry.key + 1 || pair.lowerRank == entry.key + 1) || (groupRules?.seedRanks.any((ranks) => ranks.contains(entry.key + 1)) ?? false)) ? _continentalSecondary :
                          entry.key >= standings.length - descent ? AppColors.danger : null) : null;
                    final movement = movements[standing.clubId] ?? 0;
                    return DataRow(
                      color: WidgetStatePropertyAll(
                        isUser
                            ? AppColors.green.withValues(alpha: .10)
                            : zone?.withValues(alpha: .045),
                      ),
                      cells: [
                        DataCell(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 4,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: zone ?? AppColors.border,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 7),
                              SizedBox(
                                width: 23,
                                child: Text(
                                  '${entry.key + 1}',
                                  style: TextStyle(
                                    color: zone ?? Colors.white,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              _MovementIndicator(movement: movement),
                            ],
                          ),
                        ),
                        DataCell(
                          Row(
                            children: [
                              ClubBadge(club: club, size: 26),
                              const SizedBox(width: 7),
                              SizedBox(
                                width: 122,
                                child: Text(
                                  club.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight:
                                        isUser ? FontWeight.w900 : FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ClubProfileScreen(clubId: club.id),
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            '${standing.points}',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                        DataCell(Text('${standing.played}')),
                        DataCell(Text('${standing.wins}')),
                        DataCell(Text('${standing.draws}')),
                        DataCell(Text('${standing.losses}')),
                        DataCell(Text('${standing.goalsFor}')),
                        DataCell(Text('${standing.goalsAgainst}')),
                        DataCell(
                          Text(
                            '${standing.goalDifference > 0 ? '+' : ''}${standing.goalDifference}',
                          ),
                        ),
                      ],
                    );
                  }).toList(growable: false),
                ),
              ),
            ),
            if (knockout != null) ...[
              const SizedBox(height: 8),
              const SectionCard(padding: EdgeInsets.all(12), child: Text('Quatro classificados por grupo • seis acessos à Série C')),
              if (knockoutStages.isNotEmpty)
                SectionCard(padding: const EdgeInsets.all(12), child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
                    DropdownButtonFormField<String>(key: ValueKey('stage-$selectedStage'), initialValue: selectedStage,
                      decoration: const InputDecoration(labelText: 'Fase eliminatória', isDense: true),
                      items: [for (final stage in knockoutStages) DropdownMenuItem(value: stage.id, child: Text(stageLabels[stage.id] ?? stage.id))],
                      onChanged: (value) => setState(() => _selectedKnockoutStage = value)),
                    for (final f in seriesFixtures.where((f) => f.stageId == selectedStage))
                      Padding(padding: const EdgeInsets.only(top: 6), child: Text(
                        '${f.leg == 1 ? 'Ida' : 'Volta'}: ${clubName(f.homeClubId)} ${f.score?.display ?? 'x'} ${clubName(f.awayClubId)}${f.penaltyScore == null ? '' : ' • Pênaltis: ${f.penaltyScore!.display}'}')),
                  ],
                )),
              if (dOutcome != null) SectionCard(padding: const EdgeInsets.all(12), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Campeão: ${clubName(dOutcome.championId)}', style: const TextStyle(color: AppColors.green)),
                  Text('Acessos: ${dOutcome.promotedClubIds.map(clubName).join(', ')}'),
                ],
              )),
            ],
            if (showPromotion) ...[
              const SizedBox(height: 8),
              SectionCard(
                padding: const EdgeInsets.all(12),
                child: Text('1º–2º: acesso direto • 3º–6º: playoffs • 17º–20º: ${career.leagueSetup.isLoaded('br-series-c') ? 'rebaixamento' : 'zona de descenso (divisão inferior não carregada)' }.'),
              ),
              if (playoffs.isNotEmpty)
                SectionCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Playoffs de acesso', style: TextStyle(fontWeight: FontWeight.w900)),
                      if (playoffWinners.isNotEmpty)
                        Text('Acesso confirmado: ${playoffWinners.join(', ')}',
                            style: const TextStyle(color: AppColors.green)),
                      for (final fixture in playoffs)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text('${career.clubs.firstWhere((club) => club.id == fixture.homeClubId).shortName} ${fixture.score?.display ?? 'x'} ${career.clubs.firstWhere((club) => club.id == fixture.awayClubId).shortName} • ${fixture.leg == 1 ? 'Ida' : 'Volta'}'),
                        ),

                    ],
                  ),
                ),
            ],
            if (groupRules != null) ...[
              const SizedBox(height: 8),
              SectionCard(padding: const EdgeInsets.all(12), child: Text(
                groupedOpening ? 'Quatro classificados e três na zona de descenso por grupo (regra provisória de 2028).' :
                '1º–8º: quadrangulares • ${standings.length - descent + 1}º–${standings.length}º: ${career.leagueSetup.isLoaded('br-series-d') ? 'rebaixamento' : 'zona de descenso (Série D não carregada)'}.')),
              if (groups != null)
                for (final entry in groups.standingsByGroup.entries)
                  SectionCard(padding: const EdgeInsets.all(12), child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.key == 'group-1' ? 'Quadrangular B' : 'Quadrangular C', style: const TextStyle(fontWeight: FontWeight.w900)),
                      for (final row in entry.value)
                        Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(
                          '${entry.value.indexOf(row) + 1}º ${clubName(row.clubId)} • ${row.points} pts • ${row.played} J${promoted.contains(row.clubId) ? ' • Acesso' : ''}')),
                    ],
                  )),
              if (finals.isNotEmpty)
                SectionCard(padding: const EdgeInsets.all(12), child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Final', style: TextStyle(fontWeight: FontWeight.w900)),
                    for (final f in finals)
                      Text('${f.leg == 1 ? 'Ida' : 'Volta'}: ${clubName(f.homeClubId)} ${f.score?.display ?? 'x'} ${clubName(f.awayClubId)}${f.penaltyScore == null ? '' : ' • Pênaltis: ${f.penaltyScore!.display}'}'),
                    if (champion != null) Text('Campeão: ${clubName(champion)}${finals.first.score!.home + finals.last.score!.away == finals.first.score!.away + finals.last.score!.home ? (finals.any((f) => f.penaltyScore != null) ? ' (nos pênaltis)' : ' (desempate legado)') : ''}', style: const TextStyle(color: AppColors.green)),
                  ],
                )),
            ],
            if (finalRanking.isNotEmpty)
              SectionCard(padding: const EdgeInsets.all(12), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Classificação final', style: TextStyle(fontWeight: FontWeight.w900)),
                  for (var i = 0; i < finalRanking.length; i++)
                    Text('${i + 1}º ${clubName(finalRanking[i])}'),
                ],
              )),
            if (history.isNotEmpty)
              SectionCard(padding: const EdgeInsets.all(12), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Histórico da competição', style: TextStyle(fontWeight: FontWeight.w900)),
                  for (final record in history.take(5)) ...[
                    Text('${record.season} • Campeão: ${clubName(record.championId)}'),
                    if (record.promotedClubIds.isNotEmpty)
                      Text('Acesso: ${record.promotedClubIds.map(clubName).join(', ')}'),
                  ],
                ],
              )),
            if (showSerieAZones) ...[
              const SizedBox(height: 8),
              const Row(
                children: [
                  Expanded(
                    child: _ZoneChip(
                    color: AppColors.green,
                    title: 'Libertadores',
                    positions: '1º–4º',
                  ),
                ),
                SizedBox(width: 6),
                Expanded(
                  child: _ZoneChip(
                    color: _continentalSecondary,
                    title: 'Sul-Americana',
                    positions: '5º–12º',
                  ),
                ),
                SizedBox(width: 6),
                Expanded(
                  child: _ZoneChip(
                    color: AppColors.danger,
                    title: 'Rebaixamento',
                    positions: '17º–20º',
                  ),
                ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  static Color? _zoneColor(int zeroBasedPosition) {
    if (zeroBasedPosition < 4) return AppColors.green;
    if (zeroBasedPosition < 12) return _continentalSecondary;
    if (zeroBasedPosition >= 16) return AppColors.danger;
    return null;
  }
}

class _MovementIndicator extends StatelessWidget {
  const _MovementIndicator({required this.movement});

  final int movement;

  @override
  Widget build(BuildContext context) {
    final up = movement > 0;
    final down = movement < 0;
    final color = up
        ? AppColors.green
        : down
            ? AppColors.danger
            : AppColors.muted;
    final icon = up
        ? Icons.arrow_drop_up_rounded
        : down
            ? Icons.arrow_drop_down_rounded
            : Icons.remove_rounded;
    return SizedBox(
      width: 28,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 16),
          if (movement != 0)
            Text(
              '${movement.abs()}',
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w900,
              ),
            ),
        ],
      ),
    );
  }
}

class _ZoneChip extends StatelessWidget {
  const _ZoneChip({
    required this.color,
    required this.title,
    required this.positions,
  });

  final Color color;
  final String title;
  final String positions;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: .28)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              '$title • $positions',
              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      );
}
