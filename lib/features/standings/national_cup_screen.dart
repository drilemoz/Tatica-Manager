import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/state/game_controller.dart';
import '../../app/widgets/common.dart';
import '../../core/utils/formatters.dart';
import '../../game/competition/national_cup_engine.dart';
import '../../game/competition/national_cup_progress.dart';
import '../../game/competition/staged_cup_rules.dart';

/// Only reachable in careers that already contain the experimental cup.
class NationalCupScreen extends ConsumerStatefulWidget {
  const NationalCupScreen({super.key});
  @override
  ConsumerState<NationalCupScreen> createState() => _NationalCupScreenState();
}

class _NationalCupScreenState extends ConsumerState<NationalCupScreen> {
  String? _phase;
  bool _myClub = false;
  @override
  Widget build(BuildContext context) {
    final career = ref.watch(gameControllerProvider).career!;
    final id = NationalCupEngine.rules.competitionId;
    final cup = career.competitionStateOrNull(id);
    final phases = NationalCupRules.forSeason(career.season).phases;
    final preferred = _phase ?? cup?.stageId;
    final phase = phases.any((p) => p.id == preferred) ? preferred! : phases.first.id;
    final fixtures = career.fixturesForCompetition(id);
    final phaseGames = fixtures.where((f) => f.stageId == phase).toList();
    final games = phaseGames.where((f) => !_myClub ||
        f.homeClubId == career.userClubId || f.awayClubId == career.userClubId).toList()
      ..sort((a,b) { final tie = (a.tieId ?? '').compareTo(b.tieId ?? ''); return tie != 0 ? tie : a.leg.compareTo(b.leg); });
    final names = {for (final c in career.clubs) c.id: c.name};
    String name(String key) => names[key] ?? key;
    final champion = NationalCupEngine.champion(fixtures);
    final target = NationalCupProgress.targetPhase(career, career.userClubId);
    final history = career.competitionHistory.where((r) => r.competitionId == id).toList()
      ..sort((a,b) => b.season.compareTo(a.season));
    return PremiumScaffold(
      appBar: GameTopBar(title: 'Copa Nacional', subtitle: 'Temporada ${career.season} • Experimental'),
      body: ListView(padding: const EdgeInsets.all(10), children: [
        SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${cup?.participantClubIds.length ?? 0} clubes • ${fixtures.where((f) => f.played).length}/${NationalCupRules.forSeason(career.season).totalMatches} jogos'),
          if (champion != null) Text('Campeão: ${name(champion)}'),
          if (target != null) Text('Meta da diretoria: chegar à ${NationalCupProgress.label(phases[target].id)}'),
          Text(NationalCupProgress.objectiveStatus(career, career.userClubId)),
          const SizedBox(height: 6),
          if (target != null) Text('Impacto na confiança da diretoria: ${NationalCupProgress.confidenceAdjustment(career, career.userClubId)} p.p. (após início da liga).'),
        ])),
        const SizedBox(height: 8),
        SectionCard(child: DropdownButtonFormField<String>(
          key: ValueKey(phase), initialValue: phase,
          decoration: const InputDecoration(labelText: 'Fase', isDense: true),
          items: [for (final p in phases) DropdownMenuItem(value: p.id, child: Text(NationalCupProgress.label(p.id)))],
          onChanged: (value) => setState(() => _phase = value),
        )),
        Row(children: [
          Expanded(child: Text('${phaseGames.where((f) => f.played).length}/${phases.firstWhere((p) => p.id == phase).matches} jogos concluídos')),
          FilterChip(label: const Text('Meu clube'), selected: _myClub,
            onSelected: (value) => setState(() => _myClub = value)),
        ]),
        if (games.isEmpty) Padding(padding: const EdgeInsets.all(12), child: Text(
          phaseGames.isEmpty ? 'Aguardando definição dos confrontos.' : 'Seu clube não disputa esta fase.')),
        for (final f in games) Padding(padding: const EdgeInsets.only(top: 5), child: SectionCard(
          padding: const EdgeInsets.all(9), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${f.tieId ?? ''} • ${shortDate(f.date)} • Jogo ${f.leg}${f.neutralVenue ? ' • ${f.venueLabel('')}' : ''}', style: Theme.of(context).textTheme.bodySmall),
            Row(children: [Expanded(child: Text(name(f.homeClubId))),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: Text(f.score?.display ?? '×')),
              Expanded(child: Text(name(f.awayClubId), textAlign: TextAlign.end))]),
            if (f.penaltyScore != null) Text('Pênaltis: ${f.penaltyScore!.display}'),
            if (NationalCupProgress.decidedTie(f, phaseGames) case final decision?)
              Text('${f.leg == 2 ? 'Agregado: ${decision.aggregate.display} • ' : ''}${f.stageId == 'final' ? 'Campeão' : 'Classificado'}: ${name(decision.winnerId)}'),
          ]),
        )),
        const SizedBox(height: 10),
        SectionCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Histórico de temporadas', style: TextStyle(fontWeight: FontWeight.bold)),
          if (history.isEmpty) const Text('Nenhuma edição encerrada.'),
          for (final r in history.take(10)) Padding(padding: const EdgeInsets.only(top: 8), child: Text(
            '${r.season}: ${name(r.championId)} (campeão)\n${r.rankedClubIds.length > 1 ? name(r.rankedClubIds[1]) : '—'} (vice)\nSeu clube atual: ${NationalCupProgress.historicalPhase(r, career.userClubId)}')),
          const SizedBox(height: 8),
          const Text('Vagas continentais de referência: campeão (grupos) e vice (preliminar), sujeitas à elegibilidade e redistribuição. Ainda não concedidas.'),
        ])),
      ]),
    );
  }
}
